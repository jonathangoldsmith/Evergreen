import Foundation

/// How hard a planned workout will probably feel (learning loop Part 2, D2, D15,
/// D17, D26, D33): the person's median effort for this kind of workout. The
/// harness's `intensity()` in harness/harness/recommend/workouts.py is the same
/// rule, and contract/fixtures/intensity.json pins both.
struct Intensity: Equatable, Sendable {
    enum Word: String, Codable, Comparable, Sendable {
        case easy, moderate, hard

        static func < (a: Word, b: Word) -> Bool { a.rank < b.rank }
        private var rank: Int { self == .easy ? 0 : self == .moderate ? 1 : 2 }

        /// The rating the Done sheet, the Lock Screen and the Today card store
        /// for this answer, on the same scale (D16).
        var effort: Double { self == .easy ? 3 : self == .moderate ? 5 : 7 }
    }

    var effort: Double
    var word: Word
    /// How many past workouts the guess used.
    var basedOn: Int
    /// The plan eases this session ("kept easy").
    var eased: Bool
    /// The guess used workouts near the planned length, not all of that activity.
    var nearLength = true

    static let days = 60.0
    static let lengthBand = 0.25
    static let minimum = 3

    /// Apple Fitness's bands (D33): 3 or under easy, 7 or over hard, moderate between.
    static func word(for effort: Double) -> Word { effort <= 3 ? .easy : effort >= 7 ? .hard : .moderate }

    /// A workout's effort: its score, else from its average heart rate on Apple's scale, else 5 (D15).
    static func effort(of workout: Workout) -> Double {
        workout.effort ?? workout.avgHeartRate.map(TrainingInsights.estimatedEffort) ?? TrainingInsights.unratedEffort
    }

    /// Same activity in the 60 days before `now`; those within 25% of the planned
    /// minutes, or all of that activity when fewer than 3 are; fewer than 3 again
    /// means no guess.
    static func guess(workouts: [Workout], activityType: String, minutes: Double, now: Date, eased: Bool) -> Intensity? {
        let from = now.addingTimeInterval(-days * 86_400)
        let same = workouts.filter { $0.activityType == activityType && $0.start >= from && $0.start < now }
        let near = same.filter { abs($0.minutes - minutes) <= lengthBand * minutes }
        let used = near.count >= minimum ? near : same
        guard used.count >= minimum else { return nil }
        let effort = median(used.map(effort(of:)))
        return Intensity(effort: effort, word: word(for: effort), basedOn: used.count, eased: eased,
                         nearLength: near.count >= minimum)
    }

    /// The plan row's phrase (D8, D17): "likely moderate"; on an eased session
    /// "usually hard, kept easy", or "likely easy" when the history is easy too.
    var rowPhrase: String {
        easedFromHarder ? "usually \(word.rawValue), kept easy" : "likely \(word.rawValue)"
    }

    /// A plan line with the guess after it, for the Watch (D28): "Running · 45 min ·
    /// likely moderate". With no guess the line is exactly as before (P10).
    static func line(_ line: String, guess: Intensity?) -> String {
        guess.map { "\(line) · \($0.rowPhrase)" } ?? line
    }

    /// The sheet's and the preview's sentence, with a cue for during the workout
    /// (D26) and never an effort number (P2-F8): "Likely moderate, like your last 6
    /// runs of about this length. You could talk in short phrases."
    func sentence(activityType: String) -> String {
        if easedFromHarder {
            return "Usually \(word.rawValue), kept easy this time. \(Self.cue(.easy))"
        }
        let runs = Activity.noun(activityType) + "s"
        let like = nearLength ? "like your last \(basedOn) \(runs) of about this length" : "like your last \(basedOn) \(runs)"
        return "Likely \(word.rawValue), \(like). \(Self.cue(word))"
    }

    /// A talk test for each word (D26), in wellness wording.
    static func cue(_ word: Word) -> String {
        switch word {
        case .easy: "You could talk in full sentences."
        case .moderate: "You could talk in short phrases."
        case .hard: "You could say only a few words at a time."
        }
    }

    /// The Done sheet's line after a rating (D25): how it felt against the guess
    /// made before the workout. "Harder than your usual Thursday run."
    static func felt(_ rating: Word, against guess: Word, activityType: String, weekday: String) -> String {
        let usual = "your usual \(weekday) \(Activity.noun(activityType))"
        if rating > guess { return "Harder than \(usual)." }
        if rating < guess { return "Easier than \(usual)." }
        return "About as expected."
    }

    private var easedFromHarder: Bool { eased && word != .easy }

    private static func median(_ values: [Double]) -> Double {
        let sorted = values.sorted()
        let mid = sorted.count / 2
        return sorted.count % 2 == 1 ? sorted[mid] : (sorted[mid - 1] + sorted[mid]) / 2
    }
}
