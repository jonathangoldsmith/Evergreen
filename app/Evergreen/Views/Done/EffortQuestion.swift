import SwiftUI

/// The Done sheet's "How hard did it feel?" (learning loop D16), asked only when
/// the finished workout has no rating of the person's own (P6); closing the sheet
/// skips it. After an answer, one muted line compares it with the guess the plan
/// showed (D25). A failed save says so, with Try again (D31).
struct EffortQuestion: View {
    let completion: Completion

    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var answered: Intensity.Word?
    @State private var failed: Intensity.Word?
    @State private var saving = false

    static let ask = "How hard did it feel?"

    var body: some View {
        if let answered {
            if let line = model.feltLine(for: completion, rating: answered) {
                Text(line)
                    .font(.body)
                    .foregroundStyle(Theme.textMuted)
                    .multilineTextAlignment(.center)
                    .transition(Theme.Motion.swap)
            }
        } else if asks {
            VStack(spacing: Theme.sm) {
                Text(Self.ask)
                    .font(.headline)
                    .foregroundStyle(Theme.text)
                if failed != nil {
                    Text("Couldn’t save that.")
                        .font(.footnote)
                        .foregroundStyle(Theme.textMuted)
                }
                ChoiceRow(oneLine: true) {
                    if let failed {
                        Button("Try again") { answer(failed) }
                            .buttonStyle(GhostButtonStyle())
                    } else {
                        ForEach(EffortCard.choices, id: \.self) { word in
                            Button(word.label) { answer(word) }
                                .buttonStyle(GhostButtonStyle())
                        }
                    }
                }
                .disabled(saving)
            }
            .accessibilityElement(children: .contain)
            .transition(Theme.Motion.swap)
        }
    }

    /// The rating counts before Apple Health has it, so the question stays until
    /// there's a line to take its place.
    private var asks: Bool { saving || model.asksEffort(for: completion) }

    private func answer(_ word: Intensity.Word) {
        saving = true
        Task {
            if await model.rate(completion.workoutId, word, source: .done) {
                // The buddy and the points above move down as the buttons go.
                withAnimation(reduceMotion ? nil : Theme.Motion.enter()) { answered = word }
                failed = nil
            } else {
                failed = word
            }
            saving = false
        }
    }
}
