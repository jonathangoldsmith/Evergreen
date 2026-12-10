import SwiftUI

/// "How hard was yesterday's 45-minute run?" for the latest workout from the last
/// 2 days with no rating (learning loop D27). A question, so it is the question
/// card: SF Pro and ghost buttons (design decision 14), read by VoiceOver as one
/// sentence with the answers as actions (design decision 16). Last in the stack.
struct EffortCard: View {
    let workout: Workout

    @Environment(AppModel.self) private var model
    @Environment(\.colorScheme) private var colorScheme
    /// The answer that couldn't be saved, for Try again (D31).
    @State private var failed: Intensity.Word?
    @State private var saving = false

    static let why = "One tap helps me guess how your next one will feel."
    static let choices: [Intensity.Word] = [.easy, .moderate, .hard]

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.sm) {
            Text(ask)
                .font(.headline)
                .foregroundStyle(Theme.text)
            Text(failed == nil ? Self.why : "Couldn’t save that.")
                .font(.footnote)
                .foregroundStyle(Theme.textMuted)
            ChoiceRow(oneLine: true) {
                if let failed {
                    Button("Try again") { answer(failed) }
                        .buttonStyle(GhostButtonStyle())
                } else {
                    ForEach(Self.choices, id: \.self) { word in
                        Button(word.label) { answer(word) }
                            .buttonStyle(GhostButtonStyle())
                    }
                }
            }
            .disabled(saving)
            .padding(.top, Theme.sm)
            Button("Not now") { model.dismissEffortCard(workout) }
                .font(.subheadline)
                .foregroundStyle(Theme.textMuted)
                .frame(minHeight: 44)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .agentCardBackground(colorScheme)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(ask) \(failed == nil ? Self.why : "Couldn’t save that.")")
        .accessibilityActions {
            ForEach(Self.choices, id: \.self) { word in
                Button(word.label) { answer(word) }
            }
            Button("Not now") { model.dismissEffortCard(workout) }
        }
    }

    /// "How hard was yesterday's 45-minute run?"
    private var ask: String {
        let calendar = model.calendar
        let day = calendar.isDate(workout.end, inSameDayAs: model.now) ? "today’s"
            : calendar.isDate(workout.end, inSameDayAs: model.now.addingTimeInterval(-86_400)) ? "yesterday’s"
            : calendar.weekdaySymbols[calendar.component(.weekday, from: workout.start) - 1] + "’s"
        return "How hard was \(day) \(AppModel.effortName(workout))?"
    }

    private func answer(_ word: Intensity.Word) {
        saving = true
        Task {
            failed = await model.rate(workout.id, word, source: .today) ? nil : word
            saving = false
        }
    }
}

extension Intensity.Word {
    /// "Easy", "Moderate", "Hard": the answers to "How hard did it feel?"
    var label: String { rawValue.capitalized }
}
