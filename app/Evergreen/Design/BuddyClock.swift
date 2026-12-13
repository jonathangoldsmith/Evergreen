import Foundation

/// Counts only the time the buddy can be seen, so its wave waits for someone to
/// see it and its walk picks up mid-step where it stopped.
struct BuddyClock {
    private var held: TimeInterval = 0
    private var since: Date?

    var isRunning: Bool { since != nil }

    /// A date from before the clock started counts as no time at all: a paused
    /// timeline can hand over an old one as it resumes.
    func elapsed(at date: Date) -> TimeInterval {
        held + (since.map { max(0, date.timeIntervalSince($0)) } ?? 0)
    }

    mutating func run(_ running: Bool, at date: Date = .now) {
        guard running != isRunning else { return }
        held = elapsed(at: date)
        since = running ? date : nil
    }
}
