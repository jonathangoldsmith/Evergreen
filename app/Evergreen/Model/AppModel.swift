import AmplitudeSwift
import Foundation
import Observation
import SwiftData

@Observable
@MainActor
final class AppModel {
    let context: ModelContext
    /// The saved run (see Storage.swift). SwiftData models are observable, so
    /// views that read through this class update when the run changes.
    private let run: Run
    private(set) var persona: Persona
    /// What Evergreen last read from Apple Health, for the person's own week (`.me`).
    /// Apple Health as last read; `health` is this with the person's ratings on top.
    private var healthRead = HealthHistory()
    /// The person's history can't be opened yet: iOS started the app while the phone was locked,
    /// or onboarding just ended and Health hasn't answered. A week built now would be a
    /// stranger's, so a real person's plan waits (`waitsForHealth`).
    var healthIsLocked = false
    /// The day someone with no routine yet started on the starter walks (`HistoryPlan.starterWalks`);
    /// nil for a person who arrived with one.
    var starterFrom = UserDefaults.standard.object(forKey: AppModel.starterFromKey) as? Date {
        didSet { UserDefaults.standard.set(starterFrom, forKey: Self.starterFromKey) }
    }
    static let starterFromKey = "starterWeekFrom"
    /// Demo people are only for demos: with the demo controls off, the week is the person's own.
    /// Tests pass their own.
    @ObservationIgnored var demoControlsOn: () -> Bool = { UserDefaults.standard.bool(forKey: "demo_controls") }
    /// When Apple Health last answered; nil before the first read.
    var healthReadAt: Date? { healthRead.readAt }
    /// The person's Health history, each workout carrying the rating they gave in Evergreen (D16).
    var health: HealthHistory {
        var history = healthRead
        history.workouts = history.workouts.map(rated)
        return history
    }
    /// A demo person's sleep, resting heart rate and HRV, set by the rough-night
    /// beat; demo personas carry workouts only. Not saved: a relaunch clears it.
    var demoHealthDays: [HealthHistory.Day] = []
    /// The Trends sheet is open (TODOS item 5). The demo beat opens it too.
    var showsTrends = false
    @ObservationIgnored let healthReader = HealthReader()
    /// Reads Apple Health and keeps a copy for the next launch; nil when it couldn't be read.
    /// Tests pass their own.
    @ObservationIgnored var readHealth: (Calendar) async -> HealthHistory? = { calendar in
        let read = await HealthReader().read(now: Date(), calendar: calendar)
        read?.saveToCache()
        return read
    }
    /// The copy `readHealth` kept; nil while the phone is locked. Tests pass their own.
    @ObservationIgnored var savedHistory: () -> HealthHistory? = { HealthHistory.cached() }
    /// The last good answer, decoded once from `run.lastResponse`.
    private(set) var response: TickResponse?
    private(set) var offline = false
    private(set) var agentName = ""
    /// Whether the plan is also on the Evergreen calendar.
    private(set) var calendarAccess: CalendarAccess

    let calendar = Calendar.current
    @ObservationIgnored let calendarSync = CalendarSync()
    /// On the phone's real notification center in the app; tests pass one on a fake center.
    @ObservationIgnored let notifier: Notifier
    /// Tony's memory bundle in JavaScriptCore; nil if it doesn't load.
    @ObservationIgnored let memory: MemoryEngine?
    /// The usual times the memory holds, for Your data and the change sheet (learning loop).
    var usualTimes: [MemoryEngine.Usual] = []
    /// The length, kept-easy and left-off answers the memory holds (learning loop Part 3).
    var learnedAnswers: [MemoryEngine.Answer] = []
    /// The skips that stood in the last 4 weeks, for the two-skip question (D54).
    var recentSkips: [MemoryEngine.SkipGroup] = []
    /// Each skip's "not today" tap while it is being stored, so an Undo waits for it (C3-S4-1).
    @ObservationIgnored var pendingSkipTaps: [String: Task<Void, Never>] = [:]
    /// Bumped when the offers' Not now marks change, so Today redraws (they live in UserDefaults).
    var offerMarksVersion = 0
    /// Where ratings go in Apple Health; tests pass a fake (learning loop D16, D38).
    @ObservationIgnored let effortStore: EffortHealthStore
    /// Each rated workout's effort, copied out of SwiftData like the records below.
    private(set) var ratingEfforts: [String: Double] = [:]
    /// Workouts whose Today effort card was closed (D27).
    var dismissedEffortCards = Set(UserDefaults.standard.stringArray(forKey: AppModel.dismissedEffortCardsKey) ?? [])
    /// Saves a rating. Tests replace it to make the save fail (D31).
    @ObservationIgnored var saveRatings: (ModelContext) throws -> Void = { try $0.save() }
    /// Set when a demo person's run starts over (a new day, a switch, a reset): the
    /// next refresh forgets what they were taught, so a rehearsal can't move a scripted plan.
    @ObservationIgnored var demoLearningIsStale = false
    /// The app's Amplitude client, made once in the app entry; nil without a key.
    @ObservationIgnored private var amplitude: Amplitude?
    @ObservationIgnored private let amplitudeKey: String?
    /// The last memory sync, for the demo controls.
    private(set) var memoryReport: MemoryEngine.Report?
    /// Events Amplitude accepted since launch.
    private(set) var amplitudeSent = 0
    /// Whether this phone's owner has passed the Persona identity check. Kept
    /// per install, so it survives switching demo people; until it's true the
    /// agent buys nothing on its own and Order it asks for the check first.
    private(set) var identityVerified = UserDefaults.standard.bool(forKey: "identity_verified")
    /// Whether an Amplitude key was built in (app/Secrets.xcconfig).
    var amplitudeOn: Bool { amplitudeKey != nil }
    /// Whether notifications are allowed, for onboarding, Today's notice and the demo controls.
    private(set) var notificationAccess: NotificationAccess = .notAsked
    /// Set once the system has said what access the app has, so Today's
    /// notice doesn't flash before the first answer.
    private(set) var notificationAccessChecked = false

