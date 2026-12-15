import Foundation
import os

/// Guardrail notifications (plan items 7 and 17): what to schedule, and what
/// each Lock Screen button does.
extension AppModel {
    static let notesLog = Logger(subsystem: "com.evergreentraining.app", category: "notifications")

    /// The notes for the training runs ahead and this Sunday's pain question,
    /// within the 2-a-day budget (design decision 10, R9).
    var guardrailNotes: [GuardrailNote] {
        let states = trainingRuns.filter { !isPausedForReturn($0) }.map { run in
            GuardrailSchedule.RunState(
                run: run,
                // From history alone: the morning answer comes later.
                flag: GuardrailRule.flag(for: run, .init(history: workouts, injuryMonth: profile.injuryMonth, check: nil,
                                                         upcoming: trainingRuns, calendar: calendar)),
                decided: latestDecision(for: run) != nil,
                checkedIn: checkIn(for: run) != nil
            )
        }
        let thisWeek = PainWeek.monday(of: Date(), calendar: calendar)
        let painWeeks = onboarded && painRecord(for: thisWeek) == nil ? [thisWeek] : []
        return GuardrailSchedule.notes(runs: states, painWeeks: painWeeks, bedtimes: bedtimes(before: Date()), now: Date(),
                                      calendar: calendar)
    }

    /// A Lock Screen button. The first answer wins: a swap already decided in
    /// the app (or on the watch) isn't decided again.
    func handleNotificationAction(_ action: NotificationAction, _ payload: NotePayload?) async {
        switch action {
        case .swapAccept, .swapKeep:
            guard let run = payload?.run, let flag = payload?.flag, latestDecision(for: run) == nil else { return }
            if action == .swapAccept {
                acceptSwap(run, flag: flag)
                let copy = (title: flag.keepEasy ? "Running it easy" : "Changed to \(flag.suggested.label)",
                            body: GuardrailCopy.sourceNote(run, flag.planned))
                let undo = NotificationAction.fixedCategories.first { $0.identifier == NotificationAction.swapDoneCategory }
                await notifier.sendNow(copy, id: "swap-done-\(run.swapItemId)", category: undo,
                                       payload: NotePayload(run: run, flag: flag))
            } else {
                keepPlan(run, flag: flag)
            }
        case .swapUndo:
            guard let run = payload?.run, let decision = decision(for: run) else { return }
            undoDecision(decision)
        case .effortEasy, .effortModerate, .effortHard:
            // A failure is logged in `rate`; the workout stays unrated, so the Today card asks later (D31).
            guard let workoutId = payload?.workoutId, let word = action.effortWord else { return }
            await rate(workoutId, word, source: .lockScreen)
        case .checkFresh, .checkTired, .checkSore:
            guard let run = payload?.run, let answer = action.morningCheck else { return }
            if checkIn(for: run) == nil { answerMorningCheck(run, answer) }
            // "Sore" on a long run: ask about the swap right there.
            if latestDecision(for: run) == nil, let flag = flag(for: run) {
                let copy = (title: GuardrailCopy.question(run, flag, now: now), body: GuardrailCopy.reason(flag))
                let id = "swap-\(StableHash.hex(run.key, length: 12))"
                await notifier.sendNow(copy, id: id, category: NotificationAction.swapCategory(id: id, flag: flag),
                                       payload: NotePayload(run: run, flag: flag))
            }
        case .skipWorkout:
            // Only a workout still ahead today: a reminder left on screen for one moved since
            // is matched by its id, and an old one does nothing (learning loop D53).
            if waitsForHealth, let id = payload?.planItemId { return rememberSkip(id) }
            guard let id = payload?.planItemId,
                  let item = plan.first(where: { $0.id == id && calendar.isDate($0.slot.start, inSameDayAs: now) })
            else {
                Self.notesLog.info("A reminder's Not today found no workout still ahead today")
                return
            }
            guard skip(item) else {
                Self.notesLog.info("A reminder's Not today couldn't skip the workout")
                return
            }
            // The app may be in the background: its answer lands before iOS can suspend it.
            if let action = skipAction(for: item) { await pendingSkipTaps[action.id]?.value }
        case .painNo, .painALittle, .painYes:
            guard let answer = action.painAnswer,
                  let week = payload?.weekStart ?? PainWeek.openWeek(at: now, calendar: calendar) else { return }
            answerPain(answer, week: week)
        }
    }
}
