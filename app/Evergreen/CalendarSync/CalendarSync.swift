import EventKit
import os

/// Keeps the plan on the app's own Evergreen calendar (P0b, task T7):
/// creates the calendar on iCloud, or on the phone without iCloud, and makes
/// its events match the plan from the story day on. It only ever touches
/// events that carry the app's URL key, and never the person's other calendars.
@MainActor
final class CalendarSync {
    static let calendarTitle = "Evergreen"
    /// How far ahead a sync looks. The pinned plan covers the story week.
    private static let window = 21

    private static let log = Logger(subsystem: "com.evergreentraining.app", category: "calendar")

    private var store = EKEventStore()
    /// A store made before access was granted doesn't see any calendars, so
    /// it's replaced the first time a sync runs with access.
    private var storeHasAccess = EKEventStore.authorizationStatus(for: .event) == .fullAccess
    /// Set when the prompt grants access. `authorizationStatus` keeps reporting
    /// "not determined" for the rest of the launch after a grant (seen on the
    /// iOS 27 simulator), so the request's own answer is trusted too. A change
    /// made in Settings restarts the app, so it never needs this.
    private var grantedThisLaunch = false

    /// Called when anything on the phone's calendars changes, such as a meeting
    /// landing on a workout, so the agent can look again.
    var onChange: (@MainActor () -> Void)?

