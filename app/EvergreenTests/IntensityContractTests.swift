import Foundation
import Testing
import UserNotifications
@testable import Evergreen

/// The regression contract for the CEO review's additions (learning loop R-P2-10,
/// D39; T30) and the eased day (P2-A1): what must stay the same around the new
/// screens, each asserted at its owner.
@MainActor
struct IntensityContractTests {
    /// D28 and P10: tonight's run on the wrist carries the guess; with no guess the line is today's.
    @Test func theWatchLineCarriesTheGuessAndIsUnchangedWithoutOne() throws {
        #expect(Intensity.line("Running · 45 min", guess: nil) == "Running · 45 min")
        let guess = Intensity(effort: 5, word: .moderate, basedOn: 6, eased: false)
        #expect(Intensity.line("Running · 45 min", guess: guess) == "Running · 45 min · likely moderate")

        let model = try RatingTests.model()
        model.setClockMinutes(17 * 60)
        let item = try #require(model.todayPlan.first { model.completion(for: $0) == nil && $0.slot.end > model.now })
        let tonight = try #require(model.intensity(for: item))
        #expect(model.watchState.today == "\(Activity.title(item.slot.activityType)) · \(item.slot.minutes) min · \(tonight.rowPhrase)")
    }

    /// P11: the morning check, pain and swap Lock Screen buttons are as before.
    @Test func theOtherLockScreenButtonsAreUnchanged() throws {
        func actions(_ id: String) throws -> [String] {
            let category = try #require(NotificationAction.fixedCategories.first { $0.identifier == id })
            return category.actions.map { "\($0.identifier)|\($0.title)|\($0.options.contains(.foreground))" }
        }
        #expect(try actions("MORNING_CHECK") == ["check.fresh|Fresh|false", "check.tired|Tired|false", "check.sore|Sore|false"])
        #expect(try actions("PAIN_CHECKIN") == ["pain.no|No|false", "pain.aLittle|A little|true", "pain.yes|Yes|true"])
        #expect(try actions("SWAP_DONE") == ["swap.undo|Undo|false"])
        // Part 3 adds the reminder's "Not today" (I17); the others keep their ids and buttons (P11).
        #expect(try actions("WORKOUT_REMINDER") == ["plan.skip|Not today|false"])
        #expect(Set(NotificationAction.fixedCategories.map(\.identifier))
            == ["MORNING_CHECK", "PAIN_CHECKIN", "SWAP_DONE", "EFFORT_ASK", "WORKOUT_REMINDER"])
    }

    /// P2-A1: a workout is "kept easy" exactly when its reason says the load keeps it easy.
    @Test func keptEasyAgreesWithTheReason() throws {
        let model = try RatingTests.model()
        for item in model.plan {
            let reason = model.reason(for: item) ?? ""
            #expect(model.isKeptEasy(item) == reason.hasPrefix("Easy pace: your load is up"), "\(item.id): \(reason)")
        }
    }
}
