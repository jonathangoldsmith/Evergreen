import Foundation

/// Where Evergreen writes the person's effort ratings in Apple Health (learning
/// loop D16, D38). `HealthEffortWriter` is HealthKit; tests pass a fake.
@MainActor
protocol EffortHealthStore: AnyObject {
    /// Evergreen may write workout effort.
    var canWrite: Bool { get }
    /// Asks for write access to workout effort (the system prompt shows once). True when granted.
    func requestWrite() async -> Bool
    /// Saves an effort sample related to the workout; the sample's id, or nil when it couldn't
    /// (no such workout in Health, access refused, an error).
    func save(effort: Double, workoutId: String) async -> String?
    /// Deletes samples Evergreen saved. False when any could not be deleted.
    func delete(sampleIds: [String]) async -> Bool
}
