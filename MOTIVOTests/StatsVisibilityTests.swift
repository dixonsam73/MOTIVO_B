//
//  StatsVisibilityTests.swift
//  MOTIVOTests
//
//  C-234: "Show Streaks and Totals". On by default, so nothing changes for
//  anyone who never touches it. The surfaces are views, so that each one
//  reads the setting is checked against the source; how they look is a
//  screen check, recorded in the register row.
//

import XCTest
@testable import Etudes

final class StatsVisibilityTests: XCTestCase {

    func testOnByDefault() {
        XCTAssertTrue(StatsVisibility.defaultValue)
        let defaults = UserDefaults(suiteName: "StatsVisibilityTests-\(UUID().uuidString)")!
        XCTAssertNil(defaults.object(forKey: StatsVisibility.key))
    }

    func testHomeLineKeepsTheWayIntoInsights() {
        XCTAssertEqual(StatsVisibility.homeLine(showing: true, summary: "This week • 3h 20m"), "This week • 3h 20m")
        XCTAssertEqual(StatsVisibility.homeLine(showing: false, summary: "This week • 3h 20m"), "Insights")
    }

    private func source(_ name: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent("MOTIVO/\(name)"), encoding: .utf8)
    }

    func testEverySurfaceReadsTheOneSetting() throws {
        for file in ["ProfileView.swift", "PracticeTimerView.swift", "ContentView.swift", "ContentViewJournalYearMonthRow.swift"] {
            XCTAssertTrue(try source(file).contains("@AppStorage(StatsVisibility.key)"), file)
        }
    }

    func testJournalSurfacesAreGated() throws {
        let journal = try source("ContentView.swift")
        XCTAssertTrue(journal.contains("if !showStreaksAndTotals {"))
        XCTAssertTrue(journal.contains("if showStreaksAndTotals && (selectedScope == .all || searchText.isEmpty) {\n                    PracticeInsightCard(store: practiceInsightStore)"))
        let year = try source("ContentViewJournalYearMonthRow.swift")
        XCTAssertTrue(year.contains("showStreaksAndTotals && row.hasSessions && row.metadataText != nil"))
        XCTAssertTrue(year.contains("if row.hasSessions && showStreaksAndTotals {"))
    }

    /// Insights keeps everything, and the time on an entry is not a total.
    func testInsightsAndEntryRowsDoNotReadTheSetting() throws {
        for file in ["MeView.swift", "ContentViewSessionRow.swift", "SessionDetailView.swift", "ContentViewJournalArchiveRowContainer.swift"] {
            XCTAssertFalse(try source(file).contains("StatsVisibility"), file)
        }
    }
}
