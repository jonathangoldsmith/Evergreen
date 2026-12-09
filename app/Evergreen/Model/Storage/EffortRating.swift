import Foundation
import SwiftData

/// How hard a workout felt, as the person said in Evergreen (learning loop
/// Part 2, D16, D24, D27): on Apple's scale (3, 5 or 7). One per workout; the
/// latest answer wins. It counts as the workout's effort for the guess, training
/// load and the history the planner reads, and is also written to Apple Health
/// when the person allows it.
@Model
final class EffortRating {
    /// Where the answer came from.
    enum Source: String, Codable { case done, lockScreen, today }

    @Attribute(.unique) var workoutId: String
    var effort: Double
    var sourceRaw: String
    var at: Date
    /// The effort samples Evergreen saved to Apple Health for it, comma-separated,
    /// so Forget can remove them (D38). Empty until one is saved.
    var healthSampleIdsText = ""

    init(workoutId: String, effort: Double, source: Source, at: Date) {
        self.workoutId = workoutId
        self.effort = effort
        sourceRaw = source.rawValue
        self.at = at
    }

    var source: Source { Source(rawValue: sourceRaw) ?? .done }

    var healthSampleIds: [String] {
        get { healthSampleIdsText.split(separator: ",").map(String.init) }
        set { healthSampleIdsText = newValue.joined(separator: ",") }
    }
}
