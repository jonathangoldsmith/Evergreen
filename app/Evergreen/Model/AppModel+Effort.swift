import Foundation
import os
import SwiftData

/// The person's effort ratings (learning loop Part 2: D16, D24, D25, D27, D31,
/// D38). `rate` is the one place a rating is written and `forgetRatings` the one
/// place they are removed, from the phone and from Apple Health.
extension AppModel {
    static let dismissedEffortCardsKey = "effort_card_dismissed"
    static let effortAskedKey = "effort_asked_workouts"
    private static let ratingLog = Logger(subsystem: "com.evergreentraining.app", category: "health")

    /// A workout with the rating the person gave in Evergreen, when there is one.
    /// It wins over Apple Health's scores, the person's or Apple's estimate.
    func rated(_ workout: Workout) -> Workout {
        guard let effort = ratingEfforts[workout.id] else { return workout }
        var rated = workout
        rated.effort = effort
        rated.ratedBy = .person
        return rated
    }

    /// Saves how hard a workout felt; a later answer replaces an earlier one. From
    /// the Done sheet or the Today card it is also written to Apple Health, asking
    /// for write access the first time (P7); from the Lock Screen that waits until
    /// the app is next open. False when the rating couldn't be saved (D31).
    @discardableResult
    func rate(_ workoutId: String, _ word: Intensity.Word, source: EffortRating.Source) async -> Bool {
        let existing = rating(for: workoutId)
        let row = existing ?? EffortRating(workoutId: workoutId, effort: word.effort, source: source, at: Date())
        row.effort = word.effort
        row.sourceRaw = source.rawValue
        row.at = Date()
        if existing == nil { context.insert(row) }
        do {
            try saveRatings(context)
        } catch {
            context.rollback()
            Self.ratingLog.error("Couldn't save a rating from \(source.rawValue, privacy: .public): \(error.localizedDescription, privacy: .public)")
            return false
        }
        save()
        if source != .lockScreen, workoutId.hasPrefix("hk-"), await effortStore.requestWrite() {
            await writeToHealth(workoutId)
        }
        return true
    }

    /// Writes ratings answered on the Lock Screen to Apple Health, once the app is open.
    func writePendingRatings() async {
        let pending = ((try? context.fetch(FetchDescriptor<EffortRating>())) ?? [])
            .filter { $0.workoutId.hasPrefix("hk-") && $0.healthSampleIds.isEmpty }
            .map(\.workoutId)
        guard !pending.isEmpty, await effortStore.requestWrite() else { return }
        for workoutId in pending { await writeToHealth(workoutId) }
    }

    /// "Forget ratings" in Your data (D29, D38): deletes Evergreen's effort samples
    /// from Apple Health, then the ratings on the phone. When Health refuses, the
    /// ratings stay, so nothing is half-forgotten.
    func forgetRatings() async -> Bool {
        let rows = (try? context.fetch(FetchDescriptor<EffortRating>())) ?? []
        let samples = rows.flatMap(\.healthSampleIds)
        if !samples.isEmpty, !(await effortStore.delete(sampleIds: samples)) {
            Self.ratingLog.error("Couldn't delete \(samples.count) effort samples from Apple Health")
            return false
        }
        for row in rows { context.delete(row) }
        do {
            try saveRatings(context)
        } catch {
            context.rollback()
            Self.ratingLog.error("Couldn't forget ratings: \(error.localizedDescription, privacy: .public)")
            return false
        }
        save()
        // Health no longer holds Evergreen's samples, so read Apple's scores again.
        if persona.key.isReal { await refreshHealth() }
        return true
    }

    /// The Done sheet asks "How hard did it feel?" only when the finished workout
    /// has no rating of the person's own, here or in Apple Health (P6).
    func asksEffort(for completion: Completion) -> Bool {
        guard let workout = workouts.first(where: { $0.id == completion.workoutId }) else { return false }
        return workout.ratedBy != .person
    }

    /// The Done sheet's line after an answer (D25): the answer against the guess the
    /// plan showed before the workout, from the workouts before it. Nil with no guess.
    func feltLine(for completion: Completion, rating: Intensity.Word) -> String? {
        guard let workout = workouts.first(where: { $0.id == completion.workoutId }) else { return nil }
        let item = plan.first { $0.id == completion.planItemId }
        let minutes = item.map { Double($0.slot.minutes) } ?? workout.minutes
        guard let guess = Intensity.guess(workouts: workouts, activityType: workout.activityType, minutes: minutes,
                                          now: workout.start, eased: false)
        else { return nil }
        let weekday = calendar.weekdaySymbols[calendar.component(.weekday, from: workout.start) - 1]
        return Intensity.felt(rating, against: guess.word, activityType: workout.activityType, weekday: weekday)
    }

    /// The Today card's workout (D27): the latest one from the last 2 days with no
    /// effort at all (not the person's, Apple's or Evergreen's), unless its card was
    /// closed. A demo person's scripted history never asks; a workout logged in the demo does.
    var effortCardWorkout: Workout? {
        let from = now.addingTimeInterval(-2 * 86_400)
        return (persona.key.isReal ? workouts : loggedWorkouts.map(rated))
            .filter { $0.end <= now && $0.end >= from && $0.minutes >= 10 && $0.effort == nil && !dismissedEffortCards.contains($0.id) }
            .max { $0.end < $1.end }
    }

