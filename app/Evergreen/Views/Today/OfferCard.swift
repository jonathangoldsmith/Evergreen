import SwiftUI

/// "Keep Wednesday runs easy from now on?" after two of the person's own Hard
/// ratings, or "Leave Thursday runs off from now on?" after two skips (learning
/// loop D52, D54). A question, so it is the question card like `EffortCard`:
/// SF Pro and ghost buttons, read by VoiceOver as one sentence with the answers
/// as actions. Last in the stack.
struct OfferCard: View {
    let offer: LearningOffer

    @Environment(AppModel.self) private var model
    @Environment(\.colorScheme) private var colorScheme
    @State private var failed = false
    @State private var saving = false

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.sm) {
            Text(offer.question(model.calendar))
                .font(.headline)
                .foregroundStyle(Theme.text)
            Text(failed ? "Couldn’t save that." : offer.observation(model.calendar))
                .font(.footnote)
                .foregroundStyle(Theme.textMuted)
            ChoiceRow(oneLine: true) {
                Button(failed ? "Try again" : offer.yes) { answer() }
                    .buttonStyle(GhostButtonStyle())
            }
            .disabled(saving)
            .padding(.top, Theme.sm)
            Button("Not now") { model.dismissOffer(offer) }
                .font(.subheadline)
                .foregroundStyle(Theme.textMuted)
                .frame(minHeight: 44)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .agentCardBackground(colorScheme)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(offer.question(model.calendar)) \(failed ? "Couldn’t save that." : offer.observation(model.calendar))")
        .accessibilityActions {
            Button(offer.yes) { answer() }
            Button("Not now") { model.dismissOffer(offer) }
        }
    }

    private func answer() {
        saving = true
        Task {
            failed = !(await model.answerOffer(offer))
            saving = false
        }
    }
}
