import XCTest
@testable import Etudes

/// C-212: "0m · 1 sessions" for a session that lasted forty seconds.
final class StatsWordingTests: XCTestCase {
    func testAPositiveDurationUnderAMinuteIsNotZero() {
        XCTAssertEqual(StatsHelper.formatDuration(0), "0m")
        XCTAssertEqual(StatsHelper.formatDuration(1), "<1m")
        XCTAssertEqual(StatsHelper.formatDuration(59), "<1m")
        XCTAssertNotEqual(StatsHelper.formatDuration(60), "<1m")
        XCTAssertNil(StatsHelper.underOneMinute(0))
        XCTAssertNil(StatsHelper.underOneMinute(60))
        XCTAssertNil(StatsHelper.underOneMinute(-5))
    }

    func testOneIsSingular() {
        XCTAssertEqual(StatsHelper.sessionCountText(0), "0 sessions")
        XCTAssertEqual(StatsHelper.sessionCountText(1), "1 session")
        XCTAssertEqual(StatsHelper.sessionCountText(2), "2 sessions")
        XCTAssertEqual(StatsHelper.dayCountText(0), "0 days")
        XCTAssertEqual(StatsHelper.dayCountText(1), "1 day")
        XCTAssertEqual(StatsHelper.dayCountText(12), "12 days")
    }
}

/// C-221: Done on an untouched duration picker dropped the seconds.
final class DurationPickerResultTests: XCTestCase {
    func testUnchangedWheelsKeepTheStoredDuration() {
        XCTAssertEqual(DurationPickerResult.seconds(original: 42, hours: 0, minutes: 0), 42)
        XCTAssertEqual(DurationPickerResult.seconds(original: 3_725, hours: 1, minutes: 2), 3_725)
        XCTAssertEqual(DurationPickerResult.seconds(original: 0, hours: 0, minutes: 0), 0)
    }

    func testAChosenDurationIsWholeMinutes() {
        XCTAssertEqual(DurationPickerResult.seconds(original: 42, hours: 0, minutes: 5), 300)
        XCTAssertEqual(DurationPickerResult.seconds(original: 3_725, hours: 1, minutes: 3), 3_780)
        XCTAssertEqual(DurationPickerResult.seconds(original: 3_725, hours: 0, minutes: 0), 0, "set to zero on purpose")
    }

    func testBothPickersUseIt() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        for file in ["AddEditSessionView+Pickers.swift", "PostRecordDetailsView+Pickers.swift"] {
            let source = try String(contentsOf: root.appendingPathComponent("MOTIVO/\(file)"), encoding: .utf8)
            XCTAssertTrue(source.contains("DurationPickerResult.seconds(original: durationSeconds"), file)
            XCTAssertFalse(source.contains("(tempHours * 3600) + (tempMinutes * 60)"), file)
        }
    }
}

/// C-222: three Journal rows printed dates as en_GB whatever the device said.
final class JournalRowDateTests: XCTestCase {
    private let london = TimeZone(identifier: "Europe/London")!
    private var date: Date {
        var cal = Calendar(identifier: .gregorian); cal.timeZone = london
        return cal.date(from: DateComponents(year: 2026, month: 12, day: 12, hour: 22, minute: 1))!
    }

    func testBritishDevicesReadAsBefore() {
        let text = JournalRowDate.text(date, includesYear: true, locale: Locale(identifier: "en_GB"), timeZone: london)
        XCTAssertTrue(text.contains("12 Dec 2026"), text)
        XCTAssertTrue(text.contains("22:01"), text)
        let short = JournalRowDate.text(date, includesYear: false, locale: Locale(identifier: "en_GB"), timeZone: london)
        XCTAssertTrue(short.contains("12 Dec"), short)
        XCTAssertFalse(short.contains("2026"), short)
    }

    func testAmericanDevicesGetMonthFirstAndTwelveHourTime() {
        let text = JournalRowDate.text(date, includesYear: true, locale: Locale(identifier: "en_US"), timeZone: london)
        XCTAssertTrue(text.contains("Dec 12, 2026"), text)
        XCTAssertTrue(text.contains("10:01"), text)
        XCTAssertTrue(text.uppercased().contains("PM"), text)
    }

    func testGermanDevicesGetGermanMonthNames() {
        let text = JournalRowDate.text(date, includesYear: true, locale: Locale(identifier: "de_DE"), timeZone: london)
        XCTAssertTrue(text.contains("Dez"), text)
        XCTAssertTrue(text.contains("22:01"), text)
    }

    func testNoJournalRowForcesALocale() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        for file in ["ContentViewThoughtRow.swift", "ContentViewMonthThoughtRow.swift",
                     "ContentViewRemotePostRowTwin.swift", "ContentViewSessionRow.swift"] {
            let source = try String(contentsOf: root.appendingPathComponent("MOTIVO/\(file)"), encoding: .utf8)
            XCTAssertFalse(source.contains("Locale(identifier:"), file)
        }
    }
}

/// C-223: filter labels were about 2.8:1 against the card.
final class FilterLabelContrastTests: XCTestCase {
    /// WCAG contrast of black at `opacity` over the light card surface
    /// (0.99, 0.99, 0.97), the supported appearance.
    private func ratio(opacity: Double) -> Double {
        func linear(_ c: Double) -> Double { c <= 0.03928 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4) }
        func luminance(_ rgb: (Double, Double, Double)) -> Double {
            0.2126 * linear(rgb.0) + 0.7152 * linear(rgb.1) + 0.0722 * linear(rgb.2)
        }
        let card = (0.99, 0.99, 0.97)
        let text = (card.0 * (1 - opacity), card.1 * (1 - opacity), card.2 * (1 - opacity))
        return (luminance(card) + 0.05) / (luminance(text) + 0.05)
    }

    func testLabelsMeetBodyTextContrast() {
        XCTAssertLessThan(ratio(opacity: 0.55 * 0.72), 3.0, "what it was")
        XCTAssertGreaterThanOrEqual(ratio(opacity: FilterLabelContrast.standard), 4.5)
        XCTAssertGreaterThanOrEqual(ratio(opacity: FilterLabelContrast.increased), 7.0)
        XCTAssertEqual(FilterLabelContrast.opacity(.increased), FilterLabelContrast.increased)
        XCTAssertEqual(FilterLabelContrast.opacity(.standard), FilterLabelContrast.standard)
    }
}
