//
//  StatsVisibilityTests.swift
//  MOTIVOTests
//
//  C-234: "Show Streaks and Totals". Off for new installations, preserving
//  the prior behaviour on upgrade. The surfaces are views, so that each one
//  reads the setting is checked against the source; how they look is a
//  screen check, recorded in the register row.
//

import XCTest
@testable import Etudes

final class StatsVisibilityTests: XCTestCase {

    func testFreshInstallationKeepsTotalsOffAfterFirstLaunch() {
        XCTAssertFalse(StatsVisibility.defaultValue)
        let suite = "StatsVisibilityTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        StatsVisibility.prepareForLaunch(in: defaults)
        XCTAssertEqual(defaults.object(forKey: StatsVisibility.key) as? Bool, false)
        defaults.set(true, forKey: "LegacyDefaultsPurge_V1_Completed")
        StatsVisibility.prepareForLaunch(in: defaults)
        XCTAssertFalse(defaults.bool(forKey: StatsVisibility.key))
    }

    func testUpgradeKeepsOldDefaultAndExplicitChoices() {
        let suite = "StatsVisibilityTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(true, forKey: "LegacyDefaultsPurge_V1_Completed")
        StatsVisibility.prepareForLaunch(in: defaults)
        XCTAssertTrue(defaults.bool(forKey: StatsVisibility.key))
        for choice in [false, true] {
            defaults.set(choice, forKey: StatsVisibility.key)
            StatsVisibility.prepareForLaunch(in: defaults)
            XCTAssertEqual(defaults.bool(forKey: StatsVisibility.key), choice)
        }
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

    func testJournalAndFeedWording() throws {
        let journal = try source("ContentView.swift")
        XCTAssertTrue(journal.contains(#"This week · \(duration)\(suffix)"#))
        XCTAssertEqual(StatsHelper.formatDuration(0), "0m")
        XCTAssertTrue(journal.contains(#"Text("Your journal is empty.").bold()"#))
        XCTAssertTrue(journal.contains(#"Text("Add a thought or log a session to get started.")"#))
        XCTAssertTrue(journal.contains(#"Text("Your feed is empty.").bold()"#))
        XCTAssertTrue(journal.contains(#"Text("Open People to find musicians to follow. Their shared posts will appear here.")"#))
    }

    func testJournalSurfacesAreGated() throws {
        let journal = try source("ContentView.swift")
        XCTAssertTrue(journal.contains("if showStreaksAndTotals {\n                Text(periodSummary)"))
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
