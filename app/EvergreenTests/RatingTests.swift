import Foundation
import SwiftData
import Testing
import UserNotifications
@testable import Evergreen

/// The person's effort ratings (learning loop Part 2: D16, D24, D25, D27, D31,
/// D38; T18, T21, T22, T24, T26, T29): one owner writes them, the latest answer
/// wins, Apple Health is asked only after an answer, and Forget removes both copies.
@MainActor
struct RatingTests {
    /// Apple Health's effort samples, in memory.
    final class FakeEffortStore: EffortHealthStore {
        /// What the person answers to the write prompt.
        var allows = true
        var deletes = true
        private(set) var requests = 0
        private(set) var granted = false
        private(set) var samples: [String: (effort: Double, workoutId: String)] = [:]
        private(set) var deleted: [String] = []
        private var next = 0

        var canWrite: Bool { granted }

        func requestWrite() async -> Bool {
            requests += 1
            granted = allows
            return granted
        }

        func save(effort: Double, workoutId: String) async -> String? {
            guard granted else { return nil }
            next += 1
            samples["s\(next)"] = (effort, workoutId)
            return "s\(next)"
        }

        func delete(sampleIds: [String]) async -> Bool {
            guard deletes else { return false }
            for id in sampleIds { samples[id] = nil }
            deleted += sampleIds
            return true
        }
    }

    struct SaveFailed: Error {}

    static func model(_ store: FakeEffortStore = FakeEffortStore()) throws -> AppModel {
        UserDefaults.standard.removeObject(forKey: AppModel.dismissedEffortCardsKey)
        let container = try Storage.open(at: StorageTests.tempStore())
        NotifierActionTests.containers.append(container)
        let center = NotifierTests.FakeCenter()
        center.status = .notDetermined
        let model = AppModel(context: container.mainContext, memory: nil, notifier: Notifier(center: center), effortStore: store)
        model.calendarSync.accessForTesting = .notAsked
        return model
    }

    /// A workout logged on the phone, as the demo's "log a workout" does, without its tick.
    static func log(_ model: AppModel, _ workout: Workout) {
        let record = LoggedWorkout(workout)
        model.context.insert(record)
        model.runWorkoutsAppend(record)
        model.save()
    }

    static func run(_ id: String, endingMinutesAgo: Double, from now: Date, effort: Double? = nil) -> Workout {
        let end = now.addingTimeInterval(-endingMinutesAgo * 60)
        return Workout(id: id, activityType: "Running", start: end.addingTimeInterval(-45 * 60), end: end, effort: effort,
                       avgHeartRate: nil, source: .demo)
    }

    static func ratings(_ model: AppModel) throws -> [EffortRating] {
        try model.context.fetch(FetchDescriptor<EffortRating>())
    }

    // MARK: One owner (T29)

    @Test func theLatestAnswerWinsWhicheverPlaceItCameFrom() async throws {
        for (first, second) in [(EffortRating.Source.done, EffortRating.Source.lockScreen), (.lockScreen, .today)] {
            let model = try Self.model()
            #expect(await model.rate("w1", .hard, source: first))
            #expect(await model.rate("w1", .easy, source: second))
            let rows = try Self.ratings(model)
            #expect(rows.count == 1)
            #expect(rows.first?.effort == 3 && rows.first?.source == second)
            #expect(model.ratingEfforts == ["w1": 3])
        }
    }

    /// I4: the rating is the workout's effort for the guess, training load and the
    /// history the planner reads, over Apple's estimate.
    @Test func aRatingIsTheWorkoutsEffortEverywhere() async throws {
        let model = try Self.model()
        // The latest finished workout, so it counts in this week's load.
        let workout = try #require(model.workouts.filter { $0.end < model.now }.max { $0.end < $1.end })
        let before = model.insights
        let word: Intensity.Word = Intensity.effort(of: workout) == 7 ? .easy : .hard
        #expect(await model.rate(workout.id, word, source: .done))
        let rated = try #require(model.workouts.first { $0.id == workout.id })
        #expect(rated.effort == word.effort && rated.ratedBy == .person)
        #expect(model.insights.weekLoad != before.weekLoad)

        let estimated = Workout(id: "hk-9", activityType: "Running", start: Fixture.at(7), end: Fixture.at(8), effort: 4,
                                avgHeartRate: 140, source: .health, ratedBy: .apple)
        #expect(await model.rate("hk-9", .moderate, source: .done))
        let sent = HistoryPayload(HealthHistory(workouts: [model.rated(estimated)]), cal: Fixture.calendar).workouts
        #expect(sent.map(\.effort) == [5])
        #expect(sent.map(\.ratedBy) == ["person"])
    }

