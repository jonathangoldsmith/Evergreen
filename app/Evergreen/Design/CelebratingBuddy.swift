import SwiftUI

/// The pine buddy celebrating an order or a workout: three hops with arms
/// pumping and a squash on each landing, then one small bounce. The buddy's own
/// motion is the whole moment; no confetti (DESIGN.md). Still under Reduce Motion.
struct CelebratingBuddy: View {
    var filled: Int? = nil
    /// Tiers filled before this workout. The ones gained since fill on the first landing.
    var before: Int? = nil
    /// How long it stands first, such as while a sheet comes up.
    var delay: TimeInterval = 0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date()
    @State private var finished = false

    static let hops = 3
    static let hopTime = 0.5
    /// How long a landing squash lasts, as a share of a hop.
    static let landing = 0.16
    /// The last landing's squash, then the one bounce that ends it.
    static let recovery = 0.2
    static let bounceTime = 0.55
    static let length = Double(hops) * hopTime + recovery + bounceTime

    private var gained: Double { Double((filled ?? 0) - (before ?? filled ?? 0)) }

    var body: some View {
        Group {
            if reduceMotion {
                still
            } else {
                TimelineView(.animation(minimumInterval: 1 / 30, paused: finished)) { timeline in
                    let time = finished ? Self.length : timeline.date.timeIntervalSince(start) - delay
                    let (hop, squash) = Self.motion(at: time)
                    PineBuddy(pose: .celebrating, filled: before ?? filled, growing: gained * Self.growth(at: time),
                              hop: hop, squash: squash)
                }
            }
        }
        .task {
            // A sheet can drop and redo this while it comes up. Dropped isn't
            // finished, and the next go starts from standing.
            start = .now
            do { try await Task.sleep(for: .seconds(reduceMotion ? delay : delay + Self.length)) } catch { return }
            finished = true
        }
    }

    /// Under Reduce Motion the gained tiers fade in instead.
    private var still: some View {
        PineBuddy(pose: .celebrating, filled: before ?? filled, hop: 0.4)
            .overlay {
                if gained > 0 {
                    PineBuddy(pose: .celebrating, filled: filled, hop: 0.4)
                        .opacity(finished ? 1 : 0)
                        .animation(Theme.Motion.enter(), value: finished)
                }
            }
    }

    /// Hop height (0…1) and landing squash (0…1) at a time since the first hop.
    static func motion(at time: TimeInterval) -> (hop: Double, squash: Double) {
        // Standing, then down into the wind-up.
        if time < 0 { return (0, max(0, 1 + time / (landing * hopTime))) }
        let burst = Double(hops) * hopTime
        if time < burst {
            let phase = time.truncatingRemainder(dividingBy: hopTime) / hopTime
            // Each hop starts from a squat: the landing of the one before, or a wind-up.
            let squash = phase < landing ? 1 - phase / landing : 0
            return (sin(.pi * phase), squash)
        }
        let after = time - burst
        if after < recovery {
            return (0, 1 - after / recovery)
        }
        let bounce = min(1, (after - recovery) / bounceTime)
        return (sin(.pi * bounce) * 0.15, 0)
    }

    /// How much of the gained tiers has filled (0…1), from the first landing.
    static func growth(at time: TimeInterval) -> Double {
        Theme.Motion.easeOut.value(at: min(1, max(0, (time - hopTime) / Theme.Motion.medium)))
    }
}
