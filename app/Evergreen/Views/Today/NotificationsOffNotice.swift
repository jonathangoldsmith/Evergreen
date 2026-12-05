import SwiftUI

/// Shown on Today when notifications are off (`NotificationsNotice`), like
/// `CalendarOffNotice`: a line, the reason, and a way to turn them on.
struct NotificationsOffNotice: View {
    var onDismiss: () -> Void
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.sm) {
            HStack(alignment: .firstTextBaseline) {
                Label("Notifications are off", systemImage: "bell.slash")
                    .font(.headline)
                    .foregroundStyle(Theme.text)
                Spacer()
                Button("Dismiss", systemImage: "xmark", action: onDismiss)
                    .labelStyle(.iconOnly)
                    .font(.footnote)
                    .foregroundStyle(Theme.textMuted)
                    .frame(minWidth: 44, minHeight: 44)
            }
            Text("Turn them on and I'll tell you when I move a workout, and when to get to bed before a long run.")
                .font(.body)
                .foregroundStyle(Theme.textMuted)
            Button("Turn on notifications", action: turnOn)
                .buttonStyle(GhostButtonStyle())
                .padding(.top, Theme.xs)
        }
    }

    /// Asks the first time; after a "Don't Allow" only Settings can turn them on.
    private func turnOn() {
        if model.notificationAccess == .notAsked {
            Task { await model.requestNotificationAccess() }
        } else if let settings = URL(string: UIApplication.openNotificationSettingsURLString) {
            openURL(settings)
        }
    }
}
