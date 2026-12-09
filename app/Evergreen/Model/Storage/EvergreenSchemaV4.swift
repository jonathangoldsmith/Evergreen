import Foundation
import SwiftData

/// Adds the person's effort ratings (learning loop Part 2).
enum EvergreenSchemaV4: VersionedSchema {
    static let versionIdentifier = Schema.Version(4, 0, 0)
    static var models: [any PersistentModel.Type] { EvergreenSchemaV3.models + [EffortRating.self] }
}
