import Foundation

/// What Evergreen can ask after the person changes a workout: is the old time
/// usually too early or too late (Part 1), the length usually too long, or the
/// workout usually too hard (Part 3)? A time question is nil for a move to
/// another day or of under 30 minutes, which is never asked about.
struct UsualQuestion: Equatable, Sendable {
    enum Reason: String, Sendable {
        case tooEarly = "too_early"
        case tooLate = "too_late"
        case tooLong = "too_long"
        case tooHard = "too_hard"
    }

    static let minimumMove: TimeInterval = 30 * 60

    var planItemId: String
    var activityType: String
    /// Where the workout was, and where the person moved it (the same for a length or effort question).
    var from: Date
    var to: Date
    var reason: Reason
    /// A length question: the planned minutes, and the length the person picked.
    var planned = 0
    var cut: Int?

    init?(item: PlanItem, movedTo start: Date, calendar: Calendar) {
        guard calendar.isDate(start, inSameDayAs: item.slot.start),
              abs(start.timeIntervalSince(item.slot.start)) >= Self.minimumMove
        else { return nil }
        planItemId = item.id
        activityType = item.slot.activityType
        from = item.slot.start
        to = start
        reason = start > item.slot.start ? .tooEarly : .tooLate
    }

    /// After Shorter (D42): "Is 45 min usually too long for your Wednesday run?"
    init(item: PlanItem, shortenedTo minutes: Int) {
        planItemId = item.id
        activityType = item.slot.activityType
        from = item.slot.start
        to = item.slot.start
        reason = .tooLong
        planned = item.slot.minutes
        cut = minutes
    }

    /// After Keep it easy (D44): "Is your Wednesday run usually too hard?"
    init(easing item: PlanItem) {
        planItemId = item.id
        activityType = item.slot.activityType
        from = item.slot.start
        to = item.slot.start
        reason = .tooHard
    }

    private var weekday: String { from.formatted(.dateTime.weekday(.wide)) }
    private var noun: String { Activity.noun(activityType) }

    /// "Is 7:00 AM usually too early on Wednesdays?"
    var text: String {
        switch reason {
        case .tooEarly, .tooLate: "Is \(from.clock) usually too \(reason == .tooEarly ? "early" : "late") on \(weekday)s?"
        case .tooLong: "Is \(planned) min usually too long for your \(weekday) \(noun)?"
        case .tooHard: "Is your \(weekday) \(noun) usually too hard?"
        }
    }

    /// What the answer changes, shown once it is stored: the next matching
    /// workout can be a week away, so the sheet says it now.
    var confirmation: String {
        switch reason {
        case .tooEarly, .tooLate: "Got it. From now on, \(weekday) workouts planned around \(from.clock) start at \(to.clock)."
        case .tooLong: "Got it. From now on, \(weekday) \(noun)s are at most \(cut ?? planned) min."
        case .tooHard: "Got it. From now on, \(weekday) \(noun)s are kept easy."
        }
    }
}

/// The learning loop (docs/designs/evergreen-learning-loop.md): after changing
/// a workout the person can say it's usual. The memory keeps what they picked,
/// and a matching workout is changed from then on, as recorded actions they can
/// put back: a usual time moves it (Part 1); a length cuts it, kept easy eases
/// it, and left off skips it (Part 3).
extension AppModel {
    static let learnedPrefix = "learned-"

    func isLearned(_ action: AgentAction) -> Bool { action.id.hasPrefix(Self.learnedPrefix) }

    /// The learned move or cut in effect on a workout, when that is what last changed its slot.
    func learnedMove(for item: PlanItem) -> AgentAction? {
        movedAction(for: item).flatMap { isLearned($0) ? $0 : nil }
    }

    /// Every learned change in effect on a workout: its slot, its ease, its skip (at most one of each).
    func learnedActions(for item: PlanItem) -> [AgentAction] {
        appliedActions.filter { $0.planItemId == item.id && isLearned($0) && !isUndone($0) }
    }

