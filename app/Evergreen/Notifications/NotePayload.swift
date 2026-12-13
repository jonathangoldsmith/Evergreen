import Foundation

/// What a guardrail notification carries in its userInfo: the whole run and
/// flag, because Apple Health can't be read while the phone is locked, so the
/// action records the decision without re-running the rule (plan item 7).
struct NotePayload: Codable, Sendable {
    var run: PlannedRun?
    var flag: GuardrailFlag?
    var weekStart: Date?
    /// The workout an effort question is about (learning loop D24).
    var workoutId: String?
    /// The planned workout a reminder is about, for its "Not today" (learning loop D53, P3-R4).
    var planItemId: String?

    static let key = "guardrail"

    func userInfo() -> [String: Any] {
        guard let data = try? JSONEncoder.contract.encode(self) else { return [:] }
        return [Self.key: data, "open": "today"]
    }

    init(run: PlannedRun? = nil, flag: GuardrailFlag? = nil, weekStart: Date? = nil, workoutId: String? = nil,
         planItemId: String? = nil) {
        self.run = run
        self.flag = flag
        self.weekStart = weekStart
        self.workoutId = workoutId
        self.planItemId = planItemId
    }

    init?(userInfo: [AnyHashable: Any]) {
        guard let data = userInfo[Self.key] as? Data,
              let payload = try? JSONDecoder.contract.decode(NotePayload.self, from: data) else { return nil }
        self = payload
    }
}
