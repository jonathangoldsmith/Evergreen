import Foundation
import SwiftData
import Testing
@testable import Evergreen

/// The V3 → V4 store migration keeps everything and adds the effort ratings (learning loop Part 2).
@MainActor
struct StorageV4Tests {
    @Test func aV3StoreOpensWithItsReturnPlanAndTakesARating() throws {
        let url = StorageTests.tempStore()
        do {
            let schema = Schema(versionedSchema: EvergreenSchemaV3.self)
            let old = try ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, url: url))
            old.mainContext.insert(ReturnPlanState(start: Fixture.at(12), weekdays: [2, 4, 7], startMinute: 420, at: Fixture.at(12)))
            old.mainContext.insert(CheckInRecord(runKey: "runna|x", answer: .sore, at: Fixture.at(7)))
            try old.mainContext.save()
        }
        let container = try Storage.open(at: url)
        let context = container.mainContext
        #expect(try context.fetch(FetchDescriptor<ReturnPlanState>()).first?.weekdays == [2, 4, 7])
        #expect(try context.fetch(FetchDescriptor<CheckInRecord>()).count == 1)
        let rating = EffortRating(workoutId: "hk-1", effort: 5, source: .done, at: Fixture.at(9))
        rating.healthSampleIds = ["a", "b"]
        context.insert(rating)
        try context.save()
        let saved = try #require(try context.fetch(FetchDescriptor<EffortRating>()).first)
        #expect(saved.effort == 5 && saved.source == .done && saved.healthSampleIds == ["a", "b"])
    }
}
