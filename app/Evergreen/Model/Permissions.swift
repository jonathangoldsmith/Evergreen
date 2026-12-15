import HealthKit

/// The Health permission prompt for onboarding, shown after a one-sentence
/// explainer that matches its usage string (design D16). A denial never blocks
/// the app: it plans the starter week instead. Calendar access lives in CalendarSync.
enum Permissions {
    static let healthStore = HKHealthStore()

    static func requestHealth() async {
        guard HKHealthStore.isHealthDataAvailable() else { return }
        try? await healthStore.requestAuthorization(toShare: [], read: HealthReader.readTypes)
    }
}
