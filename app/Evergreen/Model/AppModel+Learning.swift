import Foundation

/// What Evergreen can ask after the person moves a workout: is the old time
/// usually too early, or too late? Nil for a move to another day or of under
/// 30 minutes, which is never asked about.
struct UsualQuestion: Equatable, Sendable {
    enum Reason: String, Sendable {
        case tooEarly = "too_early"
        case tooLate = "too_late"
    }

    static let minimumMove: TimeInterval = 30 * 60

    var planItemId: String
    var activityType: String
    /// Where the workout was, and where the person moved it.
    var from: Date
    var to: Date

    var reason: Reason { to > from ? .tooEarly : .tooLate }

    init?(item: PlanItem, movedTo start: Date, calendar: Calendar) {
        guard calendar.isDate(start, inSameDayAs: item.slot.start),
              abs(start.timeIntervalSince(item.slot.start)) >= Self.minimumMove
        else { return nil }
        planItemId = item.id
        activityType = item.slot.activityType
        from = item.slot.start
        to = start
    }

    private var weekday: String { from.formatted(.dateTime.weekday(.wide)) }

    /// "Is 7:00 AM usually too early on Wednesdays?"
    var text: String {
        "Is \(from.clock) usually too \(reason == .tooEarly ? "early" : "late") on \(weekday)s?"
    }

    /// What the answer changes, shown once it is stored: the next matching
    /// workout can be a week away, so the sheet says it now.
    var confirmation: String {
        "Got it. From now on, \(weekday) workouts planned around \(from.clock) start at \(to.clock)."
    }
}

/// The learning loop, part 1 (docs/designs/evergreen-learning-loop.md): after
/// moving a workout the person can say it's usual. The memory keeps the time
/// they picked, and a workout planned in that weekday and hour is moved there
/// from then on, as a recorded move they can put back.
extension AppModel {
    static let learnedPrefix = "learned-"

    func isLearned(_ action: AgentAction) -> Bool { action.id.hasPrefix(Self.learnedPrefix) }

    /// The learned move in effect on a workout, when that is what last moved it.
    func learnedMove(for item: PlanItem) -> AgentAction? {
        movedAction(for: item).flatMap { isLearned($0) ? $0 : nil }
    }

    /// "Yes, usually". False when the memory didn't store it.
    func sayUsually(_ question: UsualQuestion) async -> Bool {
        guard let memory else { return false }
        // Each answer is its own: the memory refuses an id it was told to forget, so an id
        // made from the workout alone would fail for good after "Stop moving".
        let seed = "\(question.planItemId)|\(Int(question.to.timeIntervalSince1970))|\(Date().timeIntervalSince1970)"
        let stored = await memory.tap(
            personaKey: persona.key.rawValue, recId: "rec_" + MemoryFiles.sha256(seed).prefix(16),
            activityType: question.activityType, weekday: Self.memoryWeekday(question.from, calendar),
            hour: calendar.component(.hour, from: question.from), reason: question.reason.rawValue,
            picked: Self.clock24(question.to, calendar), now: Date(), sending: sendsMemoryEvents
        )
        if stored { await refreshLearned() }
        return stored
    }

    /// Asks the memory which planned workouts a usual time moves, and brings
    /// the recorded learned moves in line. Runs before the agent's tick, after
    /// an answer and after a forget.
    func refreshLearned() async {
        guard let memory else { return }
        await forgetStaleDemoLearning(memory)
        // A workout the person or the calendar rule moved is left alone.
        let moved = Set(appliedActions.filter { !isUndone($0) && !isLearned($0) && ($0.kind == .move || $0.kind == .shrink) }
            .compactMap(\.planItemId))
        let open = basePlan.filter { $0.source == .plan && $0.slot.start > now && !moved.contains($0.id) }
        let openIds = Set(open.map(\.id))
        let taken = plan.filter { !openIds.contains($0.id) }.map { span($0.slot.start, $0.slot.end) }
        let busy = calendarSync.busyTimes(from: storyDay, excludingCalendars: profile.trainingCalendarIds).map { span($0.start, $0.end) }
        let rows = open.map {
            MemoryEngine.Row(id: $0.id, activityType: $0.slot.activityType, start: stamp($0.slot.start), end: stamp($0.slot.end))
        }
        guard let draft = await memory.draft(personaKey: persona.key.rawValue, plan: rows, busy: busy + taken,
                                             now: stamp(now), timeZone: calendar.timeZone.identifier)
        else { return }
        usualTimes = draft.learned
        let wanted = open.compactMap { item in
            draft.changes.first { $0.id == item.id }.flatMap { learnedAction(for: item, change: $0) }
        }
        if reconcileLearned(wanted, among: open) { save() }
    }