    func dismissEffortCard(_ workout: Workout) {
        dismissedEffortCards.insert(workout.id)
        UserDefaults.standard.set(Array(dismissedEffortCards.suffix(100)), forKey: Self.dismissedEffortCardsKey)
    }

    /// "How hard was your 45-minute run?" on the Lock Screen (D24), once per workout:
    /// the latest finished workout from the last 12 hours with no rating of the
    /// person's own. Called when Apple Health reports a new workout.
    func askHowHardItFelt() async {
        guard persona.key.isReal else { return }
        let since = Date().addingTimeInterval(-12 * 3600)
        var asked = Set(UserDefaults.standard.stringArray(forKey: Self.effortAskedKey) ?? [])
        let open = health.workouts.filter { $0.end > since && $0.end <= Date() && $0.minutes >= 10 && $0.ratedBy != .person && !asked.contains($0.id) }
        guard let latest = open.max(by: { $0.end < $1.end }) else { return }
        await sendEffortAsk(for: latest)
        asked.formUnion(open.map(\.id))
        UserDefaults.standard.set(Array(asked.suffix(100)), forKey: Self.effortAskedKey)
    }

    private func sendEffortAsk(for workout: Workout) async {
        let ask = NotificationAction.fixedCategories.first { $0.identifier == NotificationAction.effortCategory }
        await notifier.sendNow((title: "How hard was your \(Self.effortName(workout))?", body: EffortCard.why),
                               id: "effort-\(StableHash.hex(workout.id, length: 12))", category: ask,
                               payload: NotePayload(workoutId: workout.id))
    }

    // MARK: Demo

    /// Jordan finishes tonight's run: the Done sheet asks how hard it felt and
    /// compares the answer with the guess.
    func finishTonightsRunDemo() {
        resetDemo()
        guard let run = plan.first(where: { $0.source == .plan && calendar.isDate($0.slot.start, inSameDayAs: storyDay) })
        else { return }
        logWorkout(Workout(id: "demo-\(UUID().uuidString)", activityType: run.slot.activityType, start: run.slot.start,
                           end: run.slot.end, effort: nil, avgHeartRate: nil, source: .demo))
        setClock(to: run.slot.end.addingTimeInterval(5 * 60))
    }

    /// A walk that ended 20 minutes ago: the Lock Screen asks how hard it was, as
    /// after an Apple Health workout, and Today asks until it is answered.
    func askEffortDemo() async {
        let end = now.addingTimeInterval(-20 * 60)
        let walk = Workout(id: "demo-\(UUID().uuidString)", activityType: "Walking", start: end.addingTimeInterval(-30 * 60),
                           end: end, effort: nil, avgHeartRate: nil, source: .demo)
        logWorkout(walk)
        await sendEffortAsk(for: walk)
    }

    /// "45-minute run": minutes to the nearest 5, and the activity's noun.
    static func effortName(_ workout: Workout) -> String {
        let minutes = max(5, Int((workout.minutes / 5).rounded()) * 5)
        return "\(minutes)-minute \(Activity.noun(workout.activityType))"
    }

    /// A demo person's run starting over forgets the ratings of its scripted
    /// workouts, so a rehearsal asks again. Apple Health workouts keep theirs.
    func forgetDemoRatings() {
        let demo = ((try? context.fetch(FetchDescriptor<EffortRating>())) ?? []).filter { !$0.workoutId.hasPrefix("hk-") }
        for row in demo { context.delete(row) }
        dismissedEffortCards = dismissedEffortCards.filter { $0.hasPrefix("hk-") }
        UserDefaults.standard.set(Array(dismissedEffortCards), forKey: Self.dismissedEffortCardsKey)
    }

    // MARK: Apple Health

    private func rating(for workoutId: String) -> EffortRating? {
        try? context.fetch(FetchDescriptor<EffortRating>(predicate: #Predicate { $0.workoutId == workoutId })).first
    }

    /// Saves the rating's sample, replacing the one saved before, once write access
    /// was asked for. Only Apple Health workouts can carry one; with access refused
    /// the save fails and the rating stays on the phone only.
    private func writeToHealth(_ workoutId: String) async {
        guard workoutId.hasPrefix("hk-"), let row = rating(for: workoutId) else { return }
        let effort = row.effort
        let old = row.healthSampleIds
        if !old.isEmpty, await effortStore.delete(sampleIds: old) {
            rating(for: workoutId)?.healthSampleIds.removeAll { old.contains($0) }
        }
        guard let sample = await effortStore.save(effort: effort, workoutId: workoutId) else {
            Self.ratingLog.info("A rating stays on the phone only: Apple Health didn't take it")
            try? saveRatings(context)
            return
        }
        // A later answer or a Forget while this one was saving: this sample is stale.
        guard let current = rating(for: workoutId), current.effort == effort else {
            _ = await effortStore.delete(sampleIds: [sample])
            try? saveRatings(context)
            return
        }
        current.healthSampleIds.append(sample)
        try? saveRatings(context)
    }
}
