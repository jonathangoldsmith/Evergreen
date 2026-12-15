import Foundation
import SwiftData
import Testing
@testable import Evergreen

/// The V4 → V5 store migration keeps everything and adds the planned workouts waiting for their outcome.
@MainActor
struct StorageV5Tests {
    @Test func aV4StoreOpensWithItsRatingsAndKeepsAPlannedWorkout() throws {
        let url = StorageTests.tempStore()
        do {
            let schema = Schema(versionedSchema: EvergreenSchemaV4.self)
            let old = try ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, url: url))
            old.mainContext.insert(EffortRating(workoutId: "hk-1", effort: 5, source: .done, at: Fixture.at(9)))
            old.mainContext.insert(CheckInRecord(runKey: "runna|x", answer: .sore, at: Fixture.at(7)))
            try old.mainContext.save()
        }
        let container = try Storage.open(at: url)
        let context = container.mainContext
        #expect(try context.fetch(FetchDescriptor<EffortRating>()).map(\.effort) == [5])
        #expect(try context.fetch(FetchDescriptor<CheckInRecord>()).count == 1)
        let record = PlannedRecord(itemId: "plan-x", activityType: "Running", plannedStart: Fixture.at(7), plannedMinutes: 45,
                                   start: Fixture.at(8), end: Fixture.at(8, 35), timeBy: .learned, putBack: true, guess: .hard)
        context.insert(PlannedWorkout(record))
        try context.save()
        let saved = try #require(try context.fetch(FetchDescriptor<PlannedWorkout>()).first)
        #expect(saved.record == record && saved.end == record.end && saved.sent == nil)
    }
}
