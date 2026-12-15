import Foundation
import SwiftData
import Testing
@testable import Evergreen

/// What becomes of each planned workout, and "usually" answers, as they are sent
/// (docs/designs/evergreen-outcomes-recording.md).
@MainActor
@Suite(.serialized)
struct OutcomesTests {
    static func waiting(_ model: AppModel, _ type: String) -> [UploadEvent] {
        model.outbox.pending.compactMap { try? JSONDecoder().decode(UploadEvent.self, from: $0.data) }.filter { $0.type == type }
    }

    static func rows(_ model: AppModel) throws -> [PlannedWorkout] {
        try model.context.fetch(FetchDescriptor<PlannedWorkout>(sortBy: [SortDescriptor(\.end)]))
    }

    /// Moves a kept workout into the past, as if time had gone by since it was written down.
    static func age(_ row: PlannedWorkout, endedHoursAgo hours: Double) throws -> PlannedRecord {
        var record = try #require(row.record)
        let shift = record.end.timeIntervalSinceNow + hours * 3600
        record.plannedStart.addTimeInterval(-shift)
        record.start.addTimeInterval(-shift)
        record.end.addTimeInterval(-shift)
        record.itemId += "-past"                    // a past day's workout isn't in the week ahead
        row.itemId = record.itemId
        row.record = record
        return record
    }

    static func workout(_ record: PlannedRecord, id: String = "hk-new", type: String? = nil, minutes: Double = 33, effort: Double? = nil,
                        by: Workout.RatedBy? = nil) -> Workout {
        Workout(id: id, activityType: type ?? record.activityType, start: record.start, end: record.start.addingTimeInterval(minutes * 60),
                effort: effort, avgHeartRate: nil, source: .health, ratedBy: by)
    }

    static func readHealth(_ model: AppModel, adding workouts: [Workout] = []) async {
        let history = HealthHistory(workouts: RealWeekTests.history().workouts + workouts, readAt: Date())
        model.readHealth = { _ in history }
        await model.refreshHealth()
        await model.tick()
    }

    // MARK: Keeping the week

    @Test func theWeekAheadIsWrittenDownAndFollowsThePlan() async throws {
        let model = try await RealWeekTests.model(RealWeekTests.history())
        let ahead = model.plan.filter { $0.source == .plan && $0.slot.start > Date() }
        let kept = try Self.rows(model).map(\.itemId)
        #expect(!ahead.isEmpty && Set(kept) == Set(ahead.map(\.id)))
        #expect(Self.waiting(model, "planned").isEmpty)                       // nothing has happened yet

        // The history no longer has a pattern for one of those days: its row goes, and nothing is sent.
        let dropped = try #require(ahead.last)
        let weekday = model.calendar.component(.weekday, from: dropped.slot.start)
        let fewer = RealWeekTests.history().workouts.filter { model.calendar.component(.weekday, from: $0.start) != weekday }
        model.readHealth = { _ in HealthHistory(workouts: fewer, readAt: Date()) }
        await model.refreshHealth()
        let after = try Self.rows(model).map(\.itemId)
        #expect(!after.contains(dropped.id))
        #expect(Self.waiting(model, "planned").isEmpty)
    }

