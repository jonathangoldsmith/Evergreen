import Foundation
import SwiftData

/// Adds the planned workouts waiting for their outcome (evergreen-outcomes-recording.md).
enum EvergreenSchemaV5: VersionedSchema {
    static let versionIdentifier = Schema.Version(5, 0, 0)
    static var models: [any PersistentModel.Type] { EvergreenSchemaV4.models + [PlannedWorkout.self] }
}
