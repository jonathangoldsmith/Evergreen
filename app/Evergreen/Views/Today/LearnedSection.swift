import SwiftUI

/// "What Evergreen has learned" in Your data: the usual times, lengths, kept-easy
/// and left-off answers the person gave, each with Forget (learning loop Parts 1 and 3). Forget is plain, not destructive: saying it again
/// brings it back (learning loop plan, Design).
struct LearnedSection: View {
    @Environment(AppModel.self) private var model
    @State private var failed = false
    @State private var ratingsFailed = false

    var body: some View {
        Section {
            if model.usualTimes.isEmpty && model.learnedAnswers.isEmpty && model.ratingEfforts.isEmpty {
                Text("Nothing yet. When you change a workout and say it’s usual, it shows up here.")
                    .foregroundStyle(Theme.textMuted)
            }
            ForEach(model.usualTimes) { usual in
                HStack(alignment: .firstTextBaseline, spacing: Theme.md) {
                    Text(model.sentence(for: usual))
                        .foregroundStyle(Theme.text)
                    Spacer(minLength: Theme.sm)
                    Button("Forget") {
                        Task { failed = !(await model.forget(usual)) }
                    }
                    .buttonStyle(.borderless)
                    .foregroundStyle(Theme.text)
                }
            }
            ForEach(model.learnedAnswers) { answer in
                HStack(alignment: .firstTextBaseline, spacing: Theme.md) {
                    Text(model.sentence(for: answer))
                        .foregroundStyle(Theme.text)
                    Spacer(minLength: Theme.sm)
                    Button("Forget") {
                        Task { failed = !(await model.forget(answer)) }
                    }
                    .buttonStyle(.borderless)
                    .foregroundStyle(Theme.text)
                }
            }
            // Ratings given in Evergreen (D29, D38): Forget also removes them from Apple Health.
            if !model.ratingEfforts.isEmpty {
                HStack(alignment: .firstTextBaseline, spacing: Theme.md) {
                    Text(ratingsLine)
                        .foregroundStyle(Theme.text)
                    Spacer(minLength: Theme.sm)
                    Button("Forget ratings") {
                        Task { ratingsFailed = !(await model.forgetRatings()) }
                    }
                    .buttonStyle(.borderless)
                    .foregroundStyle(Theme.text)
                }
            }
        } header: {
            Text("What Evergreen has learned")
        } footer: {
            Text(footer)
        }
        .listRowBackground(Theme.card)
        .task { await model.refreshLearned() }
    }

    private var ratingsLine: String {
        let count = model.ratingEfforts.count
        return "Your ratings: \(count) workout\(count == 1 ? "" : "s") rated in Evergreen"
    }

    private var footer: String {
        if failed { return "Couldn’t forget that. Try again." }
        if ratingsFailed { return "Couldn’t forget your ratings. Try again." }
        return model.ratingEfforts.isEmpty ? "Forget puts your plan back."
            : "Forget puts your plan back. Forget ratings also removes them from Apple Health."
    }
}
