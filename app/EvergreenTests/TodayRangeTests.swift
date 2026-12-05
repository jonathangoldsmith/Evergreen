import Foundation
import Testing
@testable import Evergreen

/// Today's range (TODOS item 3) on Apple Fitness's training load: effort ×
/// minutes, 7 days against 28. The ceiling, the floor, the effort word,
/// readiness, how hard the person rated their week, and the new in-range day.
@MainActor
struct TodayRangeTests {
    static let calendar = Fixture.calendar
    static let today = Fixture.storyDay

    /// A 50-minute workout every day for `days` days before today. The last 6
    /// days can carry their own effort.
    static func history(days: Int = 28, effort: Double = 5, lastSixEffort: Double? = nil) -> [Workout] {
        (1...days).map { back in
            let start = Fixture.at(7, dayOffset: -back)
            return Workout(id: "w\(back)", activityType: "Running", start: start, end: start.addingTimeInterval(50 * 60),
                           effort: back <= 6 ? (lastSixEffort ?? effort) : effort, avgHeartRate: nil, source: .health)
        }
    }

    static func range(_ workouts: [Workout], planned: Bool = true, plannedMinutes: Double? = nil,
                      bodyOff: Bool = false) -> TodayRange? {
        TodayRange.make(workouts: workouts, on: Fixture.at(7), planned: planned, plannedMinutes: plannedMinutes,
                        bodyOff: bodyOff, calendar: calendar)
    }

    // MARK: Load

    @Test func loadIsEffortTimesMinutesSevenDaysAgainstTwentyEight() {
        // 28 days at effort 5; the last 7 at effort 7: (7×50×7/7) / (21×250 + 7×350)/28 = 350 / 275.
        var workouts = Self.history(effort: 5)
        for i in workouts.indices where workouts[i].start >= Fixture.at(0, dayOffset: -7) { workouts[i].effort = 7 }
        let insights = TrainingInsights(workouts: workouts, storyDay: Self.today, calendar: Self.calendar)
        #expect(abs(insights.loadChange - (350.0 / 275.0 - 1)) < 0.0001)
        #expect(insights.weekMinutes == 350)
    }

    @Test func theEffortIsTheRatingThenHeartRateThenModerate() {
        let start = Fixture.at(7, dayOffset: -1)
        func workout(_ effort: Double?, _ rate: Int?) -> Workout {
            Workout(id: "x", activityType: "Running", start: start, end: start.addingTimeInterval(60 * 10),
                    effort: effort, avgHeartRate: rate, source: .health)
        }
        #expect(TrainingInsights.load(workout(8, 120)) == 80)
        #expect(TrainingInsights.load(workout(nil, 165)) == 70)
        #expect(TrainingInsights.load(workout(nil, 120)) == 30)
        #expect(TrainingInsights.load(workout(nil, nil)) == 50)
    }

    // MARK: The range

    @Test func aSteadyWeek() throws {
        // Usual week 1750; last 6 days 1500; room 1.3×1750 − 1500 = 775 load = 155 min at effort 5.
        let range = try #require(Self.range(Self.history()))
        #expect(range.floor == 10)
        #expect(range.ceiling == 155)
        #expect(range.effort == .usual)
        // The line aims at the usual 50-minute session, not the whole week's room.
        #expect(range.target == 40...50)
        #expect(range.line == "Today: 40–50 min, your usual effort.")
        #expect(range.reason == "Your 7-day training load is right at your 28-day load.")
    }

    @Test func aHardRatedWeekLeavesFewerMinutesThanAnEasyOne() throws {
        let hard = try #require(Self.range(Self.history(lastSixEffort: 8)))
        let easy = try #require(Self.range(Self.history(lastSixEffort: 3)))
        #expect(hard.ceiling < easy.ceiling)
        #expect(hard.effort == .easy)
        #expect(hard.reason.hasPrefix("Your 7-day training load is "))
        #expect(hard.reason.hasSuffix("% above your 28-day load."))
        #expect(easy.effort == .any)
    }

    @Test func readinessOffLowersTheCeilingAndAsksForEasy() throws {
        let range = try #require(Self.range(Self.history(), bodyOff: true))
        // 775 × 0.8 = 620 load = 124 min, down to 120.
        #expect(range.ceiling == 120)
        #expect(range.effort == .easy)
    }

    @Test func aRestDayHasNoFloor() throws {
        let range = try #require(Self.range(Self.history(), planned: false))
        #expect(range.line == "Today: up to 50 min, your usual effort.")
    }

    @Test func itAimsAtTodaysPlannedWorkout() throws {
        let range = try #require(Self.range(Self.history(), plannedMinutes: 100))
        #expect(range.line == "Today: 75–100 min, your usual effort.")
        #expect(range.ceiling == 155)
    }

    @Test func aPlannedWorkoutPastTheRoomIsTrimmedToIt() throws {
        let range = try #require(Self.range(Self.history(), plannedMinutes: 200))
        #expect(range.target == 115...155)
    }

    @Test func readinessOffTrimsTheTargetToo() throws {
        // 60 planned × 0.8 = 48, down to 45.
        let range = try #require(Self.range(Self.history(), plannedMinutes: 60, bodyOff: true))
        #expect(range.line == "Today: 35–45 min, easy effort.")
    }

    @Test func aShortPlannedWalkKeepsTheFloor() throws {
        let range = try #require(Self.range(Self.history(), plannedMinutes: 15))
        #expect(range.line == "Today: 10–15 min, your usual effort.")
    }

