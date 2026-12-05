import Foundation
import Testing
@testable import Evergreen

/// Today's "Notifications are off" notice: the way back in after skipping
/// onboarding's Allow row, hidden until the system has answered, and gone for
/// good once dismissed.
@MainActor
struct NotificationsNoticeTests {
    @Test func itShowsWhenNotificationsAreOffOrNeverAsked() {
        #expect(NotificationsNotice.shows(access: .off, checked: true, dismissed: false))
        #expect(NotificationsNotice.shows(access: .notAsked, checked: true, dismissed: false))
    }

    @Test func itHidesWhenNotificationsAreOn() {
        #expect(!NotificationsNotice.shows(access: .on, checked: true, dismissed: false))
    }

    @Test func itWaitsForTheSystemsAnswerSoItNeverFlashesOnLaunch() {
        #expect(!NotificationsNotice.shows(access: .notAsked, checked: false, dismissed: false))
    }

    @Test func aDismissalHidesItForGood() {
        #expect(!NotificationsNotice.shows(access: .off, checked: true, dismissed: true))
        #expect(!NotificationsNotice.shows(access: .notAsked, checked: true, dismissed: true))
    }

    @Test func refreshingAccessMarksItChecked() async throws {
        let model = try NotifierActionTests.model()
        #expect(!model.notificationAccessChecked)
        await model.refreshNotifications()
        #expect(model.notificationAccessChecked)
    }
}