    // Copied out of SwiftData on every save, so views depend on this class
    // rather than on individual records. Without the copy, undoing a move
    // changed the stored record but Today didn't redraw until the next reply
    // from the agent differed from the last one.

    /// Every applied action, oldest first, undone ones included.
    private(set) var appliedActions: [AgentAction] = []
    private(set) var undoneIds: Set<String> = []
    private(set) var loggedWorkouts: [Workout] = []
    /// Counts ticks so only the newest one's answer is applied. Ticks overlap
    /// (a clock change right after a logged workout), and a slow harness reply
    /// to an older snapshot must not replace a newer one.
    @ObservationIgnored private var latestTick = 0
    /// Waits for a burst of calendar changes to settle before ticking.
    @ObservationIgnored private var calendarChangeTask: Task<Void, Never>?

    // The brake (plan items 1–8). Not part of the story day's run, so none of
    // it is cleared at midnight or by switching demo people (eng review D4).

    /// The person's own settings: injury month, training calendars, consent.
    let profile: Profile
    /// Runs on the picked training calendars, from the start of today for 8 days.
    /// Only the calendar read sets it; tests set it directly, with no EventKit.
    var trainingRuns: [PlannedRun] = []
    /// Every swap taken or plan kept, oldest first.
    private(set) var decisions: [GuardrailDecision] = []
    private(set) var checkIns: [CheckInRecord] = []
    private(set) var painRecords: [PainRecord] = []
    private(set) var returnPlans: [ReturnPlanState] = []
    /// "Not now" on the catch-up setup hides it until the next launch.
    var rangeSetupDeferredThisLaunch = false
    /// The week whose OSTRC questions are waiting, after "A little" or "Yes" (BN1).
    var ostrcWeek: Date?
    /// The watch's WatchConnectivity link (range plan item 19).
    @ObservationIgnored let watchLink = PhoneWatchLink()
    /// Guardrail events waiting for the harness (eng review D1).
    @ObservationIgnored let outbox: EventOutbox
    /// Flags already counted as shown this launch, for Amplitude.
    @ObservationIgnored var flagsShown: Set<String> = []
    /// The last week counts queued, so a tick only uploads a change.
    @ObservationIgnored var lastRangeUpload: UploadEvent?
    /// Set when a workout finishes a plan item; shows the Done sheet (range plan item 14).
    var celebration: Completion?
    /// False from when the app opens until its first plan is in. Today's cards
    /// land still until then, and move only when something changes after.
    var todayIsLoaded = false
    /// The accountability buddy as the harness last said (range plan item 22).
    var buddyStatus: BuddyClient.Status?

    init(context: ModelContext, amplitudeKey: String? = nil, memory: MemoryEngine? = MemoryEngine.standard(),
         notifier: Notifier = Notifier(), effortStore: EffortHealthStore = HealthEffortWriter()) {
        self.context = context
        self.amplitudeKey = amplitudeKey
        self.memory = memory
        self.effortStore = effortStore
        self.notifier = notifier
        let today = Calendar.current.startOfDay(for: Date())
        let saved = (try? context.fetch(FetchDescriptor<Run>()))?.first
        let run = saved ?? Run(persona: .jordan, storyDay: today)
        if saved == nil { context.insert(run) }
        self.run = run
        let savedProfile = (try? context.fetch(FetchDescriptor<Profile>()))?.first
        let profile = savedProfile ?? Profile()
        if savedProfile == nil { context.insert(profile) }
        self.profile = profile
        outbox = EventOutbox(context: context, sender: EventsClient.currentSender)
        outbox.isAllowed = { [unowned profile] in profile.uploadsAllowed == true }
        calendarAccess = calendarSync.access
        persona = Persona.load(run.personaKey, storyDay: today)
        response = nil
        let history = HealthHistory.cached()
        healthRead = history ?? HealthHistory()
        healthIsLocked = history == nil
        if run.storyDay != today {
            beginDay(today)
        } else {
            response = run.lastResponse.flatMap { try? JSONDecoder.contract.decode(TickResponse.self, from: $0) }
        }
        save()
        // Amplitude only after a recorded "yes" (BN2).
        applyUploadConsent()
        calendarSync.onChange = { [weak self] in self?.calendarChanged() }
        notifier.onOpen = { [weak self] in Task { await self?.tick() } }
        notifier.onAction = { [weak self] action, payload in await self?.handleNotificationAction(action, payload) }
        watchLink.onAnswer = { [weak self] answer in self?.handleWatchAnswer(answer) }
        watchLink.start()
        Task { await refreshNotifications() }
        if persona.key.isReal { Task { await refreshHealth() } }
    }

