import Foundation

/// What Evergreen read from Apple Health: recent workouts and, per day, minutes
/// asleep and resting heart rate. Kept in Application Support so the app opens
/// with your last-read history before HealthKit answers.
struct HealthHistory: Codable, Equatable, Sendable {
    struct Day: Codable, Equatable, Sendable {
        /// The local day (start of day) the night ended or the reading was taken.
        var date: Date
        var sleepMin: Double?
        var restingHeartRate: Double?
        /// The day's average heart rate variability (SDNN, ms). Read for 60
        /// days, for readiness only; it isn't sent to the planner.
        var hrv: Double? = nil
    }

    var workouts: [Workout] = []
    var days: [Day] = []
    var readAt: Date?

    /// The first day there's anything to plan from; nil when there's nothing.
    var historyStart: Date? { workouts.map(\.start).min() }

    // MARK: Cache

    static var cacheURL: URL {
        URL.applicationSupportDirectory.appending(path: "health-history.json")
    }

    /// The last-read history, or an empty one when there is none yet. Nil when there is one that
    /// can't be opened: the file is encrypted while the phone is locked, and iOS can start the app
    /// then for a Watch workout or a Lock Screen answer.
    static func cached(at url: URL = cacheURL) -> HealthHistory? {
        guard let data = try? Data(contentsOf: url) else {
            return FileManager.default.fileExists(atPath: url.path(percentEncoded: false)) ? nil : HealthHistory()
        }
        return (try? JSONDecoder.contract.decode(HealthHistory.self, from: data)) ?? HealthHistory()
    }

    func saveToCache() {
        guard let data = try? JSONEncoder.contract.encode(self) else { return }
        try? FileManager.default.createDirectory(at: URL.applicationSupportDirectory, withIntermediateDirectories: true)
        try? data.write(to: Self.cacheURL, options: [.atomic, .completeFileProtection])
    }
}
