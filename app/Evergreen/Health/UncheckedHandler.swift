import Foundation

/// A system completion handler passed to the main actor: HealthKit's, which may
/// be called from any thread, and the notification center's, which must be called
/// on the main thread. Swift can't see either from its type.
struct UncheckedHandler: @unchecked Sendable {
    let call: () -> Void
}
