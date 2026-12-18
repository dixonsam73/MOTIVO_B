import XCTest
import CoreData
@testable import Etudes

@MainActor
final class InsightHistoryTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/London")!
        return calendar
    }

    private func date(_ y: Int, _ m: Int, _ d: Int, _ hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d, hour: hour))!
    }

    func testMondayWeekCountsDistinctLocalDaysAndExcludesBothNeighbours() throws {
        let dates = [date(2026, 3, 22), date(2026, 3, 23, 0), date(2026, 3, 29, 0),
                     date(2026, 3, 29, 23), date(2026, 3, 30, 0)]
        let history = try XCTUnwrap(InsightHistory(samples: dates.map { .init(date: $0, seconds: 30) },
                                                  range: .week, now: dates[3], calendar: calendar))
        let timeline = history.summary
        XCTAssertEqual(timeline.days, 2)
        XCTAssertEqual(timeline.sessions, 3)
        XCTAssertEqual(timeline.periods.map(\.seconds), [30, 0, 0, 0, 0, 0, 60])
        XCTAssertEqual(timeline.periods[1].detail, "No sessions")
        XCTAssertEqual(timeline.periods[6].detail, "1m · 2 sessions")
    }

    func testLeapMonthFutureDatesAndEmptyRange() throws {
        let now = date(2024, 2, 27)
        XCTAssertNil(InsightHistory(samples: [], range: .month, now: now, calendar: calendar))
        let sample = InsightSample(date: now, seconds: 8)
        let timeline = try XCTUnwrap(InsightHistory(samples: [sample], range: .month, now: now, calendar: calendar)?.summary)
        XCTAssertEqual(timeline.periods.count, 29)
        XCTAssertEqual(timeline.periods[26].count, 1)
        XCTAssertEqual(timeline.periods[28].detail, "Upcoming")
    }

    func testAllTimeKeepsGapsAndUsesYearsForLongJournals() throws {
        let now = date(2026, 12, 18)
        let samples = [InsightSample(date: date(2025, 11, 19), seconds: 6), InsightSample(date: now, seconds: 75)]
        let total = try XCTUnwrap(InsightHistory(samples: samples, range: .total, now: now, calendar: calendar)?.summary)
        XCTAssertEqual(total.frequency, "Monthly")
        XCTAssertEqual(total.periods.count, 14)
        XCTAssertEqual(total.periods[0].seconds, 6)
        XCTAssertEqual(total.periods[13].seconds, 75)
        let long = try XCTUnwrap(InsightHistory(samples: samples, range: .total, now: date(2029, 3, 1), calendar: calendar)?.summary)
        XCTAssertEqual(long.frequency, "Yearly")
        XCTAssertEqual(long.periods.map(\.seconds), [6, 75, 0, 0, 0])
    }

    func testSelectedRowsUseTheSharedAxisAndSeparateALiteralOtherFromTheRemainder() throws {
        let now = date(2026, 12, 18)
        let samples = [
            InsightSample(date: date(2026, 2, 1), seconds: 70, activity: "Practice", thread: "Other", instrument: "Bass"),
            InsightSample(date: date(2026, 3, 1), seconds: 40, activity: "Practice", thread: "A", instrument: "Bass"),
            InsightSample(date: date(2026, 3, 1), seconds: 10, activity: "Writing", thread: "B", instrument: "Piano"),
            InsightSample(date: date(2026, 4, 1), seconds: 0, activity: "Practice", thread: "B", instrument: "Bass"),
            InsightSample(date: now, seconds: 12, activity: "Writing", instrument: "Piano")
        ]
        let history = try XCTUnwrap(InsightHistory(samples: samples, range: .year, now: now, calendar: calendar))
        var slices = [InsightTimeSlice(name: "Other", seconds: 70), InsightTimeSlice(name: "Other", seconds: 50, isRemainder: true)]
        history.addHistories(to: &slices, by: \.thread)
        XCTAssertEqual(slices[0].history?.periods[1].seconds, 70)
        let other = try XCTUnwrap(slices[1].history)
        XCTAssertEqual(other.days, 1)
        XCTAssertEqual(other.sessions, 2)
        XCTAssertEqual(other.periods[2].seconds, 50)
        XCTAssertEqual(other.periods.count, 12)
        XCTAssertEqual(other.periods.map(\.start), history.summary.periods.map(\.start))
        for (key, names) in [(\InsightSample.activity, ["Practice", "Writing"]), (\.instrument, ["Bass", "Piano"])] {
            var rows = [InsightTimeSlice(name: names[0], seconds: 110), InsightTimeSlice(name: names[1], seconds: 22)]
            history.addHistories(to: &rows, by: key)
            XCTAssertEqual(rows.map { $0.history?.sessions }, [2, 2])
            XCTAssertEqual(rows.map { $0.history?.periods[11].seconds }, [0, 12])
        }
    }

    func testFocusNeedsThreeInEveryBucketUsesDurationWeightsAndAvoidsFalseWinners() throws {
        var samples = [InsightSample]()
        for hour in [5, 12, 17] {
            for seconds in [900, 1800, 3600] {
                samples.append(.init(date: date(2026, 1, 2, hour), seconds: seconds, visualFocus: seconds == 3600 ? 9 : 2))
            }
        }
        let patterns = try XCTUnwrap(InsightFocusPatterns(samples: samples, calendar: calendar))
        XCTAssertEqual(patterns.lengths.map(\.count), [3, 3, 3])
        XCTAssertEqual(patterns.times.map(\.average), [6, 6, 6])
        XCTAssertEqual(InsightFocusPatterns.highest(in: patterns.lengths), 2)
        XCTAssertNil(InsightFocusPatterns.highest(in: patterns.times))
        samples.removeLast()
        samples.append(.init(date: date(2026, 1, 4, 18), seconds: 3600))
        samples.append(.init(date: date(2026, 1, 5, 18), seconds: 0, visualFocus: 9))
        XCTAssertNil(InsightFocusPatterns(samples: samples, calendar: calendar))
        samples.append(.init(date: date(2026, 1, 5, 4), seconds: 3600, visualFocus: 10))
        let final = try XCTUnwrap(InsightFocusPatterns(samples: samples, calendar: calendar))
        XCTAssertEqual(final.count, 9)
        XCTAssertEqual(InsightFocusPatterns.highest(in: final.times), 2)
    }
}