    @Test func whoChangedWhatIsNamed() async throws {
        let model = try await RealWeekTests.model(RealWeekTests.history())
        let items = model.plan.filter { $0.source == .plan && $0.slot.start > Date() }
        try #require(items.count >= 3)
        let (shorter, moved, skipped) = (items[0], items[1], items[2])
        model.shorten(shorter, to: 20)
        model.ease(shorter)
        model.move(moved, to: moved.slot.start.addingTimeInterval(86_400))
        #expect(model.skip(skipped))
        // The calendar rule's own move, then one the person taught and put back.
        let after = Slot(start: shorter.slot.start.addingTimeInterval(3600), end: shorter.slot.start.addingTimeInterval(3600 + 20 * 60),
                         activityType: shorter.slot.activityType)
        model.record(AgentAction(id: "defend-\(shorter.id)-1", kind: .move, planItemId: shorter.id,
                                 before: Slot(start: shorter.slot.start, end: shorter.slot.start.addingTimeInterval(20 * 60),
                                              activityType: shorter.slot.activityType),
                                 after: after, reason: "", createdAt: Date()))
        let learned = AgentAction(id: "learned-\(moved.id)-easy", kind: .ease, planItemId: moved.id, before: moved.slot, after: moved.slot,
                                  reason: "", createdAt: Date())
        model.record(learned)
        model.save()
        model.undo(learned)
        model.recordPlannedWorkouts()

        let kept = Dictionary(uniqueKeysWithValues: try Self.rows(model).compactMap(\.record).map { ($0.itemId, $0) })
        let a = try #require(kept[shorter.id]), b = try #require(kept[moved.id]), c = try #require(kept[skipped.id])
        #expect(a.plannedMinutes == 45 && a.minutes == 20 && a.lengthBy == .person && a.timeBy == .calendar && a.easeBy == .person)
        #expect(b.timeBy == .person && b.lengthBy == nil && b.easeBy == nil && b.putBack)
        #expect(c.skipBy == .person && !c.putBack)
        let event = UploadEvent.planned(b, outcome: .missed, did: nil, at: Date(), calendar: model.calendar)
        #expect(event.newDay != nil && event.newDay != event.day)
    }

    // MARK: Outcomes

    @Test func aMissBecomesDoneWhenTheWatchSyncsThenCarriesTheRating() async throws {
        let model = try await RealWeekTests.model(RealWeekTests.history())
        let row = try #require(try Self.rows(model).first)
        let record = try Self.age(row, endedHoursAgo: 20)
        await Self.readHealth(model)
        let missed = try #require(Self.waiting(model, "planned").first)
        #expect(missed.outcome == "missed" && missed.didMinutes == nil && missed.felt == nil)
        #expect(missed.plannedMinutes == 45 && missed.plannedHour == model.calendar.component(.hour, from: record.plannedStart))

        await Self.readHealth(model, adding: [Self.workout(record, effort: 8, by: .apple)])
        let done = try #require(Self.waiting(model, "planned").first)
        #expect(Self.waiting(model, "planned").count == 1 && done.id == missed.id)
        #expect(done.outcome == "done" && done.didActivityType == "Running" && done.didMinutes == 35)
        #expect(done.felt == nil)                                             // Apple's estimate isn't the person's word

        #expect(await model.rate("hk-new", .easy, source: .lockScreen))
        await model.tick()
        #expect(Self.waiting(model, "planned").map(\.felt) == ["easy"])
    }

    @Test func daysWithoutOpeningTheAppAreSentAtTheNextOpen() async throws {
        let model = try await RealWeekTests.model(RealWeekTests.history())
        let rows = try Self.rows(model)
        try #require(rows.count >= 3)
        for (n, row) in rows.enumerated() { _ = try Self.age(row, endedHoursAgo: Double(5 - n) * 24) }
        // No workout in those days: late in the evening the history's own land on them.
        let older = RealWeekTests.history().workouts.filter { $0.start < Date().addingTimeInterval(-8 * 86_400) }
        model.readHealth = { _ in HealthHistory(workouts: older, readAt: Date()) }
        await model.refreshHealth()
        await model.tick()
        let sent = Self.waiting(model, "planned")
        #expect(sent.count == rows.count && sent.allSatisfy { $0.outcome == "missed" })
        #expect(Set(sent.map(\.day)).count == rows.count)
        // What can't change any more is let go; the rest waits for late news.
        await model.tick()
        #expect(try Self.rows(model).filter { $0.sent != nil }.allSatisfy { $0.end > Date().addingTimeInterval(-AppModel.outcomeWindow) })
        #expect(Self.waiting(model, "planned").count == rows.count)           // and nothing is sent twice
    }