    // MARK: Derived

    var onboarded: Bool { run.onboarded }

    var clockMinutes: Int? { run.clockMinutes }
    var storyDay: Date { run.storyDay }

    var now: Date {
        guard let minutes = run.clockMinutes else { return Date() }
        return calendar.date(byAdding: .minute, value: minutes, to: storyDay) ?? Date()
    }

    var normal: Normal? { response?.normal }

    /// Jordan's pinned demo week, or a real person's week from their own history.
    var basePlan: [PlanItem] {
        let items = persona.key.isReal
            ? HistoryPlan.items(health.workouts, storyDay: storyDay, calendar: calendar, madeAt: run.planMadeAt, starterFrom: starterFrom)
            : PinnedPlan.items(for: persona.key, storyDay: storyDay)
        // One plan per day (item 1): a training calendar's run wins over
        // Evergreen's own workout that day, and a return-plan session wins over both (item 21).
        let runDays = Set((trainingRuns.map(\.start) + returnSessions.map(\.start)).map { calendar.startOfDay(for: $0) })
        // During a return plan, Evergreen's own runs pause too, so no one runs twice (item 21).
        let returning = returnPlan.map { $0.status == .active || $0.status == .paused } ?? false
        return items.filter {
            !runDays.contains(calendar.startOfDay(for: $0.slot.start))
                && !(returning && $0.slot.activityType == "Running" && $0.slot.end > (returnPlan?.start ?? .distantFuture))
        }
    }

    /// Where the person's history begins: Apple Health's first workout, or Jordan's mock history.
    var historyStart: Date {
        guard persona.key.isReal else { return persona.historyStart }
        return health.historyStart.map { calendar.startOfDay(for: $0) } ?? storyDay
    }

    /// The pinned plan with every applied, not-undone action on top. Undoing an
    /// action just drops it from this replay.
    var plan: [PlanItem] { foldedPlan.plan }

    /// The workouts a skip in effect took off the plan, as they were when skipped
    /// (learning loop D45): Today lists them as muted rows that can be put back.
    var skippedItems: [PlanItem] { foldedPlan.skipped }

    /// The base plan with every applied, not-undone action replayed on top, and
    /// what the skips took off it.
    private var foldedPlan: (plan: [PlanItem], skipped: [PlanItem]) {
        var items = basePlan
        var skipped: [PlanItem] = []
        for action in appliedActions where !isUndone(action) {
            guard let id = action.planItemId, let after = action.after else { continue }
            switch action.kind {
            case .bookComeback, .addRoutine:
                items.append(PlanItem(
                    id: id, slot: after, points: action.points ?? StandInAgent.basePoints,
                    source: action.kind == .bookComeback ? .comeback : .routine
                ))
            case .move, .shrink, .purchase, .cancelPurchase:
                // A day pass moves the workout to the gym; its cancel moves it back.
                if let index = items.firstIndex(where: { $0.id == id }) { items[index].slot = after }
            case .addWorkout:
                // Break-in runs leave the plan when their order is cancelled.
                if let purchaseId = action.purchaseId, purchaseState(purchaseId)?.status == .cancelled { continue }
                items.append(PlanItem(id: id, slot: after, points: action.points ?? StandInAgent.basePoints, source: .plan))
            case .skip:
                // Off the plan, so off the calendar, the reminders, the Watch and the agent's snapshot:
                // never a miss and never a comeback (P4).
                if let index = items.firstIndex(where: { $0.id == id }) { skipped.append(items.remove(at: index)) }
            case .ease, .note, .purchaseOutcome:
                break
            }
        }
        return ((items + swapItems + returnItems).sorted { $0.slot.start < $1.slot.start },
                skipped.sorted { $0.slot.start < $1.slot.start })
    }

    var todayPlan: [PlanItem] { plan.filter { calendar.isDate($0.slot.start, inSameDayAs: storyDay) } }

    var workouts: [Workout] {
        (persona.key.isReal ? health.workouts : persona.workouts.map(rated)) + loggedWorkouts.map(rated)
    }

    /// Every applied action, oldest first, undone ones included.

    /// Newest first.
    var feed: [AgentAction] { appliedActions.reversed() }

