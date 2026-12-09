import Foundation
import HealthKit
import os

/// Writes and deletes the person's effort ratings in Apple Health. Only Apple
/// Health workouts ("hk-<uuid>") can carry one; Evergreen deletes only samples it saved.
@MainActor
final class HealthEffortWriter: EffortHealthStore {
    private static let log = Logger(subsystem: "com.evergreentraining.app", category: "health")
    private let store = Permissions.healthStore
    private let type = HKQuantityType(.workoutEffortScore)

    var canWrite: Bool {
        HKHealthStore.isHealthDataAvailable() && store.authorizationStatus(for: type) == .sharingAuthorized
    }

    func requestWrite() async -> Bool {
        guard HKHealthStore.isHealthDataAvailable() else { return false }
        do {
            try await store.requestAuthorization(toShare: [type], read: HealthReader.readTypes)
        } catch {
            Self.log.error("effort write access: \(error.localizedDescription, privacy: .public)")
        }
        return canWrite
    }

    func save(effort: Double, workoutId: String) async -> String? {
        guard canWrite, workoutId.hasPrefix("hk-"), let uuid = UUID(uuidString: String(workoutId.dropFirst(3))) else { return nil }
        let query = HKSampleQueryDescriptor(predicates: [.workout(HKQuery.predicateForObject(with: uuid))], sortDescriptors: [])
        guard let workout = try? await query.result(for: store).first else { return nil }
        let sample = HKQuantitySample(type: type, quantity: HKQuantity(unit: .appleEffortScore(), doubleValue: effort),
                                      start: workout.startDate, end: workout.endDate)
        do {
            try await store.relateWorkoutEffortSample(sample, with: workout, activity: nil)
            return sample.uuid.uuidString
        } catch {
            Self.log.error("effort write: \(error.localizedDescription, privacy: .public)")
            return nil
        }
    }

    func delete(sampleIds: [String]) async -> Bool {
        let uuids = Set(sampleIds.compactMap(UUID.init(uuidString:)))
        guard !uuids.isEmpty else { return true }
        let query = HKSampleQueryDescriptor(predicates: [.quantitySample(type: type, predicate: HKQuery.predicateForObjects(with: uuids))],
                                            sortDescriptors: [])
        do {
            let samples = try await query.result(for: store)
            if !samples.isEmpty { try await store.delete(samples) }
            return true
        } catch {
            Self.log.error("effort delete: \(error.localizedDescription, privacy: .public)")
            return false
        }
    }
}
