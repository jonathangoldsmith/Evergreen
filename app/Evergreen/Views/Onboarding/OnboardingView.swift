import SwiftUI

/// Onboarding (design decision 3): Welcome, the three permissions on one
/// page, the range setup (what leaves your phone, training calendars, injury),
/// then Today.
struct OnboardingView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var page = Page.welcome

    /// Pages push in from the right and out to the left, or fade under Reduce
    /// Motion (design decision 16). Welcome and the friend's page each keep to
    /// one side, so Back goes the other way.
    private var push: AnyTransition { reduceMotion ? .opacity : Theme.Motion.push }
    private func side(_ edge: Edge) -> AnyTransition { reduceMotion ? .opacity : .move(edge: edge) }

    enum Page { case welcome, permissions, range, friend }

    var body: some View {
        // A stack, not a Group, so onboarding leaves as one piece: through a Group,
        // the last page would push out to the left as Today fades in.
        ZStack {
            switch page {
            case .welcome:
                WelcomeView(onStart: { page = .permissions }, onFriendCode: { page = .friend })
                    .transition(side(.leading))
            case .permissions:
                PermissionsView(onContinue: { page = .range })
                    .transition(push)
            case .range:
                RangeSetupView(onFinish: finish)
                    .transition(push)
            case .friend:
                FriendSetupView(onBack: { page = .welcome })
                    .transition(side(.trailing))
            }
        }
        .animation(Theme.Motion.move(), value: page)
    }

    /// Onboarding ends, then the agent's first tick (`completeOnboarding`).
    private func finish() {
        model.completeOnboarding()
    }
}
