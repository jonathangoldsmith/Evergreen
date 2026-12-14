import Foundation

/// Offline stand-in for the harness's `decide()`, so the agent runs on the
/// phone before the harness is deployed (P0a, eng review D14) and with no network
/// (one candidate answer to the open R2 question).
///
/// It implements the demo's rules: normal and goal with the very-active cap,
/// thin-history defaults (D8), duplicate merging (D9), completions, the push's
/// first-miss comeback (range plan items 10–13, StandInAgent+Comeback.swift),
/// slot defense (StandInAgent+SlotDefense.swift) and purchases
/// (StandInAgent+Purchases.swift). When the two disagree, the harness wins.
struct StandInAgent: Agent {
    var name: String { "Offline stand-in" }
    /// Where live Senso evidence comes from; nil uses the bundled passages.
    var evidence: EvidenceClient? = EvidenceClient.configured()
    /// Who picks Jordan's shoes; nil uses the stand-in's own pick.
    var recommend: RecommendClient? = RecommendClient.configured()

    static let basePoints = 20
    /// A window counts as missed 30 minutes after it ends, and a workout up to 30
    /// minutes late still finishes it.
    static let grace: TimeInterval = 30 * 60

    func tick(_ s: TickSnapshot) async throws -> TickResponse {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: s.timeZone) ?? .current
        cal.firstWeekday = 2 // weeks start on Monday
        let day = cal.startOfDay(for: s.now)

        let counted = Self.counted(s.workouts, now: s.now)
        let history = counted.filter { $0.start < day }

        // Normal and goal: 10% more than the last 4 weeks, rounded up (plan item 1).
        let historyDays = cal.dateComponents([.day], from: s.historyStart, to: day).day ?? 0
        let thin = historyDays < 14
        let windowStart = cal.date(byAdding: .day, value: -28, to: day)!
        let usual = thin ? 8 : history.filter { $0.start >= windowStart }.count
        let perWeek = Double(usual) / 4
        let goal = perWeek >= 6 ? usual : (usual * 11 + 9) / 10
        let normal = Normal(
            perWeek: perWeek,
            usual4Weeks: usual,
            goal4Weeks: goal,
            weeklyTarget: max(1, (goal + 3) / 4),
            gettingToKnowYou: thin
        )
        let weekStart = cal.dateInterval(of: .weekOfYear, for: day)?.start ?? day
        let weekDone = counted.filter { $0.start >= weekStart }.count

        let plan = s.plan.sorted { $0.slot.start < $1.slot.start }
        let completions = Self.finished(plan, by: counted, calendar: cal).map { item, workout in
            Completion(planItemId: item.id, workoutId: workout.id,
                       points: item.points, comeback: item.source == .comeback)
        }
        let done = Set(completions.map(\.planItemId))

        var actions: [AgentAction] = []
        let known = Set(s.actions.map(\.id)).union(s.undoneActionIds)

        if thin, !known.contains("note-getting-to-know-you") {
            actions.append(AgentAction(
                id: "note-getting-to-know-you", kind: .note, title: "Getting to know you",
                reason: "You have less than two weeks of workouts, so I'm starting from 2 a week.",
                createdAt: s.now
            ))
        }

        var booked = plan

        // The push (range plan item 10): newcomers and people at 2 workouts a
        // week or fewer get a comeback after a miss. Regulars on the brake don't.
        if thin || perWeek <= Self.pushPerWeek {
            actions += comebackActions(s, plan: plan, done: done, history: history, known: known,
                                       booked: &booked, cal: cal)
        }

        // Slot defense: an upcoming workout a busy time landed on moves before
        // it can be missed. One action per workout and conflict, so an undone
        // move isn't made again.
        for item in booked.sorted(by: { $0.slot.start < $1.slot.start })
        where !done.contains(item.id) && item.slot.start > s.now {
            guard let conflict = s.busy.first(where: { $0.start < item.slot.end && $0.end > item.slot.start }) else {
                continue
            }
            let id = "defend-\(item.id)-\(Int(conflict.start.timeIntervalSince1970))"
            guard !known.contains(id),
                  let slot = Self.defendedSlot(
                      for: item, conflict: conflict, busy: s.busy,
                      others: booked.filter { $0.id != item.id }, now: s.now, cal: cal
                  ),
                  let index = booked.firstIndex(where: { $0.id == item.id })
            else { continue }
            booked[index].slot = slot
            let shrunk = slot.minutes < item.slot.minutes
            let at = conflict.start.formatted(date: .omitted, time: .shortened)
            actions.append(AgentAction(
                id: id, kind: shrunk ? .shrink : .move, planItemId: item.id,
                before: item.slot, after: slot,
                reason: shrunk
                    ? "Your calendar is busy around \(at), so I made it \(slot.minutes) minutes to fit."
                    : "That's the nearest free time, so it stays close to when you planned it.",
                createdAt: s.now
            ))
        }

        actions += await purchaseActions(s, known: known, done: done, cal: cal)

        return TickResponse(
            actions: actions,
            completions: completions,
            pointsTotal: completions.reduce(0) { $0 + $1.points },
            weekDone: weekDone,
            normal: normal
        )
    }

    /// The workouts that count: 10 minutes or more, already started, each once, oldest first.
    static func counted(_ workouts: [Workout], now: Date) -> [Workout] {
        mergeDuplicates(workouts).filter { $0.minutes >= 10 && $0.start <= now }.sorted { $0.start < $1.start }
    }

    /// What finished what: each workout finishes the first open item that day whose window
    /// hadn't already passed when the workout started. Today's done marks and the recorded
    /// outcomes (`AppModel+Outcomes`) both use it. `workouts` are `counted`.
    static func finished(_ plan: [PlanItem], by workouts: [Workout], calendar: Calendar) -> [(item: PlanItem, workout: Workout)] {
        let plan = plan.sorted { $0.slot.start < $1.slot.start }
        var pairs: [(item: PlanItem, workout: Workout)] = []
        for workout in workouts {
            guard let item = plan.first(where: { item in
                !pairs.contains { $0.item.id == item.id }
                    && calendar.isDate(item.slot.start, inSameDayAs: workout.start)
                    && item.slot.end.addingTimeInterval(grace) >= workout.start
            }) else { continue }
            pairs.append((item, workout))
        }
        return pairs
    }

    /// Same-type workouts overlapping by more than half of the shorter one count
    /// once, keeping the longer (eng review D9).
    static func mergeDuplicates(_ workouts: [Workout]) -> [Workout] {
        var kept: [Workout] = []
        for workout in workouts.sorted(by: { $0.minutes > $1.minutes }) {
            let duplicate = kept.contains { other in
                guard other.activityType == workout.activityType else { return false }
                let overlap = min(other.end, workout.end).timeIntervalSince(max(other.start, workout.start))
                return overlap > min(other.minutes, workout.minutes) * 60 / 2
            }
            if !duplicate { kept.append(workout) }
        }
        return kept
    }
}
