import Foundation
import Testing
@testable import Evergreen

/// The learning loop, part 3 (docs/designs/evergreen-learning-loop.md, changes 15 to 20h):
/// Shorter, Keep it easy and Not today in the change sheet, what one "Usually" answer
/// teaches, and the two offers on Today. The memory bundle runs in JavaScriptCore here.
@MainActor
struct ChangeWorkoutTests {
    /// Waits for each skip's "not today" to land in the memory.
    static func settle(_ model: AppModel) async throws {
        for _ in 0..<100 where !model.pendingSkipTaps.isEmpty { try await Task.sleep(for: .milliseconds(20)) }
        try await Task.sleep(for: .milliseconds(50))
    }

    /// Teaches the memory, as an earlier week would have, one answer about this workout.
    static func teach(_ memory: MemoryEngine, _ model: AppModel, about item: PlanItem, n: Int = 1, reason: String,
                      cut: Int? = nil, easy: Bool = false, off: Bool = false) async -> Bool {
        await memory.tap(
            personaKey: model.persona.key.rawValue, recId: "rec_0000010\(n)", activityType: item.slot.activityType,
            weekday: AppModel.memoryWeekday(item.slot.start, model.calendar),
            hour: model.calendar.component(.hour, from: item.slot.start), reason: reason,
            cut: cut, easy: easy, off: off, now: Date(), sending: false
        )
    }

    // MARK: Not today (D45 to D47)

    /// P4: a planned workout that wasn't skipped is still a miss and books a comeback (TodayCardTests);
    /// a skipped one leaves the plan, so the agent never sees it and books nothing.
    @Test func aSkippedWorkoutLeavesThePlanAndBooksNoComeback() async throws {
        let model = try LearningTests.model(MemoryEngineTests.engine())
        model.completeOnboarding()
        model.switchPerson(to: .sam, clock: 11 * 60)
        let walk = try #require(model.plan.first { model.calendar.isDate($0.slot.start, inSameDayAs: model.storyDay) && $0.slot.start > model.now })
        #expect(model.skip(walk))
        #expect(!model.plan.contains { $0.id == walk.id })
        #expect(model.skippedItems.map(\.id) == [walk.id])
        model.setClockMinutes(13 * 60 + 30)
        for _ in 0..<10 {
            await model.tick()
            try await Task.sleep(for: .milliseconds(50))
        }
        #expect(!model.appliedActions.contains { $0.kind == .bookComeback })
    }

    /// C3-S4-2, D46: a second skip of a skipped workout does nothing; one skip, one "not today".
    @Test func skippingTwiceIsOneSkipAndOneAnswer() async throws {
        let model = try LearningTests.model(MemoryEngineTests.engine())
        let item = try LearningTests.upcomingRun(model)
        #expect(model.skip(item))
        #expect(!model.skip(item))
        #expect(model.appliedActions.filter { $0.kind == .skip }.count == 1)
        try await Self.settle(model)
        await model.refreshLearned()
        #expect(model.recentSkips.map(\.at.count) == [1])
        #expect(model.learnedAnswers.isEmpty)
    }

    /// D45, D47, C3-S4-1: Undo right after a skip puts the workout back and forgets its
    /// "not today", even when the answer hasn't landed yet.
    @Test func undoRightAfterASkipPutsItBackAndForgetsTheAnswer() async throws {
        let model = try LearningTests.model(MemoryEngineTests.engine())
        let item = try LearningTests.upcomingRun(model)
        #expect(model.skip(item))
        let skip = try #require(model.skipAction(for: item))
        #expect(model.actionUrgency(skip) == .undoable)
        model.undo(skip)                                     // before the tap's Task has run
        #expect(model.plan.contains { $0.id == item.id })
        try await Self.settle(model)
        try await Task.sleep(for: .milliseconds(200))
        #expect(model.recentSkips.isEmpty)                   // the Undo refreshed the count itself
        await model.refreshLearned()
        #expect(model.recentSkips.isEmpty)
    }

    /// D45: the skip's Undo stays until the workout would have started; then it is final.
    @Test func aSkipsUndoLastsUntilTheWorkoutWouldHaveStarted() throws {
        let model = try LearningTests.model(MemoryEngineTests.engine())
        let item = try LearningTests.upcomingRun(model)
        #expect(model.skip(item))
        let skip = try #require(model.skipAction(for: item))
        #expect(model.todayCards.contains(.action(skip)))
        model.setClock(to: item.slot.start.addingTimeInterval(60))
        #expect(model.actionUrgency(skip) == nil)
    }

    // MARK: Shorter and Keep it easy (D42, D44)