    /// The one card on Today: the latest action that's still in effect. A
    /// learned move shows on its row and never takes the card (learning loop, D11).
    var latestAction: AgentAction? { feed.first { !isUndone($0) && !isLearned($0) } }

    /// A purchase as of its newest action still in effect. Each state change is
    /// its own action (the phone ignores known ids), so the trail folds here.
    func purchaseState(_ purchaseId: String) -> Purchase? {
        appliedActions.last { $0.purchaseId == purchaseId && $0.purchase != nil && !isUndone($0) }?.purchase
    }

    /// Every action in one purchase's trail, oldest first.
    func purchaseTrail(_ purchaseId: String) -> [AgentAction] {
        appliedActions.filter { $0.purchaseId == purchaseId }
    }

    // MARK: Harness planner (read-only)

    /// Whether the harness planner is set up (it shares the shoe pick's
    /// URL) and may be asked: its request carries calendar busy times, so
    /// "Keep it on my phone" hides it (BN2).
    var plannerAvailable: Bool { mayUpload && PlannerClient.configured() != nil }

    /// What the planner needs about this person now: the demo clock, the shoe
    /// wear and race from the demo, the new pair's arrival once one is ordered,
    /// the busy times on their other calendars and, with uploads allowed, the
    /// phone's memory for anyone (D18) and a real person's history.
    func plannerRequest() async -> PlannerClient.Request {
        var request = PlannerClient.request(
            persona: persona.key.rawValue, now: now, demo: run.demo, newPairArrives: newShoesArrive,
            busy: calendarSync.busyTimes(from: storyDay, excludingCalendars: profile.trainingCalendarIds), cal: calendar
        )
        // Only after a "yes" (BN2): not asked yet counts as no.
        if persona.key.isReal, mayUpload {
            request.user = DeviceIdentity.userId
            request.history = HistoryPayload(health, cal: calendar)
        }
        if mayUpload, let memory {
            request.memory = await memory.plannerMemory(personaKey: persona.key.rawValue, now: RecommendClient.instant(now, calendar),
                                                        timeZone: calendar.timeZone.identifier)
        }
        return request
    }

    /// When the ordered pair arrives; nil before Order it or after Cancel order.
    private var newShoesArrive: Date? {
        let shoes = Set(appliedActions.compactMap(\.purchaseId).filter { $0.hasPrefix("shoes-") })
        return shoes.compactMap(purchaseState).first { $0.status == .bought }?.options.first?.arrives
    }

    /// The person's standing spending rule (premise 2), set once in onboarding.
    nonisolated static let mandate = [
        Mandate(id: "ask-first", text: "Always check with me before buying anything.", category: .any, maxAutoCents: 0),
    ]

    func isUndone(_ action: AgentAction) -> Bool { undoneIds.contains(action.id) }

    func completion(for item: PlanItem) -> Completion? {
        response?.completions.first { $0.planItemId == item.id }
    }

    func isMissed(_ item: PlanItem) -> Bool {
        completion(for: item) == nil && item.slot.end.addingTimeInterval(StandInAgent.grace) <= now
    }

    // MARK: Agent

    /// Moves to today when the day has changed since the app started: iOS can keep it in
    /// memory for days, so a launch isn't enough. Called when the app comes forward, and on
    /// every tick for a real person; a demo person's story never restarts mid-demo.
    func startNewDayIfNeeded() {
        let today = calendar.startOfDay(for: Date())
        guard run.storyDay != today else { return }
        persona = Persona.load(persona.key, storyDay: today)
        beginDay(today)
        save()
    }

    /// A new day is a new story day. A demo person's run starts over; a real
    /// person's decisions carry on (eng review D4).
    private func beginDay(_ today: Date) {
        run.startDay(today, keepingHistory: persona.key.isReal, in: context)
        response = nil
        demoLearningIsStale = true
        forgetDemoRatings()
    }

    /// A real person's week comes from their history, so nothing is planned, put on the
    /// calendar or sent to the Watch until it can be read.
    var waitsForHealth: Bool { persona.key.isReal && healthIsLocked }

    /// Ticks now, then every minute while the app is on screen, so a window that
    /// passes with the app open is still noticed.
    func keepTicking() async {
        while !Task.isCancelled {
            await tick()
            try? await Task.sleep(for: .seconds(60))
        }
    }