    /// P8: with no ratings, training load is exactly what the workouts say.
    @Test func withoutRatingsTrainingLoadIsUnchanged() throws {
        let model = try Self.model()
        let persona = Persona.load(model.persona.key, storyDay: model.storyDay)
        #expect(model.workouts == persona.workouts)
        #expect(model.insights == TrainingInsights(workouts: persona.workouts, storyDay: model.storyDay))
    }

    // MARK: Apple Health (D16, P7)

    /// P7: nothing asks for write access until the person answers; a workout
    /// that isn't in Apple Health never asks.
    @Test func healthIsAskedOnlyAfterAnAnswer() async throws {
        let store = FakeEffortStore()
        let model = try Self.model(store)
        let workout = try #require(model.workouts.first { $0.end < model.now })
        let completion = Completion(planItemId: "x", workoutId: workout.id, points: 10, comeback: false)
        _ = model.asksEffort(for: completion)
        _ = model.feltLine(for: completion, rating: .easy)
        _ = model.todayCards
        await model.writePendingRatings()
        #expect(store.requests == 0)

        #expect(await model.rate(workout.id, .easy, source: .done))
        #expect(store.requests == 0)
        #expect(store.samples.isEmpty)
    }

    @Test func anAnswerIsSavedToTheWorkoutInHealthAndReplacedByTheNext() async throws {
        let store = FakeEffortStore()
        let model = try Self.model(store)
        #expect(await model.rate("hk-1", .moderate, source: .done))
        #expect(store.requests == 1)
        #expect(store.samples.map(\.value.effort) == [5])
        #expect(try Self.ratings(model).first?.healthSampleIds == ["s1"])

        #expect(await model.rate("hk-1", .hard, source: .today))
        #expect(store.deleted == ["s1"])
        #expect(store.samples.map(\.value.effort) == [7])
        #expect(try Self.ratings(model).first?.healthSampleIds == ["s2"])
    }

    @Test func withWriteAccessRefusedTheRatingStaysOnThePhone() async throws {
        let store = FakeEffortStore()
        store.allows = false
        let model = try Self.model(store)
        #expect(await model.rate("hk-1", .moderate, source: .done))
        #expect(model.ratingEfforts == ["hk-1": 5])
        #expect(store.samples.isEmpty)
        #expect(try Self.ratings(model).first?.healthSampleIds == [])
    }

    // MARK: The Lock Screen (D24, D31)

    @Test func theLockScreenAnswerIsSavedAndReachesHealthWhenTheAppOpens() async throws {
        let store = FakeEffortStore()
        let model = try Self.model(store)
        await model.handleNotificationAction(.effortHard, NotePayload(workoutId: "hk-2"))
        #expect(model.ratingEfforts == ["hk-2": 7])
        #expect(store.requests == 0)

        await model.writePendingRatings()
        #expect(store.requests == 1)
        #expect(store.samples["s1"]?.workoutId == "hk-2")
        #expect(store.samples["s1"]?.effort == 7)
        await model.writePendingRatings()
        #expect(store.samples.count == 1)
    }

    @Test func aLockScreenAnswerThatCantBeSavedLeavesTheWorkoutUnrated() async throws {
        let model = try Self.model()
        model.saveRatings = { _ in throw SaveFailed() }
        await model.handleNotificationAction(.effortEasy, NotePayload(workoutId: "hk-3"))
        #expect(model.ratingEfforts.isEmpty)
        #expect(try Self.ratings(model).isEmpty)
    }

    @Test func aRatingThatCantBeSavedIsReported() async throws {
        let store = FakeEffortStore()
        let model = try Self.model(store)
        model.saveRatings = { _ in throw SaveFailed() }
        #expect(await model.rate("hk-4", .hard, source: .done) == false)
        #expect(model.ratingEfforts.isEmpty)
        #expect(store.requests == 0)
        model.saveRatings = { try $0.save() }
        #expect(await model.rate("hk-4", .hard, source: .done))
        #expect(model.ratingEfforts == ["hk-4": 7])
    }

    @Test func theEffortQuestionHasItsOwnLockScreenButtons() throws {
        let category = try #require(NotificationAction.fixedCategories.first { $0.identifier == NotificationAction.effortCategory })
        #expect(category.actions.map(\.title) == ["Easy", "Moderate", "Hard"])
        #expect(category.actions.allSatisfy { $0.options.isEmpty })
        #expect(category.actions.compactMap { NotificationAction(rawValue: $0.identifier)?.effortWord } == [.easy, .moderate, .hard])
        let payload = try #require(NotePayload(userInfo: NotePayload(workoutId: "hk-5").userInfo()))
        #expect(payload.workoutId == "hk-5")
    }

    // MARK: The Done sheet (P6, D25)

