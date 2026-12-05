import Foundation
import Testing
@testable import Evergreen

/// No agent during onboarding. Before the training-calendar step a Runna run
/// reads as a meeting, and a tick then moved Evergreen's run and sent a
/// notification mid-onboarding. The first tick comes when onboarding ends.
@MainActor
struct OnboardingTickTests {
    @Test func theAgentWaitsForOnboardingToEnd() async throws {
        let model = try NotifierActionTests.model()
        #expect(!model.onboarded)
        await model.tick()
        #expect(model.agentName.isEmpty)
        #expect(model.response == nil)

        model.completeOnboarding()
        await model.tick()
        #expect(!model.agentName.isEmpty)
    }
}