    init() {
        // CalendarSync lives as long as the app, so the observer is never removed.
        NotificationCenter.default.addObserver(forName: .EKEventStoreChanged, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.onChange?() }
        }
    }

    /// Tests set this so they never read the simulator's real calendars, which
    /// depend on whatever access the simulator has granted.
    var accessForTesting: CalendarAccess?

    var access: CalendarAccess {
        if let accessForTesting { return accessForTesting }
        if grantedThisLaunch { return .on }
        return switch EKEventStore.authorizationStatus(for: .event) {
        case .fullAccess: .on
        case .notDetermined: .notAsked
        default: .off
        }
    }

    /// Full access, because slot defense has to read other calendars (eng
    /// review Section 1); write-only access can't see a meeting that lands on a
    /// workout. Returns whether access is on afterwards.
    @discardableResult
    func requestAccess() async -> Bool {
        do {
            grantedThisLaunch = try await EKEventStore().requestFullAccessToEvents()
        } catch {
            Self.log.error("Access request failed: \(error.localizedDescription)")
        }
        Self.log.info("Calendar access request granted: \(self.grantedThisLaunch)")
        return access == .on
    }

    /// Makes the calendar match `entries` from `storyDay` on: creates, moves and
    /// removes the app's events. Earlier days stay as history.
    func sync(_ entries: [CalendarEntry], from storyDay: Date) {
        guard prepareStore() else { return }
        do {
            let calendar = try trackerCalendar()
            let events = appEvents(in: calendar, from: storyDay, days: Self.window)
            let changes = CalendarChanges(
                desired: entries,
                existing: events.indices.map { (id: $0, entry: CalendarEntry(events[$0])) }
            )
            guard !changes.isEmpty else { return }
            for entry in changes.create {
                let event = EKEvent(eventStore: store)
                event.calendar = calendar
                event.apply(entry)
                try store.save(event, span: .thisEvent, commit: false)
            }
            for update in changes.update {
                events[update.event].apply(update.entry)
                try store.save(events[update.event], span: .thisEvent, commit: false)
            }
            for index in changes.delete {
                try store.remove(events[index], span: .thisEvent, commit: false)
            }
            try store.commit()
            Self.log.info("Synced: \(changes.create.count) created, \(changes.update.count) moved, \(changes.delete.count) removed")
        } catch {
            // The plan stays in the app either way; the next sync tries again.
            store.reset()
            Self.log.error("Calendar sync failed: \(error.localizedDescription)")
        }
    }

    /// Reset demo (eng review D13): removes every event the app made in the
    /// month around the story day, and any test meeting, so a rehearsal starts
    /// from a clean calendar.
    func removeAllEvents(around storyDay: Date) {
        guard prepareStore() else { return }
        let start = Calendar.current.date(byAdding: .day, value: -30, to: storyDay) ?? storyDay
        let end = Calendar.current.date(byAdding: .day, value: 60, to: start) ?? start
        let testMeetings = store.events(matching: store.predicateForEvents(withStart: start, end: end, calendars: nil))
            .filter { $0.url?.scheme == Self.testMeetingScheme || $0.url?.scheme == Self.legacyTestMeetingScheme }
        let planEvents = existingTrackerCalendar().map { appEvents(in: $0, from: start, days: 60) } ?? []
        do {
            for event in planEvents + testMeetings {
                try store.remove(event, span: .thisEvent, commit: false)
            }
            try store.commit()
        } catch {
            store.reset()
            Self.log.error("Couldn't clear the calendar: \(error.localizedDescription)")
        }
    }

    // MARK: Slot defense

    /// The person's busy times on their other calendars for the synced window,
    /// for slot defense: timed events not marked free. Only start and end leave
    /// this function; titles stay on the phone.
    func busyTimes(from storyDay: Date, excludingCalendars training: Set<String> = []) -> [Busy] {
        guard prepareStore() else { return [] }
        // A Runna run is never a meeting (plan item 1): training calendars aren't busy time.
        let others = store.calendars(for: .event)
            .filter { $0.title != Self.calendarTitle && !training.contains($0.calendarIdentifier) }
        guard !others.isEmpty else { return [] }
        let end = Calendar.current.date(byAdding: .day, value: Self.window, to: storyDay) ?? storyDay
        return store.events(matching: store.predicateForEvents(withStart: storyDay, end: end, calendars: others))
            .filter { !$0.isAllDay && $0.availability != .free && !CalendarEntry.isAppKey($0.url) }
            .map { Busy(start: $0.startDate, end: $0.endDate) }
            .sorted { $0.start < $1.start }
    }

    // MARK: Training calendars (plan item 1)

    /// Every calendar but Evergreen's own, for the "Which calendars hold your
    /// training?" step. Names like Runna or TrainingPeaks come pre-selected.
    func trainingCalendarOptions() -> [TrainingCalendarOption] {
        guard prepareStore() else { return [] }
        return store.calendars(for: .event)
            .filter { $0.title != Self.calendarTitle }
            .map { TrainingCalendarOption(id: $0.calendarIdentifier, title: $0.title,
                                          source: $0.source?.title ?? "",
                                          suggested: TrainingCalendarOption.looksLikeTraining($0.title)) }
            .sorted { ($0.suggested ? 0 : 1, $0.title) < ($1.suggested ? 0 : 1, $1.title) }
    }

    /// Planned runs on the picked calendars from `start` for `days` days. Events
    /// on other calendars are never read (plan item 1). Read-only: nothing here
    /// changes a training calendar.
    func plannedRuns(on calendarIds: Set<String>, from start: Date, days: Int,
                     calendar: Calendar = .current) -> [PlannedRun] {
        guard !calendarIds.isEmpty, prepareStore() else { return [] }
        let picked = store.calendars(for: .event).filter { calendarIds.contains($0.calendarIdentifier) }
        guard !picked.isEmpty, let end = calendar.date(byAdding: .day, value: days, to: start) else { return [] }
        return store.events(matching: store.predicateForEvents(withStart: start, end: end, calendars: picked))
            .compactMap { event in
                RunParser.parse(title: event.title ?? "", start: event.startDate, end: event.endDate,
                                isAllDay: event.isAllDay, calendarId: event.calendar.calendarIdentifier,
                                calendarTitle: event.calendar.title, calendar: calendar)
            }
            .sorted { $0.start < $1.start }
    }

    static let testMeetingScheme = "evergreen-demo"
    /// The test meeting's scheme before the rename, so Reset demo still clears an old one.
    static let legacyTestMeetingScheme = "trackerplusplus-demo"
    static let testMeetingTitle = "Team sync"

    /// Demo control (demo script step 3): puts a "Team sync" on the person's own
    /// calendar, the way a real meeting would land on a workout. Reset demo
    /// removes it. Returns whether it was saved.
    @discardableResult
    func addTestMeeting(start: Date, end: Date) -> Bool {
        guard prepareStore() else { return false }
        let calendar = [store.defaultCalendarForNewEvents].compactMap(\.self)
            .first { $0.title != Self.calendarTitle && $0.allowsContentModifications }
            ?? store.calendars(for: .event).first { $0.title != Self.calendarTitle && $0.allowsContentModifications }
        guard let calendar else { return false }
        let meeting = EKEvent(eventStore: store)
        meeting.calendar = calendar
        meeting.title = Self.testMeetingTitle
        meeting.startDate = start
        meeting.endDate = end
        meeting.url = URL(string: "\(Self.testMeetingScheme)://test-meeting")
        do {
            try store.save(meeting, span: .thisEvent, commit: true)
            return true
        } catch {
            Self.log.error("Couldn't add the test meeting: \(error.localizedDescription)")
            return false
        }
    }

    static let demoTrainingTitle = "Runna (demo)"

    /// Demo control: a "Runna (demo)" calendar with a week of runs, the way a
    /// training app's subscription looks. Its events carry the demo scheme, so
    /// Reset demo removes them. Returns the calendar's identifier.
    @discardableResult
    func addDemoTrainingWeek(_ runs: [(title: String, start: Date, minutes: Int)]) -> String? {
        guard prepareStore() else { return nil }
        do {
            let calendar: EKCalendar
            if let existing = store.calendars(for: .event).first(where: { $0.title == Self.demoTrainingTitle }) {
                calendar = existing
            } else {
                guard let source = preferredSource() else { return nil }
                calendar = EKCalendar(for: .event, eventStore: store)
                calendar.title = Self.demoTrainingTitle
                calendar.source = source
                calendar.cgColor = CGColor(srgbRed: 0.95, green: 0.45, blue: 0.2, alpha: 1)
                try store.saveCalendar(calendar, commit: true)
            }
            for run in runs {
                let event = EKEvent(eventStore: store)
                event.calendar = calendar
                event.title = run.title
                event.startDate = run.start
                event.endDate = run.start.addingTimeInterval(Double(run.minutes) * 60)
                event.url = URL(string: "\(Self.testMeetingScheme)://training/\(UUID().uuidString)")
                try store.save(event, span: .thisEvent, commit: false)
            }
            try store.commit()
            return calendar.calendarIdentifier
        } catch {
            store.reset()
            Self.log.error("Couldn't add the demo training week: \(error.localizedDescription)")
            return nil
        }
    }

    // MARK: Store and calendar

    private func prepareStore() -> Bool {
        guard access == .on else { return false }
        if !storeHasAccess {
            store = EKEventStore()
            storeHasAccess = true
        }
        return true
    }

    private func existingTrackerCalendar() -> EKCalendar? {
        store.calendars(for: .event).first { $0.title == Self.calendarTitle && $0.allowsContentModifications }
    }

    private func trackerCalendar() throws -> EKCalendar {
        if let calendar = existingTrackerCalendar() { return calendar }
        guard let source = preferredSource() else { throw CalendarSyncError.noSource }
        let calendar = EKCalendar(for: .event, eventStore: store)
        calendar.title = Self.calendarTitle
        calendar.source = source
        // DESIGN.md accent, light mode.
        calendar.cgColor = CGColor(srgbRed: 0x1F / 255, green: 0x6F / 255, blue: 0x5C / 255, alpha: 1)
        try store.saveCalendar(calendar, commit: true)
        Self.log.info("Created the Evergreen calendar on \(source.title)")
        return calendar
    }

    /// iCloud first, so the calendar shows on the person's other devices, then
    /// on the phone itself (outside voice 15).
    private func preferredSource() -> EKSource? {
        store.sources.first { $0.sourceType == .calDAV && $0.title == "iCloud" }
            ?? store.sources.first { $0.sourceType == .local }
            ?? store.defaultCalendarForNewEvents?.source
    }

    private func appEvents(in calendar: EKCalendar, from start: Date, days: Int) -> [EKEvent] {
        let end = Calendar.current.date(byAdding: .day, value: days, to: start) ?? start
        let predicate = store.predicateForEvents(withStart: start, end: end, calendars: [calendar])
        return store.events(matching: predicate).filter { CalendarEntry.isAppKey($0.url) }
    }
}

private extension CalendarEntry {
    /// The entry an existing app event currently matches.
    init(_ event: EKEvent) {
        self.init(
            key: event.url ?? URL(filePath: "/"),
            title: event.title ?? "",
            notes: event.notes ?? "",
            start: event.startDate,
            end: event.endDate,
            location: event.location ?? ""
        )
    }
}

private extension EKEvent {
    func apply(_ entry: CalendarEntry) {
        url = entry.key
        title = entry.title
        notes = entry.notes
        startDate = entry.start
        endDate = entry.end
        location = entry.location.isEmpty ? nil : entry.location
    }
}