    @Test func shorterOffersThreeQuartersAndHalfInFiveMinuteSteps() {
        #expect(AppModel.shorterLengths(for: 45) == [35, 25])
        #expect(AppModel.shorterLengths(for: 60) == [45, 30])
        #expect(AppModel.shorterLengths(for: 20) == [15])
        #expect(AppModel.shorterLengths(for: 15) == [])
    }

    /// D56: each length carries the guess for that length, and only the length when there is none.
    @Test func eachShorterLengthSaysHowHardThatLengthWillProbablyFeel() async throws {
        let model = try LearningTests.model(MemoryEngineTests.engine())
        func item(_ type: String) -> PlanItem {
            let start = model.now.addingTimeInterval(6 * 3600)
            return PlanItem(id: "x", slot: Slot(start: start, end: start.addingTimeInterval(45 * 60), activityType: type), points: 0, source: .plan)
        }
        #expect(model.shorterLabel(for: item("Rowing"), minutes: 25) == "25 min")
        for n in 1...3 {
            for (minutes, word) in [(45.0, Intensity.Word.hard), (25, .easy)] {
                let start = model.now.addingTimeInterval(-Double(n) * 2 * 86_400 - minutes * 60)
                let id = "demo-row-\(Int(minutes))-\(n)"
                model.logWorkout(Workout(id: id, activityType: "Rowing", start: start, end: start.addingTimeInterval(minutes * 60),
                                         effort: nil, avgHeartRate: nil, source: .demo))
                #expect(await model.rate(id, word, source: .today))
            }
        }
        #expect(model.shorterLabel(for: item("Rowing"), minutes: 25) == "25 min · likely easy")
        #expect(model.shorterLabel(for: item("Rowing"), minutes: 45) == "45 min · likely hard")
    }

    @Test func shorterKeepsTheStartAndSaysWhyOnTheRow() throws {
        let model = try LearningTests.model(MemoryEngineTests.engine())
        let item = try LearningTests.upcomingRun(model)
        model.shorten(item, to: 15)
        let row = try #require(model.plan.first { $0.id == item.id })
        #expect(row.slot.start == item.slot.start)
        #expect(row.slot.minutes == 15)
        #expect(model.changeBadge(for: row) == "Changed")
        #expect(model.reason(for: row) == "You picked 15 min.")
        let question = UsualQuestion(item: item, shortenedTo: 15)
        #expect(question.text.hasPrefix("Is \(item.slot.minutes) min usually too long for your "))
        #expect(question.confirmation.hasSuffix("s are at most 15 min."))
    }

    @Test func keepItEasyKeepsTheLengthAndCountsAsKeptEasy() throws {
        let model = try LearningTests.model(MemoryEngineTests.engine())
        let item = try LearningTests.upcomingRun(model)
        #expect(!model.isKeptEasy(item) || model.focus(for: item) == .easy)
        model.ease(item)
        let row = try #require(model.plan.first { $0.id == item.id })
        #expect(row.slot == item.slot)
        #expect(model.isKeptEasy(row))
        #expect(model.changeBadge(for: row) == "Changed")
        #expect(UsualQuestion(easing: item).text.hasSuffix("usually too hard?"))
    }

    // MARK: What one answer teaches (D42 to D44, D54)

    @Test func aLengthAnswerCutsThatWeekdaysWorkoutAndCanBePutBackOrStopped() async throws {
        let memory = try MemoryEngineTests.engine()
        let model = try LearningTests.model(memory)
        let item = try LearningTests.upcomingRun(model)
        #expect(await Self.teach(memory, model, about: item, reason: "too_long", cut: 15))
        await model.refreshLearned()
        let row = try #require(model.plan.first { $0.id == item.id })
        #expect(row.slot.minutes == 15)
        #expect(model.learnedAnswers.map(\.kind) == [.length])
        #expect(model.reason(for: row)?.hasPrefix("Cut to 15 min: you said \(item.slot.minutes) min is usually too long.") == true)
        #expect(model.latestAction == nil)                                  // never Today's card (D11)
        #expect(model.sentence(for: try #require(model.learnedAnswers.first)).hasSuffix("s: usually too long. At most 15 min."))

        model.putBack(row)
        await model.refreshLearned()
        #expect(model.plan.first { $0.id == item.id }?.slot.minutes == item.slot.minutes)
        #expect(model.learnedAnswers.count == 1)                            // put back for this week; the answer stays

        #expect(await model.stopAnswer(.length, behind: item))
        #expect(model.learnedAnswers.isEmpty)
    }

