import SwiftUI

/// "What Evergreen has learned" in Your data: the usual times the person
/// gave, each with Forget. Forget is plain, not destructive: saying it again
/// brings it back (learning loop plan, Design).
struct LearnedSection: View {
    @Environment(AppModel.self) private var model
    @State private var failed = false

    var body: some View {
        Section {
            if model.usualTimes.isEmpty {
                Text("Nothing yet. When you move a workout and say it’s usual, it shows up here.")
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
        } header: {
            Text("What Evergreen has learned")
        } footer: {
            Text(failed ? "Couldn’t forget that. Try again." : "Forget puts your plan back.")
        }
        .listRowBackground(Theme.card)
        .task { await model.refreshLearned() }
    }
}