    /// The day's first open leaves out a workout that began before it, so Today never shows it; its outcome still counts.
    @Test func aWorkoutBeforeTheDaysFirstOpenStillCounts() async throws {
        let model = try await RealWeekTests.model(RealWeekTests.history())
        let row = try #require(try Self.rows(model).first)
        let record = try Self.age(row, endedHoursAgo: 1)
        #expect(!model.plan.contains { $0.slot.start == record.start })
        await Self.readHealth(model, adding: [Self.workout(record)])
        #expect(Self.waiting(model, "planned").map(\.outcome) == ["done"])
    }

    @Test func nothingIsDecidedUntilHealthHasAnswered() async throws {
        let model = try await RealWeekTests.model(RealWeekTests.history(readAt: Date().addingTimeInterval(-3 * 3600)))
        let row = try #require(try Self.rows(model).first)
        _ = try Self.age(row, endedHoursAgo: 2)
        model.readHealth = { _ in nil }                                       // a locked phone
        await model.refreshHealth()
        await model.tick()
        #expect(Self.waiting(model, "planned").isEmpty && row.sent == nil)
    }

    @Test func withNoWorkoutsInHealthAtAllAMissIsUnknown() async throws {
        let model = try await RealWeekTests.model(HealthHistory(readAt: Date()))      // the starter week's two walks
        let row = try #require(try Self.rows(model).first)
        _ = try Self.age(row, endedHoursAgo: 2)
        model.readHealth = { _ in HealthHistory(readAt: Date()) }
        await model.refreshHealth()
        await model.tick()
        #expect(Self.waiting(model, "planned").map(\.outcome) == ["unknown"])
    }

    @Test func aSkipIsSkippedWhateverElseHappenedThatDay() async throws {
        let model = try await RealWeekTests.model(RealWeekTests.history())
        let item = try #require(model.plan.first { $0.source == .plan && $0.slot.start > Date() })
        #expect(model.skip(item))
        await model.tick()
        let row = try #require(try Self.rows(model).first { $0.itemId == item.id })
        let record = try Self.age(row, endedHoursAgo: 2)
        await Self.readHealth(model, adding: [Self.workout(record, type: "Yoga")])
        let event = try #require(Self.waiting(model, "planned").first)
        #expect(event.outcome == "skipped" && event.skipBy == "person" && event.didActivityType == nil)
    }

    // MARK: What must not change

    /// K2, K3: a demo person sends nothing, and nothing is kept or sent with uploads off.
    @Test func demoPeopleAndUploadsOffRecordNothing() async throws {
        let demo = try NotifierActionTests.model()
        demo.setConsent(uploads: true, research: false)
        demo.completeOnboarding()
        await demo.tick()
        #expect(demo.persona.key == .jordan)
        #expect(try Self.rows(demo).isEmpty)

        let off = try await RealWeekTests.model(RealWeekTests.history(), uploads: false)
        #expect(try Self.rows(off).isEmpty)

        let model = try await RealWeekTests.model(RealWeekTests.history())
        #expect(try Self.rows(model).count > 0)
        model.setConsent(uploads: false, research: false)
        #expect(try Self.rows(model).isEmpty)
        #expect(model.outbox.pending.isEmpty)
    }

    @Test func deletingTheServersCopySendsNoLateChange() async throws {
        let model = try await RealWeekTests.model(RealWeekTests.history())
        let row = try #require(try Self.rows(model).first)
        let record = try Self.age(row, endedHoursAgo: 2)
        await Self.readHealth(model)
        #expect(Self.waiting(model, "planned").count == 1)
        model.outbox.clear()
        model.forgetSentOutcomes()
        await Self.readHealth(model, adding: [Self.workout(record)])
        #expect(Self.waiting(model, "planned").isEmpty)
    }

