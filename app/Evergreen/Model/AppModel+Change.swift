import Foundation
import os

/// The person's own changes from the change sheet (learning loop Part 3): Shorter,
/// Keep it easy and Not today, each recorded like `move(_:to:)` as their action,
/// with Undo on Today's card.
extension AppModel {
    private static let changeLog = Logger(subsystem: "com.evergreentraining.app", category: "memory")
    /// The shortest workout Shorter offers, the same floor the plan uses (P3-C2).
    static let shortestMinutes = HistoryPlan.shortestMinutes

    /// Shorter's two lengths (D42): about three quarters and about half of the planned
    /// length, in 5-minute steps, at least 15 minutes, and only lengths under the planned one.
    static func shorterLengths(for minutes: Int) -> [Int] {
        var lengths: [Int] = []
        for share in [0.75, 0.5] {
            let length = max(shortestMinutes, Int((Double(minutes) * share / 5).rounded()) * 5)
            if length < minutes, !lengths.contains(length) { lengths.append(length) }
        }
        return lengths
    }

    /// "35 min · likely moderate": a Shorter row with the guess at that length (D56);
    /// the length alone when there is no guess.
    func shorterLabel(for item: PlanItem, minutes: Int) -> String {
        let guess = Intensity.guess(workouts: workouts, activityType: item.slot.activityType, minutes: Double(minutes),
                                    now: now, eased: isKeptEasy(item))
        return guess.map { "\(minutes) min · \($0.rowPhrase)" } ?? "\(minutes) min"
    }

    /// "35 min": the same start, the picked length.
    func shorten(_ item: PlanItem, to minutes: Int) {
        let after = Slot(start: item.slot.start, end: item.slot.start.addingTimeInterval(Double(minutes) * 60),
                         activityType: item.slot.activityType, place: item.slot.place)
        record(AgentAction(id: "user-shorten-\(UUID().uuidString)", kind: .shrink, planItemId: item.id,
                           before: item.slot, after: after, reason: "You picked \(minutes) min.", createdAt: now))
        save()
        Task { await tick() }
    }

    /// "Keep it easy": the same slot, kept easy (D44).
    func ease(_ item: PlanItem) {
        guard easeAction(for: item) == nil else { return }
        record(AgentAction(id: "user-ease-\(UUID().uuidString)", kind: .ease, planItemId: item.id,
                           before: item.slot, after: item.slot, reason: "You asked for an easy one.", createdAt: now))
        save()
        Task { await tick() }
    }

    /// "Skip this one", from the sheet, the reminder or the Watch: off the plan, never a
    /// miss or a comeback (D45). The memory stores one "not today" that never becomes a
    /// standing preference (D46). A second skip of a skipped workout does nothing (C3-S4-2).
    @discardableResult
    func skip(_ item: PlanItem) -> Bool {
        guard !skippedItems.contains(where: { $0.id == item.id }), plan.contains(where: { $0.id == item.id }),
              item.canChange, item.slot.start > now
        else { return false }
        let action = AgentAction(id: "user-skip-\(UUID().uuidString)", kind: .skip, planItemId: item.id, before: item.slot,
                                 after: item.slot, reason: "You skipped this one.", createdAt: now)
        record(action)
        save()
        if let memory {
            let person = persona.key.rawValue
            let weekday = Self.memoryWeekday(item.slot.start, calendar)
            let hour = calendar.component(.hour, from: item.slot.start)
            let sending = sendsMemoryEvents
            pendingSkipTaps[action.id] = Task { [weak self] in
                let stored = await memory.tap(personaKey: person, recId: Self.skipRecId(action.id), activityType: item.slot.activityType,
                                              weekday: weekday, hour: hour, reason: "not_today", now: Date(), sending: sending)
                // The skip stands either way; a lost tap only means it won't count toward the two-skip question.
                if !stored { Self.changeLog.error("A skip's not-today answer wasn't stored") }
                self?.pendingSkipTaps[action.id] = nil
            }
        }
        Task { await tick() }
        return true
    }

    /// Demo control: Sam at 11:30 AM, when the reminder for his noon walk arrives, with "Not today" (D53).
    func showReminderDemo() async {
        calendarSync.removeAllEvents(around: storyDay)
        switchPerson(to: .sam, clock: 11 * 60 + 30)
        guard let walk = nextSkippableWorkout else { return }
        await notifier.sendNow(NotificationCopy.reminder(walk), id: "reminder-demo",
                               category: NotificationAction.fixedCategories.first { $0.identifier == NotificationAction.reminderCategory },
                               payload: NotePayload(planItemId: walk.id))
    }

    /// The skip in effect on a workout taken off the plan, for its row's Put it back.
    func skipAction(for item: PlanItem) -> AgentAction? {
        appliedActions.last { $0.planItemId == item.id && $0.kind == .skip && !isUndone($0) }
    }

    /// The person's own reason, or what Evergreen learned, for a shortened or eased
    /// workout: the row says it before the plan's own reason (P3-F7).
    func changeReason(for item: PlanItem) -> String? {
        let learned = learnedActions(for: item).filter { $0.kind != .skip }
        if !learned.isEmpty { return learned.map(\.reason).joined(separator: " ") }
        let mine = appliedActions.filter {
            $0.planItemId == item.id && !isUndone($0) && $0.id.hasPrefix("user-") && ($0.kind == .shrink || $0.kind == .ease)
        }
        return mine.isEmpty ? nil : mine.map(\.reason).joined(separator: " ")
    }

    /// The memory id of a skip's "not today": made from the action, so Undo finds it again.
    static func skipRecId(_ actionId: String) -> String {
        "rec_" + MemoryFiles.sha256("skip|\(actionId)").prefix(16)
    }

    /// Undo of a skip forgets its "not today" (D47) once the tap has landed (C3-S4-1).
    /// A failed forget leaves the Undo standing; it is logged.
    func forgetSkipTap(of action: AgentAction) {
        guard let memory else { return }
        let pending = pendingSkipTaps[action.id]
        let person = persona.key.rawValue
        Task {
            await pending?.value
            if !(await memory.forgetRecommendation(personaKey: person, recId: Self.skipRecId(action.id))) {
                Self.changeLog.error("An undone skip's not-today answer wasn't forgotten")
            }
            await refreshLearned()                           // so the two-skip question stops counting it now
        }
    }
}