    func tick() async {
        // No agent during onboarding: before the training-calendar step a
        // Runna run reads as a meeting, and it moved Evergreen's run (with a
        // notification) mid-onboarding. `completeOnboarding` ticks first.
        guard onboarded, !waitsForHealth else { return }
        if persona.key.isReal {
            startNewDayIfNeeded()
            if starterFrom == nil, HistoryPlan.usualWeek(health.workouts, storyDay: storyDay, calendar: calendar).isEmpty {
                starterFrom = storyDay
            }
        }
        // Before the snapshot, so the calendar rule sees a learned time, not the old one.
        await refreshLearned()
        recordUnansweredWeeks()
        uploadRangeWeek()
        Task { await outbox.flush() }
        latestTick += 1
        let thisTick = latestTick
        let agent = AgentChoice.current(uploadsAllowed: mayUpload)
        agentName = agent.name
        let snapshot = TickSnapshot(
            now: now,
            timeZone: calendar.timeZone.identifier,
            persona: persona.key.rawValue,
            historyStart: historyStart,
            planCreatedAt: PinnedPlan.createdAt(storyDay: storyDay),
            plan: plan,
            workouts: workouts,
            actions: appliedActions.filter { !isUndone($0) },
            undoneActionIds: appliedActions.map(\.id).filter(undoneIds.contains),
            busy: calendarSync.busyTimes(from: storyDay, excludingCalendars: profile.trainingCalendarIds),
            mandate: Self.mandate,
            approvedPurchaseIds: run.approvedPurchaseIds,
            demo: run.demo,
            visits: run.visits,
            identityVerified: identityVerified
        )
        do {
            let response = try await agent.tick(snapshot)
            guard thisTick == latestTick else { return }
            offline = false
            apply(response)
        } catch {
            guard thisTick == latestTick else { return }
            // Keep the last good screen up with a quiet label (design D5).
            offline = true
        }
        recordPlannedWorkouts()
        await syncMemory()
    }

    /// Sends a brake event to Amplitude: fixed words only (item 9), and only
    /// once uploads are allowed (BN2).
    func track(_ event: AnalyticsEvent) {
        guard mayUpload else { return }
        amplitude?.track(eventType: event.name, eventProperties: event.properties)
    }

    /// Turns Amplitude on or off with the upload consent (BN2). The client is
    /// made on the first "yes"; after a "no" it stays opted out until relaunch.
    func applyUploadConsent() {
        if mayUpload, amplitude == nil, let amplitudeKey {
            amplitude = Amplitude(configuration: Configuration(apiKey: amplitudeKey, serverZone: .US))
        }
        amplitude?.configuration.optOut = !mayUpload
    }

    /// Whether a memory tap may stage Amplitude events: the same test a sync uses for its sink.
    var sendsMemoryEvents: Bool { mayUpload && amplitude != nil }

    /// Rolls the person's memory and sends its staged events to Amplitude when
    /// a key is set and uploads are allowed (memory-agent/docs/AMPLITUDE.md,
    /// BN2). Never blocks the agent.
    func syncMemory() async {
        guard let memory else { return }
        let sink = mayUpload ? amplitude.map(AmplitudeSink.init) : nil
        let input = MemoryInput(
            personaKey: persona.key.rawValue, historyStart: historyStart,
            now: now, workouts: workouts, calendar: calendar
        )
        let report = await memory.sync(input, sink: sink)
        amplitudeSent += report.sent
        memoryReport = report
    }

    private func apply(_ response: TickResponse) {
        let known = Set(run.actions.map(\.actionId))
        for action in response.actions where !known.contains(action.id) {
            record(action)
            announceMove(action)
            notePush(action)
        }
        // A workout that finished a plan item gets its Done sheet once.
        let seen = Set(run.seenCompletions)
        let fresh = response.completions.filter { !seen.contains($0.planItemId) }
        if !fresh.isEmpty {
            run.seenCompletions += fresh.map(\.planItemId)
            celebration = fresh.last
            for completion in fresh where completion.comeback { noteComebackDone(completion) }
        }
        self.response = response
        run.lastResponse = try? JSONEncoder.contract.encode(response)
        save()
    }

    // MARK: Person's choices

    func undo(_ action: AgentAction) {
        guard let record = run.actions.first(where: { $0.actionId == action.id }), !record.undone else { return }
        record.undone = true
        if action.kind == .bookComeback, let after = action.after {
            upload(.comeback("undone", item: after, points: action.points, comebackId: action.id, at: Date(), calendar: calendar))
        }
        // An undone skip also forgets its "not today" (D47), after the tap itself has landed (C3-S4-1).
        if action.kind == .skip, !isLearned(action) { forgetSkipTap(of: action) }
        save()
        Task { await tick() }
    }

    /// "Order it" on a purchase that's waiting for the person.
    func approvePurchase(_ purchaseId: String) {
        guard !run.approvedPurchaseIds.contains(purchaseId) else { return }
        run.approvedPurchaseIds.append(purchaseId)
        amplitude?.track(eventType: "Purchase Approved")
        save()
        Task { await tick() }
    }

    /// Persona finished the inquiry: purchases may go ahead, and the agent may
    /// buy under the person's rule from now on.
    func identityVerified(inquiryId: String) {
        identityVerified = true
        UserDefaults.standard.set(true, forKey: "identity_verified")
        UserDefaults.standard.set(inquiryId, forKey: "persona_inquiry_id")
    }

    /// Demo control: back to unverified, so the next purchase asks for the check again.
    func forgetVerification() {
        identityVerified = false
        UserDefaults.standard.removeObject(forKey: "identity_verified")
        UserDefaults.standard.removeObject(forKey: "persona_inquiry_id")
        Task { await tick() }
    }

