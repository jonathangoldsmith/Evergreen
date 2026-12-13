import Foundation
import JavaScriptCore
import os

/// Runs the memory bundle (memory-agent, built to Resources/Memory/memory-phone.js)
/// in JavaScriptCore. A sync rolls the person's memory and, when an Amplitude
/// key is set, hands the staged events to the sink and acknowledges them.
/// Memory lives in Application Support/Memory, one folder per person.
actor MemoryEngine {
    private static let log = Logger(subsystem: "com.evergreentraining.app", category: "memory")

    struct Report: Sendable, Equatable {
        /// Events Amplitude accepted during this sync.
        var sent = 0
        /// Events still waiting in the outbox.
        var pending = 0
        /// What went wrong, if anything; the bundle's error names only.
        var problem: String?
    }

    private let context: JSContext
    private let root: String
    private let secret: String
    private var running = false
    /// Midnights already rolled as completed days, so each day's `memory_rolled` is staged once per launch.
    private var rolledDays: Set<String> = []

    /// Nil when the bundle is missing or doesn't load.
    init?(root: URL, secret: String, bundle: Bundle = .main) {
        guard let url = bundle.url(forResource: "memory-phone", withExtension: "js"),
              let script = try? String(contentsOf: url, encoding: .utf8),
              (try? FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)) != nil,
              let resolved = MemoryFiles.realpath(root.path)["v"] as? String,
              let context = JSContext()
        else { return nil }
        // The store refuses paths that leave the person's folder, so give it the real path (/var is a symlink on a phone).
        self.root = resolved
        self.secret = secret
        self.context = context
        Self.installHost(in: context)
        context.evaluateScript(script)
        guard context.exception == nil, context.objectForKeyedSubscript("memoryRoll")?.isObject == true else { return nil }
    }

    /// The memory folder in Application Support, with this install's id secret.
    static func standard() -> MemoryEngine? {
        guard let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else { return nil }
        return MemoryEngine(root: support.appending(path: "Memory"), secret: IdSecret.load())
    }

    /// The person's opaque user id: the same HMAC the bundle uses for its own ids.
    func userId(_ personaKey: String) -> String {
        "usr_" + MemoryFiles.hmac(secret, "usr\u{0}persona|\(personaKey)").prefix(16)
    }

    /// Delivers what's waiting, rolls yesterday (once) and today so far, and
    /// delivers what those staged. Without a sink, memory still rolls and no
    /// events are staged. A sync already in progress makes this one a no-op.
    func sync(_ input: MemoryInput, sink: (any EventSink)?) async -> Report {
        guard !running else { return Report() }
        running = true
        defer { running = false }

        let user = userId(input.personaKey)
        setSending(sink != nil)
        var report = Report()

        if let sink, !(await drain(user, sink, into: &report)) { return finish(user, report) }

        let midnight = input.timestamp(input.midnight)
        if !rolledDays.contains("\(user)|\(midnight)") {
            let rolled = roll(user, snapshot: input.snapshot(exportDate: input.midnight), now: midnight, into: &report)
            if rolled { rolledDays.insert("\(user)|\(midnight)") }
            if let sink, !(await drain(user, sink, into: &report)) { return finish(user, report) }
        }

        if input.now > input.midnight {
            _ = roll(user, snapshot: input.snapshot(exportDate: input.now), now: input.timestamp(input.now), into: &report)
            if let sink { _ = await drain(user, sink, into: &report) }
        }
        return finish(user, report)
    }

    // MARK: Usual times (learning loop, part 1)

    /// A planned workout as the draft reads it. Times carry the phone's offset.
    struct Row: Sendable, Equatable {
        var id: String
        var activityType: String
        var start: String
        var end: String
    }

    /// A stretch the draft must keep clear.
    struct Span: Sendable, Equatable {
        var start: String
        var end: String
    }

    /// A usual time: a workout planned in this weekday (1 = Monday) and hour
    /// moves to `picked` ("08:30").
    struct Usual: Sendable, Equatable, Identifiable {
        var weekday: Int
        var hour: Int
        var picked: String
        var reason: String
        /// The answer's fact line, sent to the planner (D18).
        var line: String = ""
        var id: String { "\(weekday)-\(hour)" }
    }

    /// A length, kept-easy or left-off answer (learning loop Part 3): it covers
    /// this weekday's (1 = Monday) workout of this activity at any time (D43).
    struct Answer: Sendable, Equatable, Identifiable {
        enum Kind: String, Sendable { case length, easy, off }
        var kind: Kind
        var weekday: Int
        var activityType: String
        /// The hour of the workout the answer was given about; the rule doesn't use it.
        var hour: Int
        /// The length the person picked, for a length answer.
        var minutes: Int?
        /// The answer's fact line, sent to the planner (D18).
        var line: String = ""
        var id: String { "\(kind.rawValue)-\(weekday)-\(activityType)" }
    }

    /// The skips that stood in the last 4 weeks for one weekday and activity (D54).
    struct SkipGroup: Sendable, Equatable {
        var weekday: Int
        var activityType: String
        /// The latest skip's hour, for the answer line (P3-R3).
        var hour: Int
        var at: [Date]
        var recIds: [String]
    }

    struct Change: Sendable, Equatable {
        var id: String
        var start: String
        var end: String
        /// A kept-easy answer covers it (D44).
        var easy = false
        /// A left-off answer covers it (D54).
        var skip = false
    }

    struct Draft: Sendable, Equatable {
        var changes: [Change] = []
        var learned: [Usual] = []
        var answers: [Answer] = []
        var skips: [SkipGroup] = []
    }

    /// A "Usually" answer with what the person picked (a time, a length, kept
    /// easy or left off), or a plain skip ("not today" with nothing picked, D46).
    /// False when the memory didn't store it. `sending` stages its Amplitude
    /// events for the next sync.
    func tap(personaKey: String, recId: String, activityType: String, weekday: Int, hour: Int,
             reason: String, picked: String? = nil, cut: Int? = nil, easy: Bool = false, off: Bool = false,
             now: Date, sending: Bool) -> Bool {
        setSending(sending)
        // The memory's tap time is UTC with a Z, which is this formatter's default.
        var args: [String: Any] = [
            "root": root, "user": userId(personaKey), "recId": recId, "activityType": activityType,
            "weekday": weekday, "hour": hour, "action": "declined", "reason": reason,
            "now": ISO8601DateFormatter().string(from: now),
        ]
        if let picked { args["picked"] = picked }
        if let cut { args["cut"] = cut }
        if easy { args["easy"] = true }
        if off { args["off"] = true }
        return call("memoryTap", args)["written"] as? Bool == true
    }

    /// Forgets one answer or skip by its recommendation id (an Undone skip, D47).
    func forgetRecommendation(personaKey: String, recId: String) -> Bool {
        call("memoryForget", ["root": root, "user": userId(personaKey), "what": "recommendation", "recId": recId])["ok"] as? Bool == true
    }

    /// Forgets the length, kept-easy or left-off answer for one weekday and activity.
    func forgetAnswer(personaKey: String, kind: Answer.Kind, weekday: Int, activityType: String) -> Bool {
        call("memoryForget", ["root": root, "user": userId(personaKey), "what": "answer", "kind": kind.rawValue,
                              "weekday": weekday, "activityType": activityType])["ok"] as? Bool == true
    }

    /// The planned workouts a usual time moves, and the usual times held. Nil
    /// when the memory can't answer.
    func draft(personaKey: String, plan: [Row], busy: [Span], now: String, timeZone: String) -> Draft? {
        let answer = call("memoryDraft", [
            "root": root, "user": userId(personaKey), "now": now, "timeZone": timeZone,
            "plan": plan.map { ["id": $0.id, "activity": $0.activityType, "start": $0.start, "end": $0.end] },
            "busy": busy.map { ["start": $0.start, "end": $0.end] },
        ])
        guard answer["ok"] as? Bool == true else { return nil }
        let changes = (answer["changes"] as? [[String: Any]] ?? []).compactMap { row -> Change? in
            guard let id = row["id"] as? String, let start = row["start"] as? String, let end = row["end"] as? String
            else { return nil }
            return Change(id: id, start: start, end: end, easy: row["easy"] as? Bool == true, skip: row["skip"] as? Bool == true)
        }
        let learned = (answer["learned"] as? [[String: Any]] ?? []).compactMap { row -> Usual? in
            guard let weekday = row["weekday"] as? Int, let hour = row["hour"] as? Int,
                  let picked = row["picked"] as? String, let reason = row["reason"] as? String
            else { return nil }
            return Usual(weekday: weekday, hour: hour, picked: picked, reason: reason, line: row["line"] as? String ?? "")
        }
        let given = answer["answers"] as? [String: Any] ?? [:]
        let answers = [("lengths", Answer.Kind.length), ("easy", .easy), ("off", .off)].flatMap { key, kind in
            (given[key] as? [[String: Any]] ?? []).compactMap { row -> Answer? in
                guard let weekday = row["weekday"] as? Int, let type = row["activityType"] as? String,
                      let hour = row["hour"] as? Int
                else { return nil }
                return Answer(kind: kind, weekday: weekday, activityType: type, hour: hour, minutes: row["minutes"] as? Int,
                              line: row["line"] as? String ?? "")
            }
        }
        let skips = (answer["skips"] as? [[String: Any]] ?? []).compactMap { row -> SkipGroup? in
            guard let weekday = row["weekday"] as? Int, let type = row["activityType"] as? String,
                  let hour = row["hour"] as? Int, let at = row["at"] as? [Double]
            else { return nil }
            return SkipGroup(weekday: weekday, activityType: type, hour: hour,
                             at: at.map { Date(timeIntervalSince1970: $0 / 1000) }, recIds: row["ids"] as? [String] ?? [])
        }
        return Draft(changes: changes, learned: learned, answers: answers, skips: skips)
    }

    /// What the planner reads from the memory (D12, D18): the planner text, plus the
    /// usual-time lines it lists only as a count (P2-F3). Nil when the bundle can't
    /// give the text, so the request goes without memory (P2-A4).
    func plannerMemory(personaKey: String, now: String, timeZone: String) -> PlannerClient.Request.Memory? {
        let answer = call("memoryPlannerText", ["root": root, "user": userId(personaKey)])
        guard answer["ok"] as? Bool == true, let text = answer["text"] as? String else {
            Self.log.error("planner text unavailable: \(answer["error"] as? String ?? "unknown", privacy: .public)")
            return nil
        }
        let held = draft(personaKey: personaKey, plan: [], busy: [], now: now, timeZone: timeZone)
        // Every answer in effect goes as a fact: usual times, and Part 3's lengths, kept easy and left off.
        let usual = (held?.learned.map(\.line) ?? []) + (held?.answers.map(\.line) ?? [])
        return .init(plannerText: text,
                     facts: Self.factLines(text).map { .init(text: $0, kind: nil) }
                         + usual.filter { !$0.isEmpty }.map { .init(text: $0, kind: "preference") })
    }

    /// The profile and rolling lines of the planner text, as the harness reads `facts`
    /// (harness/INTEGRATION.md, section 7): its fixed slots, load and body facts set the
    /// week's times and reasons, and a phone memory replaces the harness's own copy.
    static func factLines(_ text: String) -> [String] {
        var section = ""
        var lines: [String] = []
        for line in text.split(separator: "\n").map(String.init) {
            if line.hasPrefix("## ") {
                section = line
            } else if line.hasPrefix("- "), section.hasPrefix("## about-user/profile.md") || section.hasPrefix("## health/rolling.md") {
                let fact = String(line.dropFirst(2))
                // The count of rolling lines left out is not a fact.
                if !fact.hasPrefix("health/rolling.md:") { lines.append(fact) }
            }
        }
        return lines
    }

    /// Forgets the usual time for one weekday and hour. False when there was
    /// none, or it couldn't be removed.
    func forgetUsual(personaKey: String, weekday: Int, hour: Int) -> Bool {
        let answer = call("memoryForget", ["root": root, "user": userId(personaKey), "what": "usual", "weekday": weekday, "hour": hour])
        return answer["ok"] as? Bool == true
    }

    // MARK: Steps

    private func roll(_ user: String, snapshot: [String: Any], now: String, into report: inout Report) -> Bool {
        let answer = call("memoryRoll", ["root": root, "user": user, "snapshot": snapshot, "now": now])
        if answer["ok"] as? Bool != true {
            report.problem = answer["error"] as? String ?? "memory roll failed"
            return false
        }
        if let stageError = answer["stageError"] as? String { report.problem = stageError }
        return true
    }

    /// Sends the outbox in batches of 500 and acknowledges each accepted batch.
    /// False when a batch wasn't accepted: it stays in the outbox for next time.
    private func drain(_ user: String, _ sink: any EventSink, into report: inout Report) async -> Bool {
        let flushed = call("memoryFlush", ["root": root, "user": user])
        guard let events = flushed["events"] as? [[String: Any]] else {
            report.problem = flushed["error"] as? String ?? "memory flush failed"
            return false
        }
        for start in stride(from: 0, to: events.count, by: 500) {
            let batch = Array(events[start..<min(start + 500, events.count)])
            guard let data = try? JSONSerialization.data(withJSONObject: batch), await sink.send(batch: data) else {
                report.problem = "Amplitude didn't accept the events"
                return false
            }
            let acked = call("memoryAck", ["root": root, "user": user, "acked": batch.compactMap { $0["insert_id"] as? String }])
            guard acked["ok"] as? Bool == true else {
                report.problem = acked["error"] as? String ?? "memory ack failed"
                return false
            }
            report.sent += batch.count
        }
        return true
    }

    private func finish(_ user: String, _ report: Report) -> Report {
        var report = report
        report.pending = (call("memoryFlush", ["root": root, "user": user])["events"] as? [Any])?.count ?? 0
        return report
    }

    // MARK: JavaScriptCore

    /// The bundle only stages events when `memoryIO` has an id secret.
    private func setSending(_ on: Bool) {
        guard let io = context.objectForKeyedSubscript("memoryIO") else { return }
        if on {
            io.setValue(secret, forProperty: "idSecret")
        } else {
            io.deleteProperty("idSecret")
        }
    }

    /// Calls one of the bundle's seven functions: one JSON string in, one out.
    private func call(_ name: String, _ args: [String: Any]) -> [String: Any] {
        guard let function = context.objectForKeyedSubscript(name),
              let json = try? JSONSerialization.data(withJSONObject: args),
              let text = String(data: json, encoding: .utf8),
              let out = function.call(withArguments: [text])?.toString(),
              let answer = try? JSONSerialization.jsonObject(with: Data(out.utf8)) as? [String: Any]
        else { return ["ok": false, "error": "\(name) failed"] }
        return answer
    }

    /// Sets `globalThis.memoryIO` (memory-agent/docs/PHONE.md) on top of `MemoryFiles`.
    private static func installHost(in context: JSContext) {
        guard let host = JSValue(newObjectIn: context) else { return }
        func set(_ name: String, _ block: Any) {
            host.setObject(block, forKeyedSubscript: name as NSString)
        }
        let one: [(String, @convention(block) (String) -> [String: Any])] = [
            ("readFile", { MemoryFiles.readFile($0) }), ("fsyncFile", { MemoryFiles.fsyncFile($0) }),
            ("fsyncDir", { MemoryFiles.fsyncDir($0) }), ("remove", { MemoryFiles.remove($0) }),
            ("mkdir", { MemoryFiles.mkdir($0) }), ("lstat", { MemoryFiles.lstat($0) }),
            ("realpath", { MemoryFiles.realpath($0) }), ("readdir", { MemoryFiles.readdir($0) }),
        ]
        for (name, block) in one { set(name, unsafeBitCast(block, to: AnyObject.self)) }
        let two: [(String, @convention(block) (String, String) -> [String: Any])] = [
            ("writeFile", { MemoryFiles.writeFile($0, $1) }), ("rename", { MemoryFiles.rename($0, $1) }),
        ]
        for (name, block) in two { set(name, unsafeBitCast(block, to: AnyObject.self)) }
        let sha256: @convention(block) (String) -> String = { MemoryFiles.sha256($0) }
        let hmac: @convention(block) (String, String) -> String = { MemoryFiles.hmac($0, $1) }
        set("sha256", unsafeBitCast(sha256, to: AnyObject.self))
        set("hmac", unsafeBitCast(hmac, to: AnyObject.self))
        context.setObject(host, forKeyedSubscript: "__memoryHost" as NSString)
        context.evaluateScript("""
        (() => {
          const h = globalThis.__memoryHost;
          const r = (x) => {
            if (x.e !== undefined) { const error = new Error(x.e); error.code = x.e; throw error; }
            return x.v;
          };
          globalThis.memoryIO = {
            platform: 'posix',
            readFile: (p) => r(h.readFile(p)),
            writeFile: (p, t) => { r(h.writeFile(p, t)); },
            fsyncFile: (p) => { r(h.fsyncFile(p)); },
            fsyncDir: (p) => { r(h.fsyncDir(p)); },
            rename: (a, b) => { r(h.rename(a, b)); },
            remove: (p) => { r(h.remove(p)); },
            mkdir: (p) => { r(h.mkdir(p)); },
            lstat: (p) => r(h.lstat(p)),
            realpath: (p) => r(h.realpath(p)),
            readdir: (p) => r(h.readdir(p)),
            sha256: (t) => h.sha256(t),
            hmac: (s, d) => h.hmac(s, d),
          };
        })();
        """)
    }
}
