import Foundation
import SwiftData
import Testing
@testable import Evergreen

/// What someone new gets outside a demo: their own week, never a demo person's, even with no
/// workouts in Apple Health or no permission to read it.
@MainActor
@Suite(.serialized)
struct FirstDaysTests {
    /// A fresh install with the demo controls off (as in a release build) and this answer from Health.
    static func model(_ history: HealthHistory?, saved: HealthHistory? = HealthHistory()) throws -> AppModel {
        let model = try NotifierActionTests.model()
        model.demoControlsOn = { false }
        model.readHealth = { _ in history }
        model.savedHistory = { saved }
        return model
    }

    /// Waits for what onboarding started: its own read of Apple Health, then the first plan.
    static func settle(_ model: AppModel) async throws {
        try await wait { model.todayIsLoaded }
    }

    /// Up to 10 seconds, for a slow test machine.
    static func wait(until done: () -> Bool) async throws {
        for _ in 0..<500 where !done() { try await Task.sleep(for: .milliseconds(20)) }
    }

    @Test(arguments: [true, false])
    func someoneNewGetsTheirOwnStarterWeek(healthAllowed: Bool) async throws {
        let model = try Self.model(healthAllowed ? HealthHistory(readAt: Date()) : nil)
        defer { model.starterFrom = nil }
        model.completeOnboarding()
        #expect(model.persona.key == .me)                             // at once, so no demo plan is ever shown
        try await Self.settle(model)
        let week = model.plan
        #expect(week.count == 2 && week.allSatisfy { $0.id.hasPrefix("plan-me-") && $0.slot.activityType == "Walking" })
        #expect(model.starterFrom == model.storyDay)
        #expect(model.reason(for: try #require(week.first)) == "A short walk to start while I learn your routine.")
    }

    @Test func aRunnerGetsTheirUsualWeekAndNoWalks() async throws {
        let model = try Self.model(RealWeekTests.history())
        model.completeOnboarding()
        try await Self.settle(model)
        #expect(model.persona.key == .me && model.starterFrom == nil)
        #expect(!model.plan.isEmpty && model.plan.allSatisfy { $0.slot.activityType == "Running" })
    }

    /// Until Health has answered nothing is planned, so nothing made up reaches the calendar or the Watch.
    @Test func nothingIsPlannedBeforeHealthAnswers() async throws {
        let model = try Self.model(nil, saved: nil)
        model.completeOnboarding()
        try await Self.settle(model)
        #expect(model.waitsForHealth && model.response == nil && model.starterFrom == nil)
    }

    @Test func aDemoStillStartsWithJordan() async throws {
        let model = try Self.model(HealthHistory(readAt: Date()))
        model.demoControlsOn = { true }
        model.completeOnboarding()
        try await Self.settle(model)
        #expect(model.persona.key == .jordan)
        model.leaveDemoIfOff()
        #expect(model.persona.key == .jordan)

        // Turned off in iOS Settings: back to the person's own week when the app comes forward.
        model.demoControlsOn = { false }
        model.leaveDemoIfOff()
        await model.refreshHealth()
        defer { model.starterFrom = nil }
        #expect(model.persona.key == .me && model.plan.count == 2)
    }

    /// Notifications are allowed during onboarding, while the plan is still a demo person's.
    @Test func noDemoRemindersBeforeOnboardingEnds() async throws {
        let container = try Storage.open(at: StorageTests.tempStore())
        NotifierActionTests.containers.append(container)
        let center = NotifierTests.FakeCenter()
        let model = AppModel(context: container.mainContext, notifier: Notifier(center: center))
        model.calendarSync.accessForTesting = .notAsked
        #expect(!model.onboarded && !model.plan.isEmpty)
        await model.refreshNotifications()
        #expect(center.requests.isEmpty)
    }
}
