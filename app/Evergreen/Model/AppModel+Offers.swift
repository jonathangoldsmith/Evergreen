import Foundation

/// The two questions Evergreen asks once from what the person already did
/// (learning loop Part 3): "Keep Wednesday runs easy from now on?" after two of
/// their own "Hard" ratings (D52), and "Leave Thursday runs off from now on?"
/// after two skips that stood (D54). Each answer is the same "Usually" answer the
/// change sheet stores; Not now waits for two newer ratings or skips.
extension AppModel {
    static let offerMarksKey = "learningOfferMarks"
    /// How far back the ratings and skips an offer rests on may go.
    static let offerWindow: TimeInterval = 28 * 86_400

    var learningOffers: [LearningOffer] {
        hardTwiceOffers() + skippedTwiceOffers()
    }

    /// "Keep them easy" or "Leave them off". False when the memory didn't store it.
    func answerOffer(_ offer: LearningOffer) async -> Bool {
        guard let memory else { return false }
        let seed = "\(offer.id)|\(offer.latest.timeIntervalSince1970)|\(Date().timeIntervalSince1970)"
        let stored = await memory.tap(
            personaKey: persona.key.rawValue, recId: "rec_" + MemoryFiles.sha256(seed).prefix(16),
            activityType: offer.activityType, weekday: offer.weekday, hour: offer.hour,
            reason: offer.kind == .keepEasy ? "too_hard" : "not_today", easy: offer.kind == .keepEasy, off: offer.kind == .leaveOff,
            now: Date(), sending: sendsMemoryEvents
        )
        guard stored else { return false }
        upload(.usual(said: true, about: offer.kind == .keepEasy ? .easy : .off, reason: offer.kind == .keepEasy ? "too_hard" : "not_today",
                      activityType: offer.activityType, weekday: offer.weekday, hour: offer.hour, at: Date(), calendar: calendar))
        mark(offer)
        await refreshLearned()
        return true
    }

    /// "Not now": the card goes, and comes back only after two newer ratings or skips.
    func dismissOffer(_ offer: LearningOffer) {
        mark(offer)
    }

    /// A demo person's new day forgets the marks with everything else they were taught (P3-R6).
    func clearOfferMarks() {
        UserDefaults.standard.removeObject(forKey: offerMarksDefaultsKey)
        offerMarksVersion += 1
    }

    // MARK: Demo

    /// Both offers at once: Jordan rated the last two runs on his long run's weekday
    /// Hard, and skipped the last two strength sessions.
    func showOffersDemo() async {
        resetDemo()
        await refreshLearned()                  // forgets what an earlier rehearsal taught, before this one is set up
        guard let memory, let run = basePlan.last(where: { $0.slot.activityType == "Running" }),
              let strength = basePlan.first(where: { Activity.sameKind($0.slot.activityType, "TraditionalStrengthTraining") })
        else { return }
        for weeks in [2, 1] {
            let back = { (date: Date) in self.calendar.date(byAdding: .day, value: -7 * weeks, to: date) ?? date }
            let id = "demo-hard-\(weeks)"
            logWorkout(Workout(id: id, activityType: run.slot.activityType, start: back(run.slot.start), end: back(run.slot.end),
                               effort: nil, avgHeartRate: nil, source: .demo))
            await rate(id, .hard, source: .today)
            _ = await memory.tap(
                personaKey: persona.key.rawValue, recId: "rec_" + MemoryFiles.sha256("demo-skip|\(UUID().uuidString)").prefix(16),
                activityType: strength.slot.activityType, weekday: Self.memoryWeekday(strength.slot.start, calendar),
                hour: calendar.component(.hour, from: strength.slot.start), reason: "not_today", now: back(strength.slot.start), sending: false
            )
        }
        await refreshLearned()
    }

    // MARK: Parts

    /// Two of the person's own ratings in a row on one weekday's workout of one
    /// activity, both hard (7 or over, D33), within 4 weeks; never Apple's
    /// estimates (P3-R2). Not asked when that workout is already kept easy or left off.
    private func hardTwiceOffers() -> [LearningOffer] {
        let from = now.addingTimeInterval(-Self.offerWindow)
        let rated = workouts.filter { $0.ratedBy == .person && $0.effort != nil && $0.start >= from && $0.start < now }
        return groups(rated.map { ($0.start, $0.activityType, $0.effort ?? 0) }).compactMap { key, rows in
            let lastTwo = rows.suffix(2)
            guard lastTwo.count == 2, lastTwo.allSatisfy({ Intensity.word(for: $0.2) == .hard }),
                  let latest = lastTwo.last
            else { return nil }
            return offer(.keepEasy, key: key, latest: latest.0, earliest: lastTwo.first?.0 ?? latest.0, type: latest.1)
        }
    }

    /// Two skips that stood (D46, D47), for one weekday and activity within 4 weeks.
    private func skippedTwiceOffers() -> [LearningOffer] {
        recentSkips.compactMap { group in
            let times = group.at.sorted().suffix(2)
            guard times.count == 2, let latest = times.last, let earliest = times.first else { return nil }
            return offer(.leaveOff, key: GroupKey(weekday: group.weekday, type: group.activityType), latest: latest,
                         earliest: earliest, type: group.activityType, hour: group.hour)
        }
    }

    private struct GroupKey: Hashable {
        var weekday: Int
        var type: String
    }

    /// Rows by the memory's weekday and activity (both strength types are one), oldest first.
    private func groups(_ rows: [(Date, String, Double)]) -> [(GroupKey, [(Date, String, Double)])] {
        var out: [GroupKey: [(Date, String, Double)]] = [:]
        for row in rows {
            let type = Activity.sameKind(row.1, "TraditionalStrengthTraining") ? "TraditionalStrengthTraining" : row.1
            out[GroupKey(weekday: Self.memoryWeekday(row.0, calendar), type: type), default: []].append(row)
        }
        return out.map { ($0.key, $0.value.sorted { $0.0 < $1.0 }) }
    }

    /// The offer, unless it was answered or put off since both of its rows, its
    /// answer is already in effect, or the plan has no such workout to change.
    private func offer(_ kind: LearningOffer.Kind, key: GroupKey, latest: Date, earliest: Date, type: String,
                       hour: Int? = nil) -> LearningOffer? {
        let offer = LearningOffer(kind: kind, weekday: key.weekday, activityType: type,
                                  hour: hour ?? calendar.component(.hour, from: latest), latest: latest)
        if let mark = offerMarks[offer.id], earliest.timeIntervalSince1970 <= mark { return nil }
        let held = learnedAnswers.contains {
            $0.weekday == key.weekday && Activity.sameKind($0.activityType, type) && ($0.kind == .off || ($0.kind == .easy && kind == .keepEasy))
        }
        let planned = basePlan.contains {
            Self.memoryWeekday($0.slot.start, calendar) == key.weekday && Activity.sameKind($0.slot.activityType, type)
        }
        return held || !planned ? nil : offer
    }

    private var offerMarksDefaultsKey: String { "\(Self.offerMarksKey).\(persona.key.rawValue)" }

    private var offerMarks: [String: Double] {
        _ = offerMarksVersion
        return UserDefaults.standard.dictionary(forKey: offerMarksDefaultsKey) as? [String: Double] ?? [:]
    }

    private func mark(_ offer: LearningOffer) {
        var marks = offerMarks
        marks[offer.id] = offer.latest.timeIntervalSince1970
        UserDefaults.standard.set(marks, forKey: offerMarksDefaultsKey)
        offerMarksVersion += 1
    }
}
