import Foundation
import SwiftData
import Testing
import UserNotifications
@testable import Evergreen

/// The learning loop, part 1: a "Usually" answer keeps the time the person
/// picked, and a workout planned in that weekday and hour moves there as a
/// move they can put back. The memory bundle runs in JavaScriptCore here, as
/// on the phone.
@MainActor
struct LearningTests {
    static var containers: [ModelContainer] = []

    static func model(_ memory: MemoryEngine) throws -> AppModel {
        let container = try Storage.open(at: StorageTests.tempStore())
        containers.append(container)
        // Off the real notification center, as in NotifierActionTests.model().
        let center = NotifierTests.FakeCenter()
        center.status = .notDetermined
        let model = AppModel(context: container.mainContext, memory: memory, notifier: Notifier(center: center))
        model.calendarSync.accessForTesting = .notAsked
        return model
    }

    /// An upcoming run with room to move an hour later on its day.
    static func upcomingRun(_ model: AppModel) throws -> PlanItem {
        try #require(model.basePlan.first {
            let hour = model.calendar.component(.hour, from: $0.slot.start)
            return $0.slot.activityType == "Running" && $0.slot.start > model.now.addingTimeInterval(3 * 3600) && (6...18).contains(hour)
        })
    }

    /// Teaches the memory, as an earlier week would have, that this run's hour is too early.
    static func teach(_ memory: MemoryEngine, _ model: AppModel, about item: PlanItem, movedTo start: Date) async -> Bool {
        await memory.tap(
            personaKey: model.persona.key.rawValue, recId: "rec_00000001", activityType: item.slot.activityType,
            weekday: AppModel.memoryWeekday(item.slot.start, model.calendar),
            hour: model.calendar.component(.hour, from: item.slot.start), reason: "too_early",
            picked: AppModel.clock24(start, model.calendar), now: Date(), sending: false
        )
    }

    // MARK: The question

    @Test func aMoveOfHalfAnHourOrMoreOnTheSameDayIsAskedAbout() throws {
        let item = Fixture.lunchWalk
        let later = try #require(UsualQuestion(item: item, movedTo: item.slot.start.addingTimeInterval(3600), calendar: Fixture.calendar))
        #expect(later.reason == .tooEarly)
        let earlier = try #require(UsualQuestion(item: item, movedTo: item.slot.start.addingTimeInterval(-1800), calendar: Fixture.calendar))
        #expect(earlier.reason == .tooLate)
        #expect(UsualQuestion(item: item, movedTo: item.slot.start.addingTimeInterval(900), calendar: Fixture.calendar) == nil)
        #expect(UsualQuestion(item: item, movedTo: item.slot.start.addingTimeInterval(86_400), calendar: Fixture.calendar) == nil)
    }

    @Test func theMemorysWeekStartsOnMondayAndItsClockHasTwoDigits() {
        // 2026-11-19 is a Thursday.
        #expect(AppModel.memoryWeekday(Fixture.at(7, 5), Fixture.calendar) == 4)
        #expect(AppModel.memoryWeekday(Fixture.at(7, 5, dayOffset: 3), Fixture.calendar) == 7)
        #expect(AppModel.clock24(Fixture.at(7, 5), Fixture.calendar) == "07:05")
    }

    /// The memory keeps the hour, so Your data says "around" the hour, not a time the person never gave.
    @Test func theLearnedLineNamesTheHourAndThePickedTime() throws {
        let model = try Self.model(MemoryEngineTests.engine())
        let line = model.sentence(for: .init(weekday: 3, hour: 8, picked: "09:30", reason: "too_early"))
        #expect(line.hasPrefix("Wednesdays: around 8"))
        #expect(line.contains(" is usually too early. Planned at 9:30"))
        let late = model.sentence(for: .init(weekday: 7, hour: 18, picked: "17:00", reason: "too_late"))
        #expect(late.hasPrefix("Sundays: around "))
        #expect(late.contains(" is usually too late. Planned at "))
    }

    // MARK: The memory bundle on the simulator

    @Test func anAnswerWithAPickedTimeMovesTheMatchingWorkoutInTheDraft() async throws {
        let memory = try MemoryEngineTests.engine()
        let run = MemoryEngine.Row(id: "wed", activityType: "Running", start: "2026-11-25T07:00:00-08:00", end: "2026-11-25T07:45:00-08:00")
        func draft() async -> MemoryEngine.Draft? {
            await memory.draft(personaKey: "jordan", plan: [run], busy: [], now: "2026-11-23T09:00:00-08:00", timeZone: "America/Los_Angeles")
        }
        #expect(await draft() == MemoryEngine.Draft())
        #expect(await memory.tap(personaKey: "jordan", recId: "rec_00000001", activityType: "Running", weekday: 3, hour: 7,
                                 reason: "too_early", picked: "08:30", now: Date(), sending: false))
        let learnedDraft = try #require(await draft())
        #expect(learnedDraft.changes == [.init(id: "wed", start: "2026-11-25T08:30:00-08:00", end: "2026-11-25T09:15:00-08:00")])
        let usual = try #require(learnedDraft.learned.first)
        #expect(learnedDraft.learned.count == 1)
        #expect((usual.weekday, usual.hour, usual.picked, usual.reason) == (3, 7, "08:30", "too_early"))
        #expect(usual.line.contains("moved to 08:30"))
        #expect(await memory.forgetUsual(personaKey: "jordan", weekday: 3, hour: 7))
        #expect(await draft() == MemoryEngine.Draft())
        // An activity the memory has no word for is refused, so the sheet can say it wasn't saved.
        #expect(await memory.tap(personaKey: "jordan", recId: "rec_00000002", activityType: "Curling", weekday: 3, hour: 7,
                                 reason: "too_early", picked: "08:30", now: Date(), sending: false) == false)
    }

    /// D12, D18, P2-F3: the planner gets the planner text and the usual-time lines it only counts.
    @Test func theMemorySentToThePlannerCarriesTheUsualTimeLines() async throws {
        let memory = try MemoryEngineTests.engine()
        let now = "2026-11-23T09:00:00-08:00", zone = "America/Los_Angeles"
        let before = try #require(await memory.plannerMemory(personaKey: "jordan", now: now, timeZone: zone))
        #expect(before.facts.isEmpty)
        #expect(await memory.tap(personaKey: "jordan", recId: "rec_00000001", activityType: "Running", weekday: 3, hour: 7,
                                 reason: "too_early", picked: "08:30", now: Date(), sending: false))
        let after = try #require(await memory.plannerMemory(personaKey: "jordan", now: now, timeZone: zone))
        #expect(!after.plannerText.isEmpty)
        #expect(after.facts.count == 1)
        #expect(after.facts.first?.text.contains("moved to 08:30") == true)
        #expect(after.facts.first?.kind == "preference")
    }

    /// The planner reads fixed slots, load and body from `facts`, and a phone memory replaces
    /// its own copy: the profile and rolling lines go as facts, without section headings or counts.
    @Test func theMemorySentToThePlannerCarriesTheProfileAndRollingFacts() async throws {
        let memory = try MemoryEngineTests.engine()
        _ = await memory.sync(MemoryEngineTests.jordan(), sink: nil)
        let sent = try #require(await memory.plannerMemory(personaKey: "jordan", now: "2026-11-23T09:00:00-08:00",
                                                           timeZone: "America/Los_Angeles"))
        let texts = sent.facts.map(\.text)
        #expect(texts.contains { $0.hasPrefix("Fixed slot among recognised activities") })
        #expect(!texts.contains { $0.hasPrefix("health/rolling.md:") || $0.hasPrefix("#") })
        #expect(texts.allSatisfy { sent.plannerText.contains("- \($0)") })
    }

    // MARK: The plan

    @Test func withNothingLearnedThePlanIsUnchangedAndNothingIsRecorded() async throws {
        let model = try Self.model(MemoryEngineTests.engine())
        let before = model.plan
        await model.refreshLearned()
        #expect(model.plan == before)
        #expect(model.appliedActions.isEmpty)
        #expect(model.usualTimes.isEmpty)
    }

    @Test func aUsualTimeMovesTheWorkoutOnItsRowAndNeverTakesTheCard() async throws {
        let memory = try MemoryEngineTests.engine()
        let model = try Self.model(memory)
        let item = try Self.upcomingRun(model)
        let picked = item.slot.start.addingTimeInterval(3600)
        #expect(await Self.teach(memory, model, about: item, movedTo: picked))

        await model.refreshLearned()
        let moved = try #require(model.plan.first { $0.id == item.id })
        #expect(moved.slot.start == picked)
        #expect(moved.slot.minutes == item.slot.minutes)
        #expect(model.learnedMove(for: moved) != nil)
        #expect(model.reason(for: moved)?.contains("is usually too early") == true)
        #expect(model.latestAction == nil)
        #expect(model.usualTimes.count == 1)

        // Asking again records nothing more.
        let recorded = model.appliedActions.count
        await model.refreshLearned()
        #expect(model.appliedActions.count == recorded)
    }

    @Test func puttingItBackSticksAndTheUsualTimeStays() async throws {
        let memory = try MemoryEngineTests.engine()
        let model = try Self.model(memory)
        await model.refreshLearned()
        let item = try Self.upcomingRun(model)
        #expect(await Self.teach(memory, model, about: item, movedTo: item.slot.start.addingTimeInterval(3600)))
        await model.refreshLearned()

        model.putBack(try #require(model.plan.first { $0.id == item.id }))
        await model.refreshLearned()
        #expect(model.plan.first { $0.id == item.id }?.slot.start == item.slot.start)
        #expect(model.usualTimes.count == 1)
    }

    @Test func forgettingPutsThePlanBack() async throws {
        let memory = try MemoryEngineTests.engine()
        let model = try Self.model(memory)
        await model.refreshLearned()
        let item = try Self.upcomingRun(model)
        #expect(await Self.teach(memory, model, about: item, movedTo: item.slot.start.addingTimeInterval(3600)))
        await model.refreshLearned()

        #expect(await model.stopUsual(behind: try #require(model.plan.first { $0.id == item.id })))
        #expect(model.plan.first { $0.id == item.id }?.slot.start == item.slot.start)
        #expect(model.usualTimes.isEmpty)
    }

    @Test func aWorkoutThePersonMovedIsLeftAlone() async throws {
        let memory = try MemoryEngineTests.engine()
        let model = try Self.model(memory)
        await model.refreshLearned()
        let item = try Self.upcomingRun(model)
        let own = item.slot.start.addingTimeInterval(2 * 3600)
        model.move(item, to: own)
        #expect(await Self.teach(memory, model, about: item, movedTo: item.slot.start.addingTimeInterval(3600)))
        await model.refreshLearned()
        #expect(model.plan.first { $0.id == item.id }?.slot.start == own)
        #expect(model.appliedActions.allSatisfy { !model.isLearned($0) })
    }

    @Test func sayingUsuallyStoresTheAnswerWithThePickedTime() async throws {
        let memory = try MemoryEngineTests.engine()
        let model = try Self.model(memory)
        await model.refreshLearned()
        let item = try Self.upcomingRun(model)
        let picked = item.slot.start.addingTimeInterval(3600)
        let question = try #require(UsualQuestion(item: item, movedTo: picked, calendar: model.calendar))
        model.move(item, to: picked)
        #expect(await model.sayUsually(question))
        let usual = try #require(model.usualTimes.first)
        #expect(usual.picked == AppModel.clock24(picked, model.calendar))
        #expect(usual.weekday == AppModel.memoryWeekday(item.slot.start, model.calendar))
        #expect(usual.reason == "too_early")
        // The workout the person just moved keeps the person's own move.
        #expect(model.appliedActions.allSatisfy { !model.isLearned($0) })
    }

    /// The memory refuses an id it was told to forget, so each answer has its
    /// own. And the forgotten move leaves no record behind, so the same answer
    /// moves the same workout again.
    @Test func afterForgettingTheSameAnswerCanBeGivenAgain() async throws {
        let memory = try MemoryEngineTests.engine()
        let model = try Self.model(memory)
        await model.refreshLearned()
        let item = try Self.upcomingRun(model)
        let picked = item.slot.start.addingTimeInterval(3600)
        let question = try #require(UsualQuestion(item: item, movedTo: picked, calendar: model.calendar))
        #expect(await model.sayUsually(question))
        #expect(model.plan.first { $0.id == item.id }?.slot.start == picked)
        #expect(await model.forget(try #require(model.usualTimes.first)))
        #expect(model.usualTimes.isEmpty)
        #expect(model.plan.first { $0.id == item.id }?.slot.start == item.slot.start)
        #expect(model.appliedActions.allSatisfy { !model.isLearned($0) })
        #expect(await model.sayUsually(question))
        #expect(model.usualTimes.count == 1)
        #expect(model.plan.first { $0.id == item.id }?.slot.start == picked)
    }

    /// A usual time that can't be used for a while (its hour got busy) comes
    /// back when it can, but one the person put back stays put back.
    @Test func aLearnedMoveComesBackWhenItIsWantedAgainUnlessItWasPutBack() async throws {
        let memory = try MemoryEngineTests.engine()
        let model = try Self.model(memory)
        let item = try Self.upcomingRun(model)
        let picked = item.slot.start.addingTimeInterval(3600)
        #expect(await Self.teach(memory, model, about: item, movedTo: picked))
        await model.refreshLearned()
        let wanted = model.appliedActions.filter(model.isLearned)
        #expect(wanted.count == 1)

        #expect(model.reconcileLearned([], among: [item]))
        model.save()
        #expect(model.plan.first { $0.id == item.id }?.slot.start == item.slot.start)
        #expect(model.reconcileLearned(wanted, among: [item]))
        model.save()
        #expect(model.plan.first { $0.id == item.id }?.slot.start == picked)

        model.putBack(try #require(model.plan.first { $0.id == item.id }))
        #expect(model.reconcileLearned([], among: [item]) == false)
        #expect(model.reconcileLearned(wanted, among: [item]) == false)
        model.save()
        #expect(model.plan.first { $0.id == item.id }?.slot.start == item.slot.start)
    }
}

extension LearningTests {
    /// A demo person's run starting over forgets what they were taught; a
    /// rehearsal must not move the next scripted plan.
    @Test func switchingToADemoPersonForgetsWhatTheyWereTaught() async throws {
        let memory = try MemoryEngineTests.engine()
        let model = try Self.model(memory)
        let item = try Self.upcomingRun(model)
        #expect(await Self.teach(memory, model, about: item, movedTo: item.slot.start.addingTimeInterval(3600)))
        await model.refreshLearned()
        #expect(model.usualTimes.count == 1)

        model.switchPerson(to: .jordan)
        await model.refreshLearned()
        #expect(model.usualTimes.isEmpty)
        #expect(model.plan.first { $0.id == item.id }?.slot.start == item.slot.start)
    }
}