    /// P3-A2: a workout moved by a usual time and kept easy keeps both.
    @Test func aWorkoutMovedAndKeptEasyKeepsBoth() async throws {
        let memory = try MemoryEngineTests.engine()
        let model = try LearningTests.model(memory)
        let item = try LearningTests.upcomingRun(model)
        #expect(await LearningTests.teach(memory, model, about: item, movedTo: item.slot.start.addingTimeInterval(3600)))
        #expect(await Self.teach(memory, model, about: item, n: 2, reason: "too_hard", easy: true))
        await model.refreshLearned()
        let row = try #require(model.plan.first { $0.id == item.id })
        #expect(row.slot.start == item.slot.start.addingTimeInterval(3600))
        #expect(model.isKeptEasy(row))
        #expect(Set(model.learnedActions(for: row).map(\.kind)) == [.move, .ease])
        await model.refreshLearned()
        #expect(model.learnedActions(for: row).count == 2)                 // asking again records nothing more
    }

    /// D54: a left-off answer skips that weekday's workout every week; Bring back ends it.
    @Test func aLeftOffAnswerSkipsTheWorkoutUntilItIsBroughtBack() async throws {
        let memory = try MemoryEngineTests.engine()
        let model = try LearningTests.model(memory)
        let item = try LearningTests.upcomingRun(model)
        #expect(await Self.teach(memory, model, about: item, reason: "not_today", off: true))
        await model.refreshLearned()
        #expect(!model.plan.contains { $0.id == item.id })
        let skip = try #require(model.skipAction(for: item))
        #expect(model.isLearned(skip))
        #expect(await model.stopAnswer(.off, behind: item))
        #expect(model.plan.contains { $0.id == item.id })
    }

    /// C3-S1-1, P3-R6: a demo person's new run forgets every kind of answer and the stored skips.
    @Test func aDemoPersonsNewRunForgetsEveryAnswerAndSkip() async throws {
        let memory = try MemoryEngineTests.engine()
        let model = try LearningTests.model(memory)
        let item = try LearningTests.upcomingRun(model)
        #expect(await Self.teach(memory, model, about: item, reason: "too_long", cut: 15))
        #expect(await Self.teach(memory, model, about: item, n: 2, reason: "too_hard", easy: true))
        #expect(await Self.teach(memory, model, about: item, n: 3, reason: "not_today"))
        await model.refreshLearned()
        #expect(model.learnedAnswers.count == 2)
        #expect(model.recentSkips.count == 1)
        model.switchPerson(to: model.persona.key)
        await model.refreshLearned()
        #expect(model.learnedAnswers.isEmpty)
        #expect(model.recentSkips.isEmpty)
    }

    // MARK: The offers (D52, D54)

    @Test func twoHardRatingsOfOneWeekdaysWorkoutOfferToKeepItEasy() async throws {
        let model = try LearningTests.model(MemoryEngineTests.engine())
        let item = try LearningTests.upcomingRun(model)
        model.clearOfferMarks()                                             // kept in UserDefaults between runs
        defer { model.clearOfferMarks() }
        #expect(model.learningOffers.isEmpty)                               // P9: nothing to ask
        for weeks in [2, 1] {
            let start = item.slot.start.addingTimeInterval(-Double(weeks) * 7 * 86_400)
            let id = "demo-hard-\(weeks)"
            model.logWorkout(Workout(id: id, activityType: item.slot.activityType, start: start, end: start.addingTimeInterval(1800),
                                     effort: nil, avgHeartRate: nil, source: .demo))
            #expect(await model.rate(id, .hard, source: .today))
        }
        let offer = try #require(model.learningOffers.first)
        #expect(offer.kind == .keepEasy)
        #expect(offer.question(model.calendar).hasPrefix("Keep "))
        #expect(model.todayCards.contains(.offer(offer)))

        model.dismissOffer(offer)                                           // Not now: until two more
        #expect(model.learningOffers.isEmpty)
    }

    @Test func keepThemEasyStoresTheSameAnswerAsTheSheet() async throws {
        let model = try LearningTests.model(MemoryEngineTests.engine())
        let item = try LearningTests.upcomingRun(model)
        defer { model.clearOfferMarks() }
        let offer = LearningOffer(kind: .keepEasy, weekday: AppModel.memoryWeekday(item.slot.start, model.calendar),
                                  activityType: item.slot.activityType, hour: 7, latest: model.now.addingTimeInterval(-86_400))
        #expect(await model.answerOffer(offer))
        #expect(model.learnedAnswers.map(\.kind) == [.easy])
        #expect(model.isKeptEasy(try #require(model.plan.first { $0.id == item.id })))
    }

