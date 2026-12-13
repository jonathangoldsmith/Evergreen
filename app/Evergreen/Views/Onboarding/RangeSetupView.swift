import SwiftUI

/// The range setup after Permissions (plan item 4, design decision 3, BN2):
/// what leaves your phone, which calendars hold your training, the injury
/// question, and the check of the last year. People who onboarded before these steps see them once
/// (eng re-run R8), with "Not now" allowed once.
struct RangeSetupView: View {
    /// True for the one-time catch-up of an existing user.
    var catchUp = false
    let onFinish: () -> Void

    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var step = Step.consent

    /// Steps push like pages, or fade under Reduce Motion (design decision 16).
    private var stepTransition: AnyTransition { reduceMotion ? .opacity : Theme.Motion.push }

    enum Step: Int, CaseIterable { case consent, calendars, injury, backtest }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if catchUp && model.canDeferRangeSetup {
                HStack {
                    Spacer()
                    Button("Not now") { model.deferRangeSetup() }
                        .font(.body)
                        .foregroundStyle(Theme.textMuted)
                        .frame(minHeight: 44)
                }
                .padding(.horizontal, Theme.md)
            }
            Group {
                switch step {
                case .consent: ConsentStep(onDone: next)
                case .calendars: TrainingCalendarsStep(onDone: next)
                case .injury: InjuryStep(onDone: next)
                case .backtest: BacktestStep(onDone: next)
                }
            }
            // Inside the transition, so a step leaves the screen, margins and all.
            .padding(.horizontal, Theme.md)
            .transition(stepTransition)
        }
        .animation(Theme.Motion.move(), value: step)
        .padding(.bottom, Theme.lg)
        .background(Theme.surface)
    }

    private func next() {
        if let following = Step(rawValue: step.rawValue + 1) {
            step = following
        } else {
            model.finishRangeSetup()
            onFinish()
        }
    }
}
