import SwiftUI

/// "What leaves your phone" (business notes BN2): asked before anything goes
/// to the harness or Amplitude. Research use is a separate tick, off by default.
/// Both lists must match what's sent, `BrakeSettingsSection`'s footer and
/// website/privacy.html; a change here bumps `AppModel.consentVersion`.
struct ConsentStep: View {
    let onDone: () -> Void

    @Environment(AppModel.self) private var model
    @State private var research = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.md) {
                    Text("What leaves your phone")
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(Theme.text)
                        .accessibilityAddTraits(.isHeader)
                    Text("To plan your week, check my suggestions and see how the app is used, I send this under anonymous IDs. No name or email. You can delete the copy on Evergreen's server any time in Your data.")
                        .font(.body)
                        .foregroundStyle(Theme.text)
                    list("Sent", symbol: "arrow.up.circle", items: [
                        "Your workouts, sleep and heart rate, to plan your week",
                        "When you're busy, not what the events are",
                        "Each planned workout and suggestion, what you changed and did, and weekly counts",
                        "How you feel before a run, how hard workouts felt, and your weekly pain answers",
                        "Any recent injury, how many months ago, and your answers about last year's runs",
                        "To Amplitude, for analytics: how you use the app, each workout's type and length, your device and rough location",
                    ])
                    list("Never sent", symbol: "lock", items: [
                        "Heart rate variability",
                        "Where an injury or pain is",
                        "Calendar event titles",
                    ])
                    Toggle(isOn: $research) {
                        Text("Let researchers use my answers, without my name, to study running injuries.")
                            .font(.body)
                            .foregroundStyle(Theme.text)
                    }
                    .tint(Theme.accent)
                    // Room for the switch's rounded end inside the scroll view's clip.
                    .padding(.trailing, Theme.xs)
                    .padding(.vertical, Theme.sm)
                    Text("Either way, the brake works on your phone. Sharing with a coach or a friend asks again.")
                        .font(.footnote)
                        .foregroundStyle(Theme.textMuted)
                }
                .padding(.top, Theme.lg)
            }
            VStack(spacing: Theme.sm) {
                Button("Allow and continue") {
                    model.setConsent(uploads: true, research: research)
                    onDone()
                }
                .buttonStyle(PrimaryButtonStyle())
                Button("Keep it on my phone") {
                    model.setConsent(uploads: false, research: false)
                    onDone()
                }
                .buttonStyle(GhostButtonStyle())
            }
            .padding(.top, Theme.md)
        }
        .onAppear { research = model.profile.researchAllowed }
    }

    @ScaledMetric(relativeTo: .body) private var iconWidth: CGFloat = 24

    private func list(_ title: String, symbol: String, items: [String]) -> some View {
        VStack(alignment: .leading, spacing: Theme.xs) {
            Text(title)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.textMuted)
                .accessibilityAddTraits(.isHeader)
            ForEach(items, id: \.self) { item in
                // One icon width for both lists, so the text lines up.
                Label {
                    Text(item)
                } icon: {
                    Image(systemName: symbol).frame(width: iconWidth)
                }
                .font(.body)
                .foregroundStyle(Theme.text)
            }
        }
    }
}