    /// K6: no title, place or minute of the day leaves the phone.
    @Test func aPlannedEventCarriesHoursAndLengthsOnly() throws {
        let record = PlannedRecord(itemId: "plan-me-2026-11-19-running", activityType: "Running", plannedStart: Fixture.at(7, 10),
                                   plannedMinutes: 45, start: Fixture.at(8, 25), end: Fixture.at(9, 0), timeBy: .learned, lengthBy: .person,
                                   guess: .moderate)
        let event = UploadEvent.planned(record, outcome: .done, did: Fixture.workout("hk-1", at: Fixture.at(8, 31), minutes: 33, type: "Running"),
                                        at: Fixture.at(12), calendar: Fixture.calendar)
        let json = String(decoding: try JSONEncoder().encode(event), as: UTF8.self)
        #expect(event.day == "2026-11-19" && event.newDay == nil && event.plannedHour == 7 && event.hour == 8 && event.minutes == 35)
        for hidden in ["07:10", "08:25", "08:31", "plan-me", "hk-1", "easeBy", "felt"] { #expect(!json.contains(hidden), "\(hidden) in \(json)") }
    }

    /// A Watch workout nobody stopped can be days long. The server takes a day at most and refuses the
    /// whole batch for one event over it, which would hold back every answer behind it.
    @Test func aWorkoutNobodyStoppedCantBlockTheOutbox() throws {
        let record = PlannedRecord(itemId: "a", activityType: "Running", plannedStart: Fixture.at(7), plannedMinutes: 45,
                                   start: Fixture.at(7), end: Fixture.at(7, 45))
        let event = UploadEvent.planned(record, outcome: .done, did: Fixture.workout("hk-1", at: Fixture.at(7), minutes: 3000), at: Fixture.at(12),
                                        calendar: Fixture.calendar)
        #expect(event.didMinutes == 1440)
        #expect(UploadEvent.roundedMinutes(3000) == 1440 && UploadEvent.roundedMinutes(33) == 35)
    }

    /// A row a later version can't read is let go, not kept for good.
    @Test func aRowThatCantBeReadIsDropped() async throws {
        let model = try await RealWeekTests.model(RealWeekTests.history())
        let row = try #require(try Self.rows(model).first)
        row.itemId = "from-another-version"
        row.data = Data("{}".utf8)
        await model.tick()
        let ids = try Self.rows(model).map(\.itemId)
        #expect(!ids.isEmpty && !ids.contains("from-another-version"))
    }

    /// The server refuses a batch with one field it doesn't know, so both sides are held to the same
    /// events (contract/fixtures/outcome-events.json; test_events.py stores them). Only the ids differ.
    @Test func theEventsAreTheOnesTheServerAccepts() throws {
        let at = Fixture.at(12), calendar = Fixture.calendar
        var run = PlannedRecord(itemId: "a", activityType: "Running", plannedStart: Fixture.at(7), plannedMinutes: 45,
                                start: Fixture.at(8, 10), end: Fixture.at(8, 45), timeBy: .learned, lengthBy: .person, guess: .moderate)
        run.easeBy = .learned
        var walk = PlannedRecord(itemId: "b", activityType: "Walking", plannedStart: Fixture.at(12), plannedMinutes: 30,
                                 start: Fixture.at(12, dayOffset: 1), end: Fixture.at(12, 30, dayOffset: 1), timeBy: .calendar, putBack: true)
        walk.skipBy = .person
        let did = Workout(id: "hk-1", activityType: "Running", start: Fixture.at(8, 12), end: Fixture.at(8, 45), effort: 3, avgHeartRate: 140,
                          source: .health, ratedBy: .person)
        let events: [UploadEvent] = [
            .planned(run, outcome: .done, did: did, at: at, calendar: calendar),
            .planned(walk, outcome: .skipped, did: did, at: at, calendar: calendar),
            .usual(said: true, about: .length, reason: "too_long", activityType: "Running", weekday: 4, hour: 7, at: at, calendar: calendar),
            .usual(said: false, about: .time, reason: "too_early", activityType: nil, weekday: 4, hour: 7, at: at, calendar: calendar),
        ]
        let url = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "contract/fixtures/outcome-events.json")
        let file = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        let expected = try #require(file["events"] as? [[String: Any]])
        #expect(events.count == expected.count && Set(events.map(\.id)).count == events.count)
        for (event, want) in zip(events, expected) {
            var sent = try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(event)) as? [String: Any])
            sent["id"] = want["id"]
            #expect(sent as NSDictionary == want as NSDictionary, "\(event.type)")
        }
    }

    /// A newer copy queued while the old one is on its way isn't dropped with it.
    @Test func aChangeDuringASendIsSentNext() async throws {
        let record = PlannedRecord(itemId: "plan-x", activityType: "Running", plannedStart: Fixture.at(7), plannedMinutes: 45,
                                   start: Fixture.at(7), end: Fixture.at(7, 45))
        let missed = UploadEvent.planned(record, outcome: .missed, did: nil, at: Fixture.at(9), calendar: Fixture.calendar)
        let skipped = UploadEvent.planned(record, outcome: .skipped, did: nil, at: Fixture.at(9), calendar: Fixture.calendar)
        var sent: [String?] = []
        var outbox: EventOutbox!
        outbox = EventOutbox(context: try EventOutboxTests.context()) {
            { events in
                await MainActor.run {
                    sent += events.map(\.outcome)
                    if sent.count == 1 { outbox.enqueue(skipped) }
                }
                return events.map(\.id)
            }
        }
        outbox.enqueue(missed)
        await outbox.flush()
        #expect(outbox.pending.count == 1)
        await outbox.flush()
        #expect(sent == ["missed", "skipped"] && outbox.pending.isEmpty)
    }

    // MARK: "Usually" answers

    @Test func aUsuallyAnswerIsSentWhenGivenAndWhenTakenBack() async throws {
        let model = try await RealWeekTests.model(RealWeekTests.history(), memory: MemoryEngineTests.engine())
        let item = try #require(model.plan.first { $0.source == .plan && $0.slot.start > Date() })
        #expect(await model.sayUsually(UsualQuestion(item: item, shortenedTo: 25)))
        let said = try #require(Self.waiting(model, "usual").first)
        #expect(said.action == "said" && said.about == "length" && said.reason == "too_long" && said.activityType == "Running")
        #expect(said.weekday == AppModel.memoryWeekday(item.slot.start, model.calendar))
        // The learned cut names itself on the workout's row.
        await model.tick()
        #expect(try Self.rows(model).first { $0.itemId == item.id }?.record?.lengthBy == .learned)

        #expect(await model.forget(try #require(model.learnedAnswers.first)))
        #expect(Self.waiting(model, "usual").map(\.action) == ["said", "forgot"])
        #expect(Set(Self.waiting(model, "usual").map(\.id)).count == 2)
    }

    @Test func aUsualTimeNamesNoActivity() async throws {
        let model = try await RealWeekTests.model(RealWeekTests.history(), memory: MemoryEngineTests.engine())
        let item = try #require(model.plan.first { $0.source == .plan && $0.slot.start > Date() })
        // Either way along the day, whichever stays on it.
        let moves = [3600.0, -3600].map { item.slot.start.addingTimeInterval($0) }
        let question = try #require(moves.lazy.compactMap { UsualQuestion(item: item, movedTo: $0, calendar: model.calendar) }.first)
        #expect(await model.sayUsually(question))
        let usual = try #require(model.usualTimes.first)
        #expect(await model.forget(usual))
        let events = Self.waiting(model, "usual")
        #expect(events.map(\.action) == ["said", "forgot"])
        #expect(events.allSatisfy { $0.about == "time" && $0.activityType == nil && $0.reason == question.reason.rawValue })
    }
}
