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
