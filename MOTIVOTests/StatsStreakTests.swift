import XCTest
@testable import Etudes

/// C-211: streaks were counted in London time for everyone.
final class StatsStreakTests: XCTestCase {
    private func calendar(_ zone: String) -> Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: zone)!
        return cal
    }

    private func date(_ cal: Calendar, _ y: Int, _ m: Int, _ d: Int, _ h: Int, _ min: Int = 0) -> Date {
        cal.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
    }

    func testAnEveningAndTheNextEveningInNewYorkAreTwoDays() {
        let ny = calendar("America/New_York")
        // 9 pm Monday and 6 pm Tuesday in New York are both Tuesday in London.
        let dates = [date(ny, 2026, 12, 7, 21), date(ny, 2026, 12, 8, 18)]
        let now = date(ny, 2026, 12, 8, 22)

        XCTAssertEqual(Stats.currentStreakDays(dates: dates, now: now, cal: ny), 2)
        XCTAssertEqual(Stats.bestStreakRange(dates: dates, cal: ny)?.days, 2)
        XCTAssertEqual(Stats.currentStreakDays(dates: dates, now: now, cal: calendar("Europe/London")), 1,
                       "the old London reading, to show the case separates the two")
    }

    func testAfterMidnightInTokyoIsANewDay() {
        let tokyo = calendar("Asia/Tokyo")
        // 11 pm and 00:30 the same night are two Tokyo days and one London day.
        let dates = [date(tokyo, 2026, 12, 7, 23), date(tokyo, 2026, 12, 8, 0, 30)]
        XCTAssertEqual(Stats.currentStreakDays(dates: dates, now: date(tokyo, 2026, 12, 8, 1), cal: tokyo), 2)
    }

    func testAStreakLastsThroughTheDayAfterAndEndsTheDayAfterThat() {
        let ny = calendar("America/New_York")
        let dates = [date(ny, 2026, 12, 6, 10), date(ny, 2026, 12, 7, 10)]
        XCTAssertEqual(Stats.currentStreakDays(dates: dates, now: date(ny, 2026, 12, 8, 23, 59), cal: ny), 2)
        XCTAssertEqual(Stats.currentStreakDays(dates: dates, now: date(ny, 2026, 12, 9, 0, 1), cal: ny), 0)
        XCTAssertEqual(Stats.currentStreakDays(dates: [], now: Date(), cal: ny), 0)
    }

    func testAStreakRunsAcrossTheClocksChanging() {
        // New York: forward on 14 March 2027, back on 7 November 2027.
        let ny = calendar("America/New_York")
        for (month, day) in [(3, 13), (11, 6)] {
            let dates = (0..<4).map { date(ny, 2027, month, day + $0, 8) }
            let best = Stats.bestStreakRange(dates: dates, cal: ny)
            XCTAssertEqual(best?.days, 4, "month \(month)")
            XCTAssertEqual(Stats.currentStreakDays(dates: dates, now: date(ny, 2027, month, day + 3, 20), cal: ny), 4)
            XCTAssertEqual(best.map { ny.component(.day, from: $0.end) }, day + 3)
        }
    }

    func testTheBestStreakIsTheLongestRunWithItsOwnDates() {
        let cal = calendar("Europe/Paris")
        let dates = [1, 2, 5, 6, 7, 9].map { date(cal, 2026, 6, $0, 12) }
        let best = Stats.bestStreakRange(dates: dates, cal: cal)
        XCTAssertEqual(best?.days, 3)
        XCTAssertEqual(best.map { cal.component(.day, from: $0.start) }, 5)
        XCTAssertEqual(best.map { cal.component(.day, from: $0.end) }, 7)
        XCTAssertNil(Stats.bestStreakRange(dates: [], cal: cal))
    }

    func testTheRangeIsWrittenInThePersonsDateOrder() {
        let cal = calendar("Europe/London")
        let now = date(cal, 2026, 12, 12, 12)
        let start = date(cal, 2026, 12, 3, 0), end = date(cal, 2026, 12, 12, 0)

        XCTAssertEqual(Stats.streakRangeText(start: start, end: end, now: now, cal: cal, locale: Locale(identifier: "en_GB")),
                       "3 Dec – 12 Dec")
        XCTAssertEqual(Stats.streakRangeText(start: start, end: end, now: now, cal: cal, locale: Locale(identifier: "en_US")),
                       "Dec 3 – Dec 12")
    }

    func testAOneDayStreakShowsOneDate() {
        let cal = calendar("Europe/London")
        let day = date(cal, 2026, 12, 12, 0)
        XCTAssertEqual(Stats.streakRangeText(start: day, end: day, now: day, cal: cal, locale: Locale(identifier: "en_GB")),
                       "12 Dec")
    }

    func testAnotherYearIsNamed() {
        let cal = calendar("Europe/London")
        let text = Stats.streakRangeText(
            start: date(cal, 2025, 12, 30, 0), end: date(cal, 2026, 1, 2, 0),
            now: date(cal, 2026, 12, 12, 12), cal: cal, locale: Locale(identifier: "en_GB"))
        XCTAssertEqual(text, "30 Dec 2025 – 2 Jan")
    }

    /// No statistic may pin a time zone or a country's date format.
    func testNoStatisticPinsLondon() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        for file in ["Stats.swift", "StatsHelper.swift", "MeView.swift"] {
            let source = try String(contentsOf: root.appendingPathComponent("MOTIVO/\(file)"), encoding: .utf8)
            XCTAssertFalse(source.contains("TimeZone(identifier:"), file)
        }
    }
}