    /// "Put it back": this one workout returns to its planned time. The usual time stays.
    func putBack(_ item: PlanItem) {
        if let action = learnedMove(for: item) { undo(action) }
    }

    /// "Stop moving …": forgets the usual time behind this workout's move.
    /// False when the memory couldn't.
    func stopUsual(behind item: PlanItem) async -> Bool {
        guard let before = learnedMove(for: item)?.before else { return false }
        return await forgetUsual(weekday: Self.memoryWeekday(before.start, calendar),
                                 hour: calendar.component(.hour, from: before.start))
    }

    /// Forget in Your data. False when the memory couldn't.
    func forget(_ usual: MemoryEngine.Usual) async -> Bool {
        await forgetUsual(weekday: usual.weekday, hour: usual.hour)
    }

    /// "Wednesdays: around 8 AM is usually too early. Planned at 9:30 AM." The
    /// memory keeps the hour, not the minute, so the sentence names the hour
    /// and never a time the person didn't say.
    func sentence(for usual: MemoryEngine.Usual) -> String {
        let day = calendar.weekdaySymbols[usual.weekday % 7]
        let parts = usual.picked.split(separator: ":").compactMap { Int($0) }
        let to = parts.count == 2 ? clock(hour: parts[0], minute: parts[1]) : usual.picked
        let word = usual.reason == UsualQuestion.Reason.tooLate.rawValue ? "late" : "early"
        return "\(day)s: around \(hourLabel(usual.hour)) is usually too \(word). Planned at \(to)."
    }

    // MARK: Parts

    private func forgetUsual(weekday: Int, hour: Int) async -> Bool {
        guard let memory, await memory.forgetUsual(personaKey: persona.key.rawValue, weekday: weekday, hour: hour)
        else { return false }
        await refreshLearned()
        return true
    }

    /// When a demo person's run starts over, so does what they were taught:
    /// yesterday's rehearsal must not move today's scripted plan. A real
    /// person's learning is never forgotten here.
    private func forgetStaleDemoLearning(_ memory: MemoryEngine) async {
        guard demoLearningIsStale else { return }
        demoLearningIsStale = false
        guard !persona.key.isReal else { return }
        let person = persona.key.rawValue
        let held = await memory.draft(personaKey: person, plan: [], busy: [], now: stamp(now),
                                      timeZone: calendar.timeZone.identifier)?.learned ?? []
        for usual in held {
            _ = await memory.forgetUsual(personaKey: person, weekday: usual.weekday, hour: usual.hour)
        }
    }

    /// The move the memory asks for, as an action. Its id carries the new
    /// time, so a changed usual time is a new move and an undone one stays undone.
    private func learnedAction(for item: PlanItem, change: MemoryEngine.Change) -> AgentAction? {
        let parse = ISO8601DateFormatter()
        guard let start = parse.date(from: change.start), let end = parse.date(from: change.end) else { return nil }
        let time = Self.clock24(start, calendar).replacingOccurrences(of: ":", with: "")
        let word = start > item.slot.start ? "early" : "late"
        return AgentAction(
            id: "\(Self.learnedPrefix)\(item.id)-\(time)", kind: .move, planItemId: item.id, before: item.slot,
            after: Slot(start: start, end: end, activityType: item.slot.activityType, place: item.slot.place),
            reason: "Moved to \(start.clock): you said \(item.slot.start.clock) is usually too \(word).", createdAt: now
        )
    }

    /// The memory's weekdays start on Monday (1) and end on Sunday (7).
    static func memoryWeekday(_ date: Date, _ calendar: Calendar) -> Int {
        (calendar.component(.weekday, from: date) + 5) % 7 + 1
    }

    /// "08:30", the form the memory keeps a picked time in.
    static func clock24(_ date: Date, _ calendar: Calendar) -> String {
        String(format: "%02d:%02d", calendar.component(.hour, from: date), calendar.component(.minute, from: date))
    }

    private func clock(hour: Int, minute: Int) -> String {
        calendar.date(bySettingHour: hour, minute: minute, second: 0, of: storyDay)?.clock ?? Self.clock24(storyDay, calendar)
    }

    /// "8 AM"; the whole time ("08:00") where the clock has no AM or PM.
    private func hourLabel(_ hour: Int) -> String {
        guard let date = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: storyDay) else {
            return clock(hour: hour, minute: 0)
        }
        let short = date.formatted(.dateTime.hour())
        return short.allSatisfy(\.isNumber) ? date.clock : short
    }

    private func stamp(_ date: Date) -> String { RecommendClient.instant(date, calendar) }

    private func span(_ start: Date, _ end: Date) -> MemoryEngine.Span {
        MemoryEngine.Span(start: stamp(start), end: stamp(end))
    }
}