    /// "Pick another time": logged as the person's own move so it shows in the feed.
    func move(_ item: PlanItem, to start: Date) {
        let after = Slot(start: start, end: start.addingTimeInterval(item.slot.end.timeIntervalSince(item.slot.start)),
                         activityType: item.slot.activityType)
        record(AgentAction(
            id: "user-move-\(UUID().uuidString)", kind: .move, planItemId: item.id,
            before: item.slot, after: after, reason: "You picked this time.", createdAt: now
        ))
        save()
        Task { await tick() }
    }

    /// Onboarding's calendar step, and "Turn on Calendar" before anyone has
    /// been asked. Puts the plan on the calendar if access is granted.
    func requestCalendarAccess() async {
        await calendarSync.requestAccess()
        syncCalendar()
    }

    /// Something changed on the phone's calendars, maybe a meeting on a
    /// workout (slot defense). The app's own writes land here too; a tick that
    /// changes nothing writes nothing, so this settles.
    private func calendarChanged() {
        calendarChangeTask?.cancel()
        calendarChangeTask = Task {
            try? await Task.sleep(for: .seconds(1))
            guard !Task.isCancelled else { return }
            await tick()
        }
    }

    // MARK: Notifications and Live Activity

    /// The next workout that isn't done or missed yet.
    var nextWorkout: PlanItem? {
        plan.first { completion(for: $0) == nil && !isMissed($0) && $0.slot.end > now }
    }

    /// Onboarding's notifications step.
    func requestNotificationAccess() async {
        await notifier.requestAccess()
        await refreshNotifications()
    }

    func refreshNotifications() async {
        await notifier.refreshAccess()
        notificationAccess = notifier.access
        notificationAccessChecked = true
        await scheduleNotifications()
    }

    private func scheduleNotifications() async {
        // Before onboarding ends the plan is still a demo person's.
        guard onboarded, !waitsForHealth else { return }
        // A swap's run already had its notes and morning check; no 30-minute reminder too (R9).
        let upcoming = plan.filter { completion(for: $0) == nil && $0.source != .swap }
        await notifier.scheduleReminders(for: upcoming)
        await notifier.scheduleGuardrail(guardrailNotes)
    }

    /// Starts clean: a reinstall keeps calendar events, so clear the plan and
    /// any demo meeting a previous install left before the first plan syncs,
    /// then the agent's first tick, with the training calendars now chosen.
    func completeOnboarding() {
        calendarSync.removeAllEvents(around: storyDay)
        todayIsLoaded = false
        if !demoControlsOn() { startOwnWeek() }
        run.onboarded = true
        save()
        // For a demo, Jordan's week stays unless Apple Health has workouts.
        Task {
            await refreshHealth()
            if !health.workouts.isEmpty, !persona.key.isReal { switchPerson(to: .me) }
            await tick()
            todayIsLoaded = true
        }
    }

    /// Demo controls turned off, or never on: anyone left on a demo person gets their own week.
    func leaveDemoIfOff() {
        guard onboarded, !persona.key.isReal, !demoControlsOn() else { return }
        calendarSync.removeAllEvents(around: storyDay)
        startOwnWeek()
        save()
    }

    /// The person's own week, planned once Apple Health has answered: from their history, or
    /// the starter walks when there is none or they said no.
    private func startOwnWeek() {
        guard !persona.key.isReal else { return }
        run.persona = PersonaKey.me.rawValue
        clearRun(storyDay: storyDay)
        persona = Persona.load(.me, storyDay: storyDay)
        starterFrom = nil
        healthIsLocked = true
    }

    // MARK: Apple Health

    /// Reads Apple Health again (on launch and when the app comes forward, for
    /// the person's own week) and re-plans when anything changed.
    /// A read that fails keeps the last history: no answer isn't "no workouts".
    func refreshHealth() async {
        // Unlocked since, but Health still doesn't answer: the saved copy can be opened now.
        guard let read = await readHealth(calendar) ?? (healthIsLocked ? savedHistory() : nil) else { return }
        let changed = read.workouts != healthRead.workouts || read.days != healthRead.days
        let wasLocked = healthIsLocked
        healthRead = read
        healthIsLocked = false
        if wasLocked { save() }                 // what waited: the calendar, the reminders, the Watch
        applyWaitingSkips()
        shareFinishedWorkouts()
        if changed || wasLocked, persona.key.isReal { await tick() }
    }

    /// Asks for Apple Health (if it hasn't been) and switches to the person's own week.
    func useAppleHealth() async {
        await Permissions.requestHealth()
        await refreshHealth()
        switchPerson(to: .me)
    }

    // MARK: Demo controls

    /// The test meeting's title, kept so the move notification can name it.
    /// Calendar sync passes only busy times to the agent, never titles.
    @ObservationIgnored private var testMeeting: (title: String, start: Date)?

    /// The workout "Add a meeting" lands on: the next one still ahead.
    var nextUpcomingWorkout: PlanItem? {
        plan.first { $0.slot.start > now && completion(for: $0) == nil }
    }

