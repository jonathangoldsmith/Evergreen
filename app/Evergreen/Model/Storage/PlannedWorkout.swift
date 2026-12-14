import Foundation
import SwiftData

/// One of Evergreen's own planned workouts, kept until what became of it is known and sent
/// (docs/designs/evergreen-outcomes-recording.md). The week is made fresh each day, so without
/// this nothing on the phone remembers what yesterday's plan was.
@Model
final class PlannedWorkout {
    @Attribute(.unique) var itemId: String
    /// A `PlannedRecord`, JSON-encoded: always read and written whole.
    var data: Data
    /// When the workout ends, as the plan stands.
    var end: Date
    /// The `UploadEvent` last queued for it, JSON-encoded; nil until its first outcome.
    var sent: Data?

    init(_ record: PlannedRecord) {
        itemId = record.itemId
        data = (try? JSONEncoder().encode(record)) ?? Data()
        end = record.end
    }

    var record: PlannedRecord? {
        get { try? JSONDecoder().decode(PlannedRecord.self, from: data) }
        set {
            guard let newValue, let encoded = try? JSONEncoder().encode(newValue) else { return }
            data = encoded
            end = newValue.end
        }
    }
}

/// What the plan first said, what it became, and who changed it.
struct PlannedRecord: Codable, Equatable, Sendable {
    /// Something the person taught Evergreen, the person, or a calendar conflict.
    enum ChangedBy: String, Codable, Sendable { case learned, person, calendar }
    /// `unknown`: the phone has never read a workout from Apple Health, which a refused permission also looks like.
    enum Outcome: String, Codable, Sendable { case done, missed, skipped, unknown }

    var itemId: String
    var activityType: String
    var plannedStart: Date
    var plannedMinutes: Int
    var start: Date
    var end: Date
    var timeBy: ChangedBy?
    var lengthBy: ChangedBy?
    var easeBy: ChangedBy?
    var skipBy: ChangedBy?
    /// The person put back a change Evergreen had learned.
    var putBack = false
    var guess: Intensity.Word?

    var minutes: Int { Int((end.timeIntervalSince(start) / 60).rounded()) }
}
