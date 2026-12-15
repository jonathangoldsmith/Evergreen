import Foundation
import SwiftData

/// Every schema the app has shipped, oldest first, and how to move between them.
enum EvergreenMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [EvergreenSchemaV1.self, EvergreenSchemaV2.self, EvergreenSchemaV3.self, EvergreenSchemaV4.self,
                                                          EvergreenSchemaV5.self] }

    static var stages: [MigrationStage] {
        [
            .lightweight(fromVersion: EvergreenSchemaV1.self, toVersion: EvergreenSchemaV2.self),
            .lightweight(fromVersion: EvergreenSchemaV2.self, toVersion: EvergreenSchemaV3.self),
            .lightweight(fromVersion: EvergreenSchemaV3.self, toVersion: EvergreenSchemaV4.self),
            .lightweight(fromVersion: EvergreenSchemaV4.self, toVersion: EvergreenSchemaV5.self),
        ]
    }
}