    /// Puts a 1-hour "Team sync" on the person's calendar starting 15 minutes
    /// before that workout. The calendar change triggers the tick that moves it.
    func addTestMeeting() {
        guard let item = nextUpcomingWorkout else { return }
        let start = item.slot.start.addingTimeInterval(-15 * 60)
        testMeeting = (CalendarSync.testMeetingTitle, start)
        calendarSync.addTestMeeting(start: start, end: start.addingTimeInterval(60 * 60))
    }

    /// When the agent moves a workout off a meeting, says so as a notification:
    /// "Team sync landed on your run … I moved it to 6:45 PM."
    private func announceMove(_ action: AgentAction) {
        guard action.id.hasPrefix("defend-"), let before = action.before, let after = action.after else { return }
        let meeting = testMeeting.flatMap { $0.start < before.end ? $0 : nil }
        let copy = NotificationCopy.moved(before: before, after: after, meeting: meeting)
        Task { await notifier.send(copy, id: action.id) }
    }

    func switchPerson(to key: PersonaKey, clock: Int? = nil, demo: ((Persona) -> DemoConditions)? = nil) {
        run.persona = key.rawValue
        if key.isReal { starterFrom = nil }
        clearRun(storyDay: storyDay)
        persona = Persona.load(key, storyDay: storyDay)
        run.clockMinutes = clock
        run.demo = demo?(persona)
        save()
        Task { await tick() }
    }

