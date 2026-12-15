import Foundation
import os
import SwiftData

/// What becomes of each of Evergreen's own planned workouts (docs/designs/evergreen-outcomes-recording.md):
/// a row per workout, kept from before it starts until its outcome is known, then sent as one
/// `planned` event. Only a real person's week, and only while uploads are allowed.
extension AppModel {
    private static let outcomeLog = Logger(subsystem: "com.evergreentraining.app", category: "outcomes")
    /// How long an outcome can still change: a Watch can sync late, and a rating can come the next day.
    static let outcomeWindow: TimeInterval = 3 * 86_400

    private var plannedRows: [PlannedWorkout] {
        (try? context.fetch(FetchDescriptor<PlannedWorkout>(sortBy: [SortDescriptor(\.end)]))) ?? []
    }

    /// Runs on every tick: writes down the week ahead, so days when nobody opens the app count
    /// too, then sends the outcome of each workout whose time has passed.
    func recordPlannedWorkouts() {
        guard onboarded, persona.key.isReal, mayUpload, !waitsForHealth else { return }
        noteWeekAhead()
        sendOutcomes()
        guard context.hasChanges else { return }
        do {
            try context.save()
        } catch {
            Self.outcomeLog.error("Couldn't save the planned workouts: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// Uploads turned off, or the week started over: nothing waits to be sent.
    func forgetPlannedWorkouts() {
        plannedRows.forEach(context.delete)
    }

    /// Their copy on the server was deleted, so a late change must not send one back.
    func forgetSentOutcomes() {
        plannedRows.filter { $0.sent != nil }.forEach(context.delete)
        try? context.save()
    }

    // MARK: Parts

    /// Each workout that hasn't started gets its row, as the plan stands now. One that has
    /// started keeps it, even when the plan drops it: a day's first open leaves out what began
    /// before it (`planMadeAt`).
    private func noteWeekAhead() {
        let week = plannedRecords().filter { $0.start > now }
        let rows = Dictionary(plannedRows.map { ($0.itemId, $0) }, uniquingKeysWith: { first, _ in first })
        for record in week {
            guard let row = rows[record.itemId] else {
                context.insert(PlannedWorkout(record))
                continue
            }
            if row.record != record { row.record = record }
        }
        let ids = Set(week.map(\.itemId))
        for row in rows.values where !ids.contains(row.itemId) {
            // Gone from the plan before it started, or written by a version this one can't read.
            if row.record.map({ $0.start > now }) ?? true { context.delete(row) }
        }
    }

    /// The plan's own workouts, skipped ones included, with what changed each.
    private func plannedRecords() -> [PlannedRecord] {
        let current = Dictionary((plan + skippedItems).map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        return basePlan.filter { $0.source == .plan }.compactMap { planned in
            guard let item = current[planned.id] else { return nil }
            var record = PlannedRecord(itemId: item.id, activityType: item.slot.activityType, plannedStart: planned.slot.start,
                                       plannedMinutes: planned.slot.minutes, start: item.slot.start, end: item.slot.end,
                                       guess: intensity(for: item)?.word)
            for action in appliedActions where action.planItemId == item.id {
                let by = changedBy(action)
                guard !isUndone(action) else {
                    if by == .learned { record.putBack = true }
                    continue
                }
                switch action.kind {
                case .move, .shrink:
                    if action.after?.start != action.before?.start { record.timeBy = by }
                    if action.after?.minutes != action.before?.minutes { record.lengthBy = by }
                case .ease: record.easeBy = by
                case .skip: record.skipBy = by
                default: break
                }
            }
            return record
        }
    }

    /// Learned changes and the person's own carry their prefix; the rest are the agent's, for a calendar conflict.
    private func changedBy(_ action: AgentAction) -> PlannedRecord.ChangedBy {
        isLearned(action) ? .learned : action.id.hasPrefix("user-") ? .person : .calendar
    }

    private func sendOutcomes() {
        let rows = plannedRows.compactMap { row in row.record.map { (row: row, record: $0) } }
        let counted = StandInAgent.counted(workouts, now: now)
        let others = plan.filter { $0.source != .plan }          // a comeback takes its own workout, as on Today
        for (row, record) in rows {
            let over = record.end.addingTimeInterval(StandInAgent.grace)
            guard over <= now else { continue }
            // Health keeps 60 days here, so an older one can't be told.
            if record.end < now.addingTimeInterval(-Double(HealthReader.workoutDays) * 86_400)
                || (row.sent != nil && record.end < now.addingTimeInterval(-Self.outcomeWindow)) {
                context.delete(row)
                continue
            }
            var did: Workout?
            let outcome: PlannedRecord.Outcome
            if record.skipBy != nil {
                outcome = .skipped
            } else {
                // Only an answer from Health since it ended can tell done from missed.
                guard let readAt = healthReadAt, readAt >= over else { continue }
                let day = rows.map(\.record).filter { $0.skipBy == nil && calendar.isDate($0.start, inSameDayAs: record.start) }
                let items = day.map {
                    PlanItem(id: $0.itemId, slot: Slot(start: $0.start, end: $0.end, activityType: $0.activityType), points: 0, source: .plan)
                }
                did = StandInAgent.finished(items + others, by: counted, calendar: calendar).first { $0.item.id == record.itemId }?.workout
                outcome = did != nil ? .done : health.workouts.isEmpty ? .unknown : .missed
            }
            send(.planned(record, outcome: outcome, did: did, at: Date(), calendar: calendar), for: row)
        }
    }

    /// Queues the outcome when it says something new.
    private func send(_ event: UploadEvent, for row: PlannedWorkout) {
        if var last = row.sent.flatMap({ try? JSONDecoder().decode(UploadEvent.self, from: $0) }) {
            last.at = event.at
            if last == event { return }
        }
        row.sent = try? JSONEncoder().encode(event)
        upload(event)
    }
}
