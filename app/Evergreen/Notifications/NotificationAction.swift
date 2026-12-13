import Foundation
import UserNotifications

/// The guardrail's Lock Screen buttons (plan items 7 and 17). Answers that
/// need no screen run in the background; "A little" and "Yes" open the app
/// for the OSTRC questions (business notes BN1).
enum NotificationAction: String, CaseIterable, Sendable {
    case swapAccept = "swap.accept"
    case swapKeep = "swap.keep"
    case swapUndo = "swap.undo"
    case checkFresh = "check.fresh"
    case checkTired = "check.tired"
    case checkSore = "check.sore"
    case painNo = "pain.no"
    case painALittle = "pain.aLittle"
    case painYes = "pain.yes"
    case effortEasy = "effort.easy"
    case effortModerate = "effort.moderate"
    case effortHard = "effort.hard"
    /// "Not today" on the reminder before a workout: skips it without opening the app (learning loop D53).
    case skipWorkout = "plan.skip"

    static let morningCheckCategory = "MORNING_CHECK"
    static let painCategory = "PAIN_CHECKIN"
    static let swapDoneCategory = "SWAP_DONE"
    /// "How hard was your 45-minute run?" after a workout with no rating of the person's own (learning loop D24).
    static let effortCategory = "EFFORT_ASK"
    /// The reminder 30 minutes before a workout, with "Not today" (learning loop D53).
    static let reminderCategory = "WORKOUT_REMINDER"
    /// One swap category per note, since its buttons name the sizes.
    static let swapCategoryPrefix = "SWAP-"

    var morningCheck: MorningCheck? {
        switch self {
        case .checkFresh: .fresh
        case .checkTired: .tired
        case .checkSore: .sore
        default: nil
        }
    }

    var painAnswer: PainAnswer? {
        switch self {
        case .painNo: .no
        case .painALittle: .aLittle
        case .painYes: .yes
        default: nil
        }
    }

    var effortWord: Intensity.Word? {
        switch self {
        case .effortEasy: .easy
        case .effortModerate: .moderate
        case .effortHard: .hard
        default: nil
        }
    }

    static func action(_ action: NotificationAction, _ title: String, opensApp: Bool = false) -> UNNotificationAction {
        UNNotificationAction(identifier: action.rawValue, title: title, options: opensApp ? [.foreground] : [])
    }

    /// The categories that never change.
    static var fixedCategories: Set<UNNotificationCategory> {
        [
        UNNotificationCategory(identifier: morningCheckCategory, actions: [
            action(.checkFresh, "Fresh"), action(.checkTired, "Tired"), action(.checkSore, "Sore"),
        ], intentIdentifiers: []),
        UNNotificationCategory(identifier: painCategory, actions: [
            action(.painNo, "No"), action(.painALittle, "A little", opensApp: true), action(.painYes, "Yes", opensApp: true),
        ], intentIdentifiers: []),
        UNNotificationCategory(identifier: swapDoneCategory, actions: [action(.swapUndo, "Undo")], intentIdentifiers: []),
        UNNotificationCategory(identifier: effortCategory, actions: [
            action(.effortEasy, "Easy"), action(.effortModerate, "Moderate"), action(.effortHard, "Hard"),
        ], intentIdentifiers: []),
        UNNotificationCategory(identifier: reminderCategory, actions: [action(.skipWorkout, "Not today")], intentIdentifiers: []),
        ]
    }

    /// "Make it 12 km" / "Keep 18 km" for one swap note.
    static func swapCategory(id: String, flag: GuardrailFlag) -> UNNotificationCategory {
        UNNotificationCategory(identifier: swapCategoryPrefix + id, actions: [
            action(.swapAccept, GuardrailCopy.accept(flag)), action(.swapKeep, GuardrailCopy.keep(flag)),
        ], intentIdentifiers: [])
    }
}
