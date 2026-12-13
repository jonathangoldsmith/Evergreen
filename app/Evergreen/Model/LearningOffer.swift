import Foundation

/// One question Evergreen asks on Today from what the person already told it
/// another way (learning loop Part 3): two of their own "Hard" ratings on one
/// weekday's workout offer to keep it easy (D52); two skips of it offer to leave
/// it off (D54). Nothing changes until they say yes.
struct LearningOffer: Hashable, Sendable, Identifiable {
    enum Kind: String, Hashable, Sendable {
        case keepEasy, leaveOff
    }

    var kind: Kind
    /// The memory's weekday, 1 = Monday.
    var weekday: Int
    var activityType: String
    /// The latest rated or skipped workout's hour, for the answer's line (P3-R3).
    var hour: Int
    /// The newest rating or skip the offer rests on. An answer or Not now marks it,
    /// so the question comes back only after two newer ones.
    var latest: Date

    var id: String { "\(kind.rawValue)-\(weekday)-\(activityType)" }

    /// "Wednesday runs"
    func runs(_ calendar: Calendar) -> String {
        "\(calendar.weekdaySymbols[weekday % 7]) \(Activity.noun(activityType))s"
    }

    /// "Your last two Wednesday runs felt hard."
    func observation(_ calendar: Calendar) -> String {
        switch kind {
        case .keepEasy: "Your last two \(runs(calendar)) felt hard."
        case .leaveOff: "You skipped your last two \(runs(calendar))."
        }
    }

    /// "Keep Wednesday runs easy from now on?"
    func question(_ calendar: Calendar) -> String {
        switch kind {
        case .keepEasy: "Keep \(runs(calendar)) easy from now on?"
        case .leaveOff: "Leave \(runs(calendar)) off from now on?"
        }
    }

    var yes: String {
        switch kind {
        case .keepEasy: "Keep them easy"
        case .leaveOff: "Leave them off"
        }
    }
}
