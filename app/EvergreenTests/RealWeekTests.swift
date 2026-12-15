import Foundation
import SwiftData
import Testing
@testable import Evergreen

/// A real person's week on a real phone: the app stays in memory past midnight, and iOS starts
/// it while the phone is locked and Apple Health can't be read (evergreen-outcomes-recording.md, R1).
@MainActor
@Suite(.serialized)
struct RealWeekTests {
    /// Four weeks of 45-minute runs at this time of day, on today's weekday and the next three,
    /// so the plan has one today. `startsIn` is the minutes from now to today's planned start.
    static func history(startsIn minutes: Double = 120, type: String = "Running", readAt: Date = Date()) -> HealthHistory {
        let workouts = (1...4).flatMap { week in
            (0...3).map { day in
                let start = Date().addingTimeInterval(minutes * 60 + Double(day - 7 * week) * 86_400)
                return Workout(id: "hk-\(week)-\(day)", activityType: type, start: start, end: start.addingTimeInterval(45 * 60),
                               effort: nil, avgHeartRate: nil, source: .health)
            }
        }
        return HealthHistory(workouts: workouts, readAt: readAt)
    }

    /// The person's own week (`.me`), past onboarding, with this history read from "Health".
    static func model(_ history: HealthHistory, memory: MemoryEngine? = nil, uploads: Bool = true) async throws -> AppModel {
        let model = try memory.map(LearningTests.model) ?? NotifierActionTests.model()
        model.readHealth = { _ in history }
        model.setConsent(uploads: uploads, research: false)
        model.completeOnboarding()
        model.switchPerson(to: .me)
        await model.refreshHealth()
        try await FirstDaysTests.settle(model)
        await model.tick()
        return model
    }

    static func run(_ model: AppModel) throws -> Run {
        try #require(try model.context.fetch(FetchDescriptor<Run>()).first)
    }

    // MARK: A new day

    @Test func aDayThatPassedWithTheAppOpenStartsOnTheNextTick() async throws {
        let model = try await Self.model(Self.history())
        let today = model.calendar.startOfDay(for: Date())
        let yesterday = try #require(model.calendar.date(byAdding: .day, value: -1, to: today))
        let item = try #require(model.plan.last)
        model.shorten(item, to: 15)
        // As if the app had been open since yesterday.
        try Self.run(model).storyDay = yesterday
        #expect(model.storyDay == yesterday)

        await model.tick()
        #expect(model.storyDay == today)
        #expect(model.plan.allSatisfy { $0.slot.start >= today })
        // K7: what the person changed is still in effect.
        #expect(model.plan.first { $0.id == item.id }?.slot.minutes == 15)
    }

    @Test func aDemoPersonsStoryNeverRestartsMidDemo() async throws {
        let model = try NotifierActionTests.model()
        model.completeOnboarding()
        model.switchPerson(to: .sam, clock: 11 * 60)
        let yesterday = try #require(model.calendar.date(byAdding: .day, value: -1, to: model.storyDay))
        try Self.run(model).storyDay = yesterday
        await model.tick()
        #expect(model.storyDay == yesterday && model.clockMinutes == 11 * 60)
        model.startNewDayIfNeeded()                                   // the app came forward
        #expect(model.storyDay == model.calendar.startOfDay(for: Date()) && model.clockMinutes == nil)
    }

    // MARK: A locked phone

    @Test func aFailedHealthReadKeepsTheWeek() async throws {
        let model = try await Self.model(Self.history())
        let before = model.plan.map(\.id)
        #expect(before.contains { $0.hasSuffix("running") })
        model.readHealth = { _ in nil }
        await model.refreshHealth()
        #expect(model.plan.map(\.id) == before && model.health.workouts.count == 16)
        // No workouts is an answer, not a failure: a person can delete them, or refuse the permission.
        model.readHealth = { _ in HealthHistory(readAt: Date()) }
        await model.refreshHealth()
        #expect(model.health.workouts.isEmpty)
    }

    @Test func aHistoryThatCantBeOpenedIsNotAnEmptyOne() throws {
        let url = FileManager.default.temporaryDirectory.appending(path: "history-\(UUID().uuidString).json")
        #expect(HealthHistory.cached(at: url) == HealthHistory())     // none yet
        try JSONEncoder.contract.encode(Self.history()).write(to: url)
        #expect(HealthHistory.cached(at: url)?.workouts.count == 16)
        // Unreadable, as iOS's encryption makes it while the phone is locked.
        try FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: url.path(percentEncoded: false))
        #expect(HealthHistory.cached(at: url) == nil)
    }

    /// iOS started the app for a Lock Screen tap: no week is made up, and the tap counts once Health opens.
    @Test func notTodayOnALockedPhoneWaitsForTheRealWeek() async throws {
        let history = Self.history()
        let id = try #require((try await Self.model(history)).plan.first { $0.slot.start > Date() }).id

        let model = try NotifierActionTests.model()
        model.healthIsLocked = true
        model.readHealth = { _ in nil }
        model.savedHistory = { nil }
        model.setConsent(uploads: true, research: false)
        model.completeOnboarding()
        model.switchPerson(to: .me)
        await model.refreshHealth()
        try await FirstDaysTests.settle(model)                        // so onboarding's own read can't be the one that opens it
        await model.tick()
        #expect(model.healthIsLocked && model.response == nil)        // no week was made up
        #expect(try model.context.fetch(FetchDescriptor<PlannedWorkout>()).isEmpty)
        await model.handleNotificationAction(.skipWorkout, NotePayload(planItemId: id))
        #expect(model.skippedItems.isEmpty)

        model.savedHistory = { history }                              // unlocked, before Health itself answers
        await model.refreshHealth()
        #expect(!model.healthIsLocked)
        // The skip plans again, and the newest plan is the one that counts.
        try await FirstDaysTests.wait { model.response != nil }
        #expect(model.response != nil)
        #expect(model.skippedItems.map(\.id) == [id])
    }

    /// The tap was in time, so it counts even when the phone is opened after the workout would have started.
    @Test func aNotTodaySaidInTimeCountsAfterTheStart() async throws {
        let model = try await Self.model(Self.history())
        let item = try #require(model.plan.first { $0.slot.start > Date() })
        #expect(!model.skip(item, answered: item.slot.start.addingTimeInterval(60)))
        #expect(model.skip(item, answered: item.slot.start.addingTimeInterval(-60)))
    }
}