    @Test func twoSkipsThatStoodOfferToLeaveItOff() async throws {
        let memory = try MemoryEngineTests.engine()
        let model = try LearningTests.model(memory)
        let item = try LearningTests.upcomingRun(model)
        model.clearOfferMarks()
        defer { model.clearOfferMarks() }
        #expect(await Self.teach(memory, model, about: item, n: 1, reason: "not_today"))
        #expect(model.learningOffers.isEmpty)                               // one skip is a one-off
        #expect(await Self.teach(memory, model, about: item, n: 2, reason: "not_today"))
        await model.refreshLearned()
        let offer = try #require(model.learningOffers.first { $0.kind == .leaveOff })
        #expect(offer.observation(model.calendar).hasPrefix("You skipped your last two "))
        #expect(await model.answerOffer(offer))
        #expect(!model.plan.contains { $0.id == item.id })
        #expect(model.learningOffers.isEmpty)
    }

    /// The demo beat the recording uses shows both cards, last in the stack.
    @Test func theDemoBeatAsksBothQuestions() async throws {
        let model = try LearningTests.model(MemoryEngineTests.engine())
        defer { model.clearOfferMarks() }
        await model.showOffersDemo()
        #expect(Set(model.learningOffers.map(\.kind)) == [.keepEasy, .leaveOff])
        let last = model.todayCards.suffix(2)
        #expect(last.count == 2 && last.allSatisfy { if case .offer = $0 { true } else { false } })
    }

    // MARK: Elsewhere (D53, D55)

    @Test func theRemindersNotTodaySkipsAWorkoutStillAheadToday() async throws {
        let model = try LearningTests.model(MemoryEngineTests.engine())
        model.completeOnboarding()
        model.switchPerson(to: .sam, clock: 11 * 60)
        let walk = try #require(model.plan.first { model.calendar.isDate($0.slot.start, inSameDayAs: model.storyDay) && $0.slot.start > model.now })
        await model.handleNotificationAction(.skipWorkout, NotePayload(planItemId: "nothing-like-it"))
        #expect(model.skippedItems.isEmpty)
        await model.handleNotificationAction(.skipWorkout, NotePayload(planItemId: walk.id))
        #expect(model.skippedItems.map(\.id) == [walk.id])
    }

    /// A return-to-running session follows its own plan, so nothing can skip it:
    /// not the reminder, which would otherwise say "Skipped" while the session stays on the plan.
    @Test func aReturnSessionCantBeSkipped() async throws {
        let model = try LearningTests.model(MemoryEngineTests.engine())
        model.completeOnboarding()
        model.startReturnPlan(weekdays: Set(1...7), startMinute: 23 * 60 + 59)
        let session = try #require(model.returnItems.first { model.calendar.isDate($0.slot.start, inSameDayAs: model.now) && $0.slot.start > model.now })
        await model.handleNotificationAction(.skipWorkout, NotePayload(planItemId: session.id))
        #expect(model.plan.contains { $0.id == session.id })
        #expect(model.skipAction(for: session) == nil)
    }

    /// P3-R7: a Watch or widget state saved before "Not today" existed still decodes.
    @Test func aWatchStateFromBeforeStillDecodes() throws {
        let old = Data(#"{"inRange":"5/6","inRangeSpoken":"5 of 6 days in range","today":"Rest day","sentAt":0}"#.utf8)
        #expect(try JSONDecoder().decode(WatchState.self, from: old).nextWorkoutId == nil)
    }

    /// A tap queued on the Watch says "Will sync with your phone" until the phone's state shows it decided.
    @Test func aQueuedWatchTapWaitsUntilThePhoneDecides() {
        var state = WatchState.empty
        state.nextWorkoutId = "walk"
        #expect(state.awaits("walk"))          // another update arrived before the skip did
        #expect(!state.awaits("run"))
        state.nextWorkoutId = nil
        #expect(!state.awaits("walk"))         // skipped, or started
        state.run = .init(key: "run", line: "", start: .now, asksCheck: false)
        #expect(state.awaits("run"))
        state.run?.decided = "Kept 18 km."
        #expect(!state.awaits("run"))
    }

    @Test func theWatchsNotTodaySkipsTheNextWorkout() throws {
        let model = try LearningTests.model(MemoryEngineTests.engine())
        model.completeOnboarding()
        model.switchPerson(to: .sam, clock: 11 * 60)
        let next = try #require(model.nextSkippableWorkout)
        #expect(model.watchState.nextWorkoutId == next.id)
        #expect(model.handleWatchAnswer(WatchAnswer(runKey: next.id, kind: .skip)))
        #expect(!model.plan.contains { $0.id == next.id })
        #expect(!model.handleWatchAnswer(WatchAnswer(runKey: next.id, kind: .skip)))   // a stale one does nothing
    }
}
