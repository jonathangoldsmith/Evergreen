import Foundation

/// When Today shows "Notifications are off". Onboarding's Allow row can be
/// skipped, and without notifications the moves, reminders and bedtime notes
/// never arrive; this is the way back in. It can be dismissed for good,
/// because notifications are optional and a "Don't Allow" may be on purpose.
enum NotificationsNotice {
    static let dismissedKey = "notifications_notice_dismissed"

    /// Only once the system has been asked what access the app has, so it
    /// doesn't flash on launch for someone who already allowed them.
    static func shows(access: NotificationAccess, checked: Bool, dismissed: Bool) -> Bool {
        checked && access != .on && !dismissed
    }
}
