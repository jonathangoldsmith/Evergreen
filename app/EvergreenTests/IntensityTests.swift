import Foundation
import Testing
@testable import Evergreen

/// The intensity guess (learning loop Part 2) against contract/fixtures/intensity.json,
/// the cases harness/tests/test_workouts.py also runs, so the two can't drift (D2),
/// plus the words the phone builds from it.
struct IntensityTests {
    struct File: Decodable {
        let now: String
        let cases: [Case]
    }

    struct Case: Decodable, CustomTestStringConvertible, Sendable {
        struct Planned: Decodable, Sendable { let activityType: String; let minutes: Double }
        struct Past: Decodable, Sendable {
            let activityType: String; let start: String; let minutes: Double; let effort: Double?; let avgHeartRate: Int?
        }
        struct Expect: Decodable, Sendable { let effort: Double; let word: Intensity.Word; let basedOn: Int; let eased: Bool }
        let name: String
        let planned: Planned
        let eased: Bool
        let workouts: [Past]
        let expect: Expect?
        var testDescription: String { name }
    }

    static let url = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().appending(path: "contract/fixtures/intensity.json")

    static let file: File = {
        let data = (try? Data(contentsOf: url)) ?? Data()
        return (try? JSONDecoder().decode(File.self, from: data)) ?? File(now: "", cases: [])
    }()

    static func date(_ text: String) throws -> Date { try #require(ISO8601DateFormatter().date(from: text)) }

    @Test func theFixturesLoad() {
        #expect(Self.file.cases.count >= 13)
    }

    @Test(arguments: file.cases)
    func theSharedCases(_ fixture: Case) throws {
        let workouts = try fixture.workouts.enumerated().map { i, w in
            let start = try Self.date(w.start)
            return Workout(id: "w\(i)", activityType: w.activityType, start: start, end: start.addingTimeInterval(w.minutes * 60),
                           effort: w.effort, avgHeartRate: w.avgHeartRate, source: .mock)
        }
        let got = Intensity.guess(workouts: workouts, activityType: fixture.planned.activityType,
                                  minutes: fixture.planned.minutes, now: try Self.date(Self.file.now), eased: fixture.eased)
        #expect(got?.effort == fixture.expect?.effort)
        #expect(got?.word == fixture.expect?.word)
        #expect(got?.basedOn == fixture.expect?.basedOn)
        #expect(got?.eased == fixture.expect?.eased)
    }

    // MARK: The words

    @Test func theRowSaysLikelyAndEasedDaysSayBoth() {
        #expect(Intensity(effort: 5, word: .moderate, basedOn: 6, eased: false).rowPhrase == "likely moderate")
        #expect(Intensity(effort: 7, word: .hard, basedOn: 6, eased: true).rowPhrase == "usually hard, kept easy")
        #expect(Intensity(effort: 3, word: .easy, basedOn: 6, eased: true).rowPhrase == "likely easy")
    }

    @Test func theSentenceHasACueAndNoNumber() {
        let moderate = Intensity(effort: 5, word: .moderate, basedOn: 6, eased: false).sentence(activityType: "Running")
        #expect(moderate == "Likely moderate, like your last 6 runs of about this length. You could talk in short phrases.")
        let allRuns = Intensity(effort: 5, word: .moderate, basedOn: 4, eased: false, nearLength: false).sentence(activityType: "Running")
        #expect(allRuns == "Likely moderate, like your last 4 runs. You could talk in short phrases.")
        let eased = Intensity(effort: 7, word: .hard, basedOn: 6, eased: true).sentence(activityType: "Running")
        #expect(eased == "Usually hard, kept easy this time. You could talk in full sentences.")
        #expect(!moderate.contains("5") && !eased.contains("7"))
        #expect(Intensity.cue(.hard) == "You could say only a few words at a time.")
    }

    @Test func theAppleBandsNameEachEffort() {
        #expect(Intensity.word(for: 3) == .easy)
        #expect(Intensity.word(for: 3.5) == .moderate)
        #expect(Intensity.word(for: 4) == .moderate)
        #expect(Intensity.word(for: 6.5) == .moderate)
        #expect(Intensity.word(for: 7) == .hard)
        #expect([Intensity.Word.easy, .moderate, .hard].map(\.effort) == [3, 5, 7])
    }

    @Test func theFeltLineComparesTheRatingWithTheGuess() {
        #expect(Intensity.felt(.hard, against: .moderate, activityType: "Running", weekday: "Thursday")
                == "Harder than your usual Thursday run.")
        #expect(Intensity.felt(.easy, against: .moderate, activityType: "Walking", weekday: "Monday")
                == "Easier than your usual Monday walk.")
        #expect(Intensity.felt(.moderate, against: .moderate, activityType: "Running", weekday: "Thursday") == "About as expected.")
    }

    @Test func theGuessIgnoresWorkoutsAfterNow() throws {
        let now = try Self.date("2026-11-23T09:00:00-08:00")
        let later = (0..<3).map { i in
            Workout(id: "l\(i)", activityType: "Running", start: now.addingTimeInterval(Double(i + 1) * 3600),
                    end: now.addingTimeInterval(Double(i + 1) * 3600 + 2700), effort: 5, avgHeartRate: nil, source: .mock)
        }
        #expect(Intensity.guess(workouts: later, activityType: "Running", minutes: 45, now: now, eased: false) == nil)
    }
}