    /// "Yes, usually". False when the memory didn't store it.
    func sayUsually(_ question: UsualQuestion) async -> Bool {
        guard let memory else { return false }
        // Each answer is its own: the memory refuses an id it was told to forget, so an id
        // made from the workout alone would fail for good after "Stop moving".
        let seed = "\(question.planItemId)|\(question.reason.rawValue)|\(Int(question.to.timeIntervalSince1970))|\(question.cut ?? 0)|\(Date().timeIntervalSince1970)"
        let stored = await memory.tap(
            personaKey: persona.key.rawValue, recId: "rec_" + MemoryFiles.sha256(seed).prefix(16),
            activityType: question.activityType, weekday: Self.memoryWeekday(question.from, calendar),
            hour: calendar.component(.hour, from: question.from), reason: question.reason.rawValue,
            picked: question.reason == .tooEarly || question.reason == .tooLate ? Self.clock24(question.to, calendar) : nil,
            cut: question.reason == .tooLong ? question.cut : nil, easy: question.reason == .tooHard,
            now: Date(), sending: sendsMemoryEvents
        )
        guard stored else { return false }
        let about: UploadEvent.UsualAnswer = switch question.reason {
        case .tooEarly, .tooLate: .time
        case .tooLong: .length
        case .tooHard: .easy
        }
        upload(.usual(said: true, about: about, reason: question.reason.rawValue, activityType: about == .time ? nil : question.activityType,
                      weekday: Self.memoryWeekday(question.from, calendar), hour: calendar.component(.hour, from: question.from),
                      at: Date(), calendar: calendar))
        await refreshLearned()
        return true
    }

    /// Asks the memory which planned workouts its answers change, and brings
    /// the recorded learned changes in line. Runs before the agent's tick, after
    /// an answer and after a forget.
    func refreshLearned() async {
        guard let memory else { return }
        await forgetStaleDemoLearning(memory)
        // A workout the person or the calendar rule changed is left alone.
        let changed: Set<AgentAction.Kind> = [.move, .shrink, .ease, .skip]
        let mine = Set(appliedActions.filter { !isUndone($0) && !isLearned($0) && changed.contains($0.kind) }.compactMap(\.planItemId))
        let open = basePlan.filter { $0.source == .plan && $0.slot.start > now && !mine.contains($0.id) }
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
        learnedAnswers = draft.answers
        recentSkips = draft.skips
        let wanted = open.flatMap { item in
            draft.changes.first { $0.id == item.id }.map { learnedActions(for: item, change: $0) } ?? []
        }
        if reconcileLearned(wanted, among: open) { save() }
    }

    /// "Put it back": this one workout returns to its plan, as it was. What was learned stays.
    func putBack(_ item: PlanItem) {
        for action in learnedActions(for: item) { undo(action) }
    }

    /// "Stop moving …": forgets the usual time behind this workout's move.
    /// False when the memory couldn't.
    func stopUsual(behind item: PlanItem) async -> Bool {
        guard let before = learnedMove(for: item)?.before else { return false }
        return await forgetUsual(weekday: Self.memoryWeekday(before.start, calendar),
                                 hour: calendar.component(.hour, from: before.start))
    }

    /// "Stop cutting …", "Stop keeping … easy", "Bring back …": forgets that answer
    /// for this workout's weekday and activity. False when the memory couldn't.
    func stopAnswer(_ kind: MemoryEngine.Answer.Kind, behind item: PlanItem) async -> Bool {
        await forgetAnswer(kind, weekday: Self.memoryWeekday(item.slot.start, calendar), activityType: item.slot.activityType)
    }

    /// The answer of one kind in effect for this workout's weekday and activity.
    func answer(_ kind: MemoryEngine.Answer.Kind, for item: PlanItem) -> MemoryEngine.Answer? {
        let weekday = Self.memoryWeekday(item.slot.start, calendar)
        return learnedAnswers.first {
            $0.kind == kind && $0.weekday == weekday && Activity.sameKind($0.activityType, item.slot.activityType)
        }
    }

    /// Forget in Your data. False when the memory couldn't.
    func forget(_ usual: MemoryEngine.Usual) async -> Bool {
        await forgetUsual(weekday: usual.weekday, hour: usual.hour)
    }