    @Test func aWeekAlreadyOverLeavesTheFloor() throws {
        // The last 6 days at effort 10: no room left, but a planned day keeps its 10 minutes.
        let range = try #require(Self.range(Self.history(lastSixEffort: 10)))
        #expect(range.ceiling == 10)
        #expect(range.line == "Today: 10 min, easy effort.")
    }

    @Test func twoWeeksOfHistoryArentReadAsTwoWeeksOfRest() throws {
        // 15 days at 50 min a day: the usual week is 7 of those days (1750), not
        // the 15 days spread over 28 (938), so the room matches a steady month's.
        let range = try #require(Self.range(Self.history(days: 15)))
        #expect(range.ceiling == 155)
        #expect(range.reason == "Your 7-day training load is right at your 28-day load.")
        let insights = TrainingInsights(workouts: Self.history(days: 15), storyDay: Self.today, calendar: Self.calendar)
        #expect(insights.monthDays == 15 && insights.usualWeekLoad == 1750)
    }

    @Test func theRoomIsLoadAndNeverUnderTheFloor() throws {
        let steady = try #require(Self.range(Self.history()))
        #expect(abs(steady.room - 775) < 0.001)
        let over = try #require(Self.range(Self.history(lastSixEffort: 10)))
        #expect(over.ceiling == 10 && over.room > 0)
    }

    @Test func underTwoWeeksOfHistoryThereIsNoRange() {
        #expect(Self.range(Self.history(days: 10)) == nil)
        #expect(Self.range([]) == nil)
    }

    @Test func noSafetyWords() throws {
        let range = try #require(Self.range(Self.history(lastSixEffort: 8)))
        let flag = GuardrailFlag(kind: .load, planned: .minutes(100), suggested: .minutes(45), longest30: nil,
                                 keepEasy: false, injuryAdjusted: false)
        for text in [range.line, range.reason, GuardrailCopy.reason(flag)] {
            for banned in ["safe", "injur", "recover", "risk", "prevent"] {
                #expect(!text.lowercased().contains(banned), "\(banned) in \(text)")
            }
        }
        #expect(GuardrailCopy.reason(flag)
                == "100 min would put your 7-day training load more than 30% over your usual. 45 min keeps it in range.")
        #expect(AnalyticsEvent.flagShown(.load).properties == ["kind": "load"])
    }

    // MARK: On Today

    static func model() throws -> AppModel {
        let model = try NotifierActionTests.model()
        model.setClockMinutes(7 * 60)
        return model
    }

    @Test func jordanHasARangeToday() throws {
        let model = try Self.model()
        let range = try #require(model.todayRange)
        #expect(range.ceiling >= range.floor)
        #expect(range.line.hasPrefix("Today: "))
        // A target for the day, not the week's whole room (it read "10–120 min").
        #expect(range.target.upperBound <= range.ceiling)
        #expect(range.target.upperBound - range.target.lowerBound <= range.target.upperBound / 4 + 5)
    }

    @Test func aRunTodayLongerThanTheRoomIsFlagged() throws {
        let model = try Self.model()
        let range = try #require(model.todayRange)
        let start = model.calendar.date(bySettingHour: 18, minute: 0, second: 0, of: model.storyDay)!
        let minutes = Double(range.ceiling) * 2 + 60
        let run = PlannedRun(key: "runna|load", title: "Big day", calendarTitle: "Runna", start: start,
                             end: start.addingTimeInterval(minutes * 60), size: .minutes(minutes),
                             isHard: false, isAllDay: false)
        model.trainingRuns = [run]
        let flag = try #require(model.flag(for: run))
        #expect(flag.kind == .load || flag.kind == .spike)
        #expect(flag.suggested.value <= Double(max(range.ceiling, 20)))
    }

    @Test func anEasyLongRunPastTheMinutesStaysInRange() throws {
        // Judged by load: minutes past the ceiling at an easy effort use less of the week.
        let model = try Self.model()
        let range = try #require(model.todayRange)
        let start = model.calendar.date(bySettingHour: 6, minute: 0, second: 0, of: model.storyDay)!
        let minutes = Double(range.ceiling) + 20
        let effort = range.room / minutes * 0.9
        model.logWorkout(Workout(id: "easy-long", activityType: "Running", start: start,
                                 end: start.addingTimeInterval(minutes * 60), effort: effort, avgHeartRate: nil, source: .demo))
        #expect(!model.wentOverRange(on: model.now))
    }

    @Test func jordansFirstWeeksWithARangeStayInRange() throws {
        // Before the fix, days 14–18 of the mock history read as over a range of 0.
        let model = try Self.model()
        let today = model.calendar.startOfDay(for: model.now)
        for back in 0..<28 {
            let day = model.calendar.date(byAdding: .day, value: -back, to: today)!
            #expect(!model.wentOverRange(on: day), "\(day)")
        }
    }

    @Test func goingOverTheCeilingIsOutOfRange() throws {
        let model = try Self.model()
        let today = model.now
        #expect(!model.wentOverRange(on: today))
        let start = model.calendar.date(bySettingHour: 6, minute: 0, second: 0, of: model.storyDay)!
        model.logWorkout(Workout(id: "huge", activityType: "Running", start: start, end: start.addingTimeInterval(400 * 60),
                                 effort: 9, avgHeartRate: nil, source: .demo))
        #expect(model.wentOverRange(on: today))
        let week = PainWeek.monday(of: today, calendar: model.calendar)
        let report = model.rangeReport(for: week)
        #expect(report.daysInRange < report.daysCounted)
    }
}