    /// The rain the day-pass rule reacts to: the start of tomorrow's first
    /// outdoor workout (Jordan's Saturday 8:30 AM long run).
    var rainTime: Date? {
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: storyDay) ?? storyDay
        return plan.first {
            StandInAgent.outdoorTypes.contains($0.slot.activityType)
                && calendar.isDate($0.slot.start, inSameDayAs: tomorrow) && $0.slot.start > now
        }?.slot.start
    }

    /// Race day in the shoes demo.
    var raceDate: Date? { run.demo?.raceDate }

    /// Demo control: rain on Saturday's run; the agent suggests a day pass.
    func forecastRain() {
        guard let rainTime else { return }
        var demo = run.demo ?? DemoConditions()
        demo.rainAt = rainTime
        demo.forecastClear = false
        run.demo = demo
        save()
        Task { await tick() }
    }

    // MARK: Demo beats
    // Each beat starts from a clean run for Jordan, so the beats can be shown
    // in any order and an earlier one never covers the next.

    /// The plan: "Let's do three workouts this week."
    func showPlan() {
        resetDemo()
    }

    /// Friday, 4 PM: a "Team sync" lands on tonight's 6 PM run; Evergreen moves the
    /// run and sends a notification about it.
    func showMovedDemo() {
        calendarSync.removeAllEvents(around: storyDay)
        switchPerson(to: .jordan, clock: 16 * 60)
        addTestMeeting()
    }

    /// The brake (plan items 5–8): Jordan's training app plans a 2½-hour long
    /// run tomorrow morning; his longest run this month was under 2 hours.
    func showBrakeDemo() {
        resetDemo()
        // The return beat's injury changes the suggestion; this beat starts without it.
        profile.injuryMonth = nil
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: storyDay) ?? storyDay
        func at(_ day: Date, _ hour: Int, plus days: Int = 0) -> Date {
            let date = calendar.date(byAdding: .day, value: days, to: day) ?? day
            return calendar.date(bySettingHour: hour, minute: 0, second: 0, of: date) ?? date
        }
        let id = calendarSync.addDemoTrainingWeek([
            ("Long run 2h 30", at(tomorrow, 8), 150),
            ("Easy 40 min", at(tomorrow, 7, plus: 2), 40),
            ("Tempo 45 min", at(tomorrow, 18, plus: 3), 45),
        ])
        if let id { setTrainingCalendars(profile.trainingCalendarIds.union([id])) }
    }

    /// Rain on Saturday's run: the agent suggests a gym day pass.
    func showRainDemo() {
        resetDemo()
        forecastRain()
    }

    /// Jordan's shoes near 400 miles with a race in 9 days. His 30-day history
    /// adds about 125 miles to the 267 already on the pair.
    func showShoesDemo() {
        calendarSync.removeAllEvents(around: storyDay)
        switchPerson(to: .jordan) { [calendar, storyDay] person in
            DemoConditions(
                shoesBoughtOn: person.historyStart,
                shoesStartMiles: 267,
                raceDate: calendar.date(byAdding: .day, value: 9, to: storyDay)
            )
        }
    }

    /// Clears the run (actions, logged workouts, the clock), the Evergreen
    /// calendar and the test meeting.
    func resetDemo() {
        calendarSync.removeAllEvents(around: storyDay)
        // A return plan belongs to the beat that started it, not the next person.
        returnPlans.forEach(context.delete)
        testMeeting = nil
        demoHealthDays = []
        switchPerson(to: .jordan)
    }

    // MARK: Storage

    /// For extensions: the run's logged workouts and demo clock are private.
    func runWorkoutsAppend(_ record: LoggedWorkout) { run.workouts.append(record) }
    func setClockMinutes(_ minutes: Int?) { run.clockMinutes = minutes }

    /// Appends an action to the log, after everything already applied.
    func record(_ action: AgentAction) {
        let next = (run.actions.map(\.sequence).max() ?? -1) + 1
        let record = ActionRecord(action, sequence: next)
        context.insert(record)
        run.actions.append(record)
    }

    /// Brings the learned moves on `items` in line with what the memory wants
    /// now: records a wanted one once, and removes one the memory no longer
    /// asks for, so the same answer given again (or a time that is free
    /// again) records it afresh. A learned move the person put back keeps its
    /// undone record, so it is never recorded again. True when anything changed.
    func reconcileLearned(_ wanted: [AgentAction], among items: [PlanItem]) -> Bool {
        var changed = false
        for item in items {
            // A workout can carry a learned slot change, a learned ease and a learned skip at once (P3-A2).
            let want = wanted.filter { $0.planItemId == item.id }
            let ids = Set(want.map(\.id))
            let stale = run.actions.filter {
                $0.planItemId == item.id && $0.actionId.hasPrefix(Self.learnedPrefix) && !$0.undone && !ids.contains($0.actionId)
            }
            for record in stale {
                run.actions.removeAll { $0 === record }
                context.delete(record)
                changed = true
            }
            for action in want where !run.actions.contains(where: { $0.actionId == action.id }) {
                record(action)
                changed = true
            }
        }
        return changed
    }

    /// Drops the day's actions, logged workouts, points and clock. The person
    /// and onboarding stay.
    private func clearRun(storyDay: Date) {
        run.startDay(storyDay, keepingHistory: false, in: context)
        response = nil
        demoLearningIsStale = true
        forgetDemoRatings()
        forgetPlannedWorkouts()
    }

    /// Saves the run, refreshes what views read, then brings the
    /// Evergreen calendar in line with the plan. Every change to the run
    /// goes through here.
    func save() {
        do {
            try context.save()
        } catch {
            assertionFailure("Couldn't save the run: \(error)")
        }
        refreshTrainingRuns()
        refreshFromStore()
        pushWatchState()
        syncCalendar()
        Task { await scheduleNotifications() }
    }

    private func refreshFromStore() {
        let records = run.actions.sorted { $0.sequence < $1.sequence }
        appliedActions = records.map(\.action)
        undoneIds = Set(records.filter(\.undone).map(\.actionId))
        loggedWorkouts = run.workouts.map(\.workout).sorted { $0.start < $1.start }
        decisions = (try? context.fetch(FetchDescriptor<GuardrailDecision>(sortBy: [SortDescriptor(\.createdAt)]))) ?? []
        checkIns = (try? context.fetch(FetchDescriptor<CheckInRecord>(sortBy: [SortDescriptor(\.createdAt)]))) ?? []
        painRecords = (try? context.fetch(FetchDescriptor<PainRecord>(sortBy: [SortDescriptor(\.weekStart)]))) ?? []
        returnPlans = (try? context.fetch(FetchDescriptor<ReturnPlanState>(sortBy: [SortDescriptor(\.createdAt)]))) ?? []
        ratingEfforts = Dictionary(((try? context.fetch(FetchDescriptor<EffortRating>())) ?? []).map { ($0.workoutId, $0.effort) },
                                   uniquingKeysWith: { _, last in last })
        finishReturnPlanIfDone()
    }

    /// Reads the picked training calendars again (plan item 1), and withdraws
    /// swaps whose source run is gone (item 8).
    func refreshTrainingRuns() {
        let today = calendar.startOfDay(for: now)
        guard calendarSync.access == .on else { return }
        let runs = calendarSync.plannedRuns(on: profile.trainingCalendarIds, from: today, days: Self.trainingWindowDays,
                                            calendar: calendar)
        if runs != trainingRuns { trainingRuns = runs }
        withdrawOrphanedSwaps(window: today..<(calendar.date(byAdding: .day, value: Self.trainingWindowDays, to: today) ?? today))
    }

    /// Puts the plan on the calendar: the pinned week and the agent's moves,
    /// minus anything undone. Without access the plan stays in the app.
    private func syncCalendar() {
        calendarAccess = calendarSync.access
        // Allowing the calendar is a step of onboarding, when the plan is still a demo person's.
        guard calendarAccess == .on, onboarded, !waitsForHealth else { return }
        var reasons: [String: String] = [:]
        for action in appliedActions where !isUndone(action) {
            if let id = action.planItemId { reasons[id] = action.reason }
        }
        let entries = CalendarEntry.entries(for: plan, reasons: reasons, titles: swapTitles.merging(returnTitles) { $1 },
                                            storyDay: storyDay, calendar: calendar)
        calendarSync.sync(entries, from: storyDay)
    }
}