    /// Forget a length, kept-easy or left-off answer in Your data. False when the memory couldn't.
    func forget(_ answer: MemoryEngine.Answer) async -> Bool {
        await forgetAnswer(answer.kind, weekday: answer.weekday, activityType: answer.activityType)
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

    /// "Wednesday runs: usually too long. At most 25 min.", "… usually too hard.
    /// Kept easy.", "Thursday runs: left off."
    func sentence(for answer: MemoryEngine.Answer) -> String {
        let runs = "\(calendar.weekdaySymbols[answer.weekday % 7]) \(Activity.noun(answer.activityType))s"
        switch answer.kind {
        case .length: return "\(runs): usually too long. At most \(answer.minutes ?? 0) min."
        case .easy: return "\(runs): usually too hard. Kept easy."
        case .off: return "\(runs): left off."
        }
    }

    // MARK: Parts

    private func forgetUsual(weekday: Int, hour: Int) async -> Bool {
        let usual = usualTimes.first { $0.weekday == weekday && $0.hour == hour }
        guard let memory, await memory.forgetUsual(personaKey: persona.key.rawValue, weekday: weekday, hour: hour)
        else { return false }
        if let usual {
            upload(.usual(said: false, about: .time, reason: usual.reason, activityType: nil, weekday: weekday, hour: hour,
                          at: Date(), calendar: calendar))
        }
        await refreshLearned()
        return true
    }

    private func forgetAnswer(_ kind: MemoryEngine.Answer.Kind, weekday: Int, activityType: String) async -> Bool {
        let held = learnedAnswers.first { $0.kind == kind && $0.weekday == weekday && Activity.sameKind($0.activityType, activityType) }
        guard let memory, await memory.forgetAnswer(personaKey: persona.key.rawValue, kind: kind, weekday: weekday,
                                                    activityType: activityType)
        else { return false }
        if let held {
            let (about, reason): (UploadEvent.UsualAnswer, String) = switch kind {
            case .length: (.length, "too_long")
            case .easy: (.easy, "too_hard")
            case .off: (.off, "not_today")
            }
            upload(.usual(said: false, about: about, reason: reason, activityType: held.activityType, weekday: weekday, hour: held.hour,
                          at: Date(), calendar: calendar))
        }
        await refreshLearned()
        return true
    }

    /// When a demo person's run starts over, so does what they were taught:
    /// yesterday's rehearsal must not change today's scripted plan. Every kind
    /// of answer goes, with the stored skips and the offers' Not now (C3-S1-1,
    /// P3-R6). A real person's learning is never forgotten here.
    private func forgetStaleDemoLearning(_ memory: MemoryEngine) async {
        guard demoLearningIsStale else { return }
        demoLearningIsStale = false
        guard !persona.key.isReal else { return }
        let person = persona.key.rawValue
        let held = await memory.draft(personaKey: person, plan: [], busy: [], now: stamp(now),
                                      timeZone: calendar.timeZone.identifier)
        for usual in held?.learned ?? [] {
            _ = await memory.forgetUsual(personaKey: person, weekday: usual.weekday, hour: usual.hour)
        }
        for answer in held?.answers ?? [] {
            _ = await memory.forgetAnswer(personaKey: person, kind: answer.kind, weekday: answer.weekday, activityType: answer.activityType)
        }
        for recId in (held?.skips ?? []).flatMap(\.recIds) {
            _ = await memory.forgetRecommendation(personaKey: person, recId: recId)
        }
        clearOfferMarks()
    }

    /// What the memory asks for on one workout, as actions: its slot (a move, or a
    /// cut), its ease, or its skip. Each id carries what changed, so a changed answer
    /// is a new action and one the person put back stays put back.
    private func learnedActions(for item: PlanItem, change: MemoryEngine.Change) -> [AgentAction] {
        let parse = ISO8601DateFormatter()
        guard let start = parse.date(from: change.start), let end = parse.date(from: change.end) else { return [] }
        let base = "\(Self.learnedPrefix)\(item.id)"
        let runs = "\(item.slot.start.formatted(.dateTime.weekday(.wide))) \(Activity.noun(item.slot.activityType))"
        if change.skip {
            return [AgentAction(id: "\(base)-skip", kind: .skip, planItemId: item.id, before: item.slot, after: item.slot,
                                reason: "Left off: you said to leave your \(runs)s off.", createdAt: now)]
        }
        var actions: [AgentAction] = []
        let moved = start != item.slot.start
        let minutes = Int((end.timeIntervalSince(start) / 60).rounded())
        let cut = minutes < item.slot.minutes
        if moved || cut {
            // A time-only move keeps Part 1's id, so a move someone put back before Part 3 stays put back.
            let time = Self.clock24(start, calendar).replacingOccurrences(of: ":", with: "")
            var reasons: [String] = []
            if moved {
                let word = start > item.slot.start ? "early" : "late"
                reasons.append("Moved to \(start.clock): you said \(item.slot.start.clock) is usually too \(word).")
            }
            if cut { reasons.append("Cut to \(minutes) min: you said \(item.slot.minutes) min is usually too long.") }
            actions.append(AgentAction(
                id: "\(base)-\(time)" + (cut ? "-\(minutes)" : ""), kind: moved ? .move : .shrink, planItemId: item.id,
                before: item.slot, after: Slot(start: start, end: end, activityType: item.slot.activityType, place: item.slot.place),
                reason: reasons.joined(separator: " "), createdAt: now
            ))
        }
        if change.easy {
            actions.append(AgentAction(id: "\(base)-easy", kind: .ease, planItemId: item.id, before: item.slot, after: item.slot,
                                       reason: "Kept easy: you said your \(runs) is usually too hard.", createdAt: now))
        }
        return actions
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

    func stamp(_ date: Date) -> String { RecommendClient.instant(date, calendar) }

    private func span(_ start: Date, _ end: Date) -> MemoryEngine.Span {
        MemoryEngine.Span(start: stamp(start), end: stamp(end))
    }
}
