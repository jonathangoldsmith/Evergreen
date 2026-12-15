import Foundation

/// The intensity guess on the phone (learning loop Part 2): one guess per planned
/// workout, from the person's workouts before now, read by the plan row, the
/// change sheet, the Watch line and the Done sheet.
extension AppModel {
    /// The plan's own focus for a workout: the real person's week or the demo's pinned plan.
    func focus(for item: PlanItem) -> PinnedPlan.Focus? {
        if persona.key.isReal {
            guard let entry = HistoryPlan.entry(for: item, workouts: health.workouts, storyDay: storyDay, calendar: .current,
                                                starterFrom: starterFrom),
                  entry.usual
            else { return nil }
            return entry.focus
        }
        return PinnedPlan.focus(for: item.id, key: persona.key)
    }

    /// The plan eases this workout: its reason says "kept easy" or "Easy pace: your
    /// load is up" (P2-A1). One test for the reason and the guess.
    func isKeptEasy(_ item: PlanItem) -> Bool {
        (focus(for: item) == .easy && insights.keepsEasy) || easeAction(for: item) != nil
    }

    /// The person's "Keep it easy", or what they taught with it, in effect on this
    /// workout (learning loop D44): the guess then reads "usually hard, kept easy".
    func easeAction(for item: PlanItem) -> AgentAction? {
        appliedActions.last { $0.planItemId == item.id && $0.kind == .ease && !isUndone($0) }
    }

    func intensity(for item: PlanItem) -> Intensity? {
        Intensity.guess(workouts: workouts, activityType: item.slot.activityType, minutes: Double(item.slot.minutes),
                        now: now, eased: isKeptEasy(item))
    }
}
