import Foundation
import Testing
@testable import Evergreen

/// The buddy's motion as functions of time (DESIGN.md Motion): each part starts
/// and ends where the next one begins, and the celebration comes to rest.
@MainActor
struct BuddyMotionTests {
    private static let frame = 1.0 / 30

    @Test func theWalkStartsFromStandingAndGrowsToFullSteps() {
        #expect(WavingBuddy.stride(at: 0) == 0)
        #expect(abs(WavingBuddy.stride(at: Self.frame)) < 0.05)
        let steps = Swift.stride(from: 0.0, to: 2, by: Self.frame).map { WavingBuddy.stride(at: $0) }
        #expect(steps.max()! > 0.95)
        #expect(steps.min()! < -0.95)
    }

    @Test func theClockCountsOnlyTimeInSight() {
        let start = Date(timeIntervalSince1970: 1_000)
        var clock = BuddyClock()
        #expect(clock.elapsed(at: start.addingTimeInterval(60)) == 0)
        clock.run(true, at: start)
        #expect(clock.elapsed(at: start.addingTimeInterval(2)) == 2)
        clock.run(false, at: start.addingTimeInterval(2))
        #expect(clock.elapsed(at: start.addingTimeInterval(90)) == 2)
        clock.run(true, at: start.addingTimeInterval(100))
        // A resumed timeline's first date can be from before the pause.
        #expect(clock.elapsed(at: start.addingTimeInterval(2)) == 2)
        #expect(clock.elapsed(at: start.addingTimeInterval(101)) == 3)
    }

    @Test func theCelebrationStandsThenHopsThenBouncesOnceAndRests() {
        let waiting = CelebratingBuddy.motion(at: -0.5)
        #expect(waiting.hop == 0 && waiting.squash == 0)
        let peaks = Swift.stride(from: 0.0, to: 10, by: 0.01).filter { time in
            let hop = CelebratingBuddy.motion(at: time).hop
            return hop > 0.1 && hop > CelebratingBuddy.motion(at: time - 0.01).hop && hop >= CelebratingBuddy.motion(at: time + 0.01).hop
        }
        #expect(peaks.count == CelebratingBuddy.hops + 1)
        for time in [CelebratingBuddy.length, 60] {
            let rest = CelebratingBuddy.motion(at: time)
            #expect(abs(rest.hop) < 0.001 && rest.squash == 0)
        }
    }

    @Test func theNewTierFillsFromTheFirstLanding() {
        #expect(CelebratingBuddy.growth(at: -0.5) == 0)
        #expect(CelebratingBuddy.growth(at: CelebratingBuddy.hopTime) == 0)
        let halfway = CelebratingBuddy.growth(at: CelebratingBuddy.hopTime + 0.1)
        #expect(halfway > 0 && halfway < 1)
        #expect(abs(CelebratingBuddy.growth(at: CelebratingBuddy.hopTime + 0.3) - 1) < 0.001)
        #expect(abs(CelebratingBuddy.growth(at: CelebratingBuddy.length) - 1) < 0.001)
    }
}