    @Test func theDoneSheetAsksOnlyWithoutTheirOwnRating() async throws {
        let model = try Self.model()
        let workout = try #require(model.workouts.first { $0.end < model.now })
        let completion = Completion(planItemId: "x", workoutId: workout.id, points: 10, comeback: false)
        #expect(model.asksEffort(for: completion))
        #expect(await model.rate(workout.id, .moderate, source: .lockScreen))
        #expect(!model.asksEffort(for: completion))
        #expect(!model.asksEffort(for: Completion(planItemId: "x", workoutId: "gone", points: 10, comeback: false)))
    }

    @Test func theFeltLineComparesWithTheGuessFromBeforeTheWorkout() throws {
        let model = try Self.model()
        let past = model.workouts.filter { $0.end < model.now }.sorted { $0.start < $1.start }
        func guess(_ w: Workout) -> Intensity? {
            Intensity.guess(workouts: model.workouts, activityType: w.activityType, minutes: w.minutes, now: w.start, eased: false)
        }
        let first = try #require(past.first)
        #expect(guess(first) == nil)
        #expect(model.feltLine(for: Completion(planItemId: "x", workoutId: first.id, points: 10, comeback: false), rating: .hard) == nil)

        let later = try #require(past.last { guess($0) != nil })
        let expected = try #require(guess(later))
        let completion = Completion(planItemId: "x", workoutId: later.id, points: 10, comeback: false)
        let day = Calendar.current.weekdaySymbols[Calendar.current.component(.weekday, from: later.start) - 1]
        let usual = "your usual \(day) \(Activity.noun(later.activityType))."
        #expect(model.feltLine(for: completion, rating: expected.word) == "About as expected.")
        if expected.word != .hard { #expect(model.feltLine(for: completion, rating: .hard) == "Harder than \(usual)") }
        if expected.word != .easy { #expect(model.feltLine(for: completion, rating: .easy) == "Easier than \(usual)") }
    }

    // MARK: The Today card (D27, P9)

    /// P9: a demo person's scripted history adds no card; Today is exactly as before.
    @Test func scriptedHistoryAddsNoCard() throws {
        let model = try Self.model()
        #expect(model.effortCardWorkout == nil)
        #expect(!model.todayCards.contains { if case .effort = $0 { true } else { false } })
    }

    @Test func theCardAsksAboutTheLatestUnratedWorkoutUntilAnsweredOrClosed() async throws {
        let model = try Self.model()
        let now = model.now
        Self.log(model, Self.run("old", endingMinutesAgo: 3 * 24 * 60, from: now))
        Self.log(model, Self.run("rated", endingMinutesAgo: 60, from: now, effort: 6))
        Self.log(model, Self.run("a", endingMinutesAgo: 26 * 60, from: now))
        Self.log(model, Self.run("b", endingMinutesAgo: 5 * 60, from: now))
        #expect(model.effortCardWorkout?.id == "b")
        #expect(model.todayCards.last == .effort(try #require(model.effortCardWorkout)))

        #expect(await model.rate("b", .easy, source: .today))
        #expect(model.effortCardWorkout?.id == "a")
        model.dismissEffortCard(try #require(model.effortCardWorkout))
        #expect(model.effortCardWorkout == nil)
    }

    @Test func aDemoRunStartingOverForgetsItsRatings() async throws {
        let model = try Self.model()
        #expect(await model.rate("demo-1", .hard, source: .done))
        #expect(await model.rate("hk-1", .hard, source: .done))
        model.switchPerson(to: .sam)
        #expect(model.ratingEfforts == ["hk-1": 7])
    }

    // MARK: Your data (D29, D38)

    @Test func forgetRatingsRemovesThemFromThePhoneAndHealth() async throws {
        let store = FakeEffortStore()
        let model = try Self.model(store)
        let workout = try #require(model.workouts.first { $0.end < model.now })
        #expect(await model.rate("hk-1", .hard, source: .done))
        #expect(await model.rate(workout.id, .hard, source: .done))
        #expect(model.ratingEfforts.count == 2)

        #expect(await model.forgetRatings())
        #expect(model.ratingEfforts.isEmpty)
        #expect(store.samples.isEmpty)
        #expect(store.deleted == ["s1"])
        #expect(model.workouts.first { $0.id == workout.id } == workout)
        // Saying it again brings it back.
        #expect(await model.rate("hk-1", .easy, source: .done))
        #expect(model.ratingEfforts == ["hk-1": 3])
    }

    @Test func whenHealthWontDeleteNothingIsForgotten() async throws {
        let store = FakeEffortStore()
        let model = try Self.model(store)
        #expect(await model.rate("hk-1", .hard, source: .done))
        store.deletes = false
        #expect(await model.forgetRatings() == false)
        #expect(model.ratingEfforts == ["hk-1": 7])
        #expect(store.samples.count == 1)
    }
}
