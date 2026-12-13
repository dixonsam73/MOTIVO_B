//
//  JournalActiveFiltersTests.swift
//  MOTIVOTests
//
//  C-233: the journal's search field is always in view, and one line names
//  the detailed filters in force with a single "Clear filters". The line's
//  text is tested here; what Clear filters resets and what it leaves alone
//  is checked against the source, since it lives in a view.
//

import XCTest
@testable import Etudes

final class JournalActiveFiltersTests: XCTestCase {

    private func labels(instrument: String? = nil, activity: String? = nil, thread: String? = nil,
                        ensemble: String? = nil, content: ContentFilter = .all,
                        favourites: Bool = false, person: Bool = false) -> [String] {
        JournalActiveFilters.labels(instrument: instrument, activity: activity, thread: thread, ensemble: ensemble,
                                    content: content, favourites: favourites, person: person)
    }

    func testNothingSetIsNoLine() {
        XCTAssertTrue(labels().isEmpty)
        XCTAssertTrue(labels(instrument: "  ", thread: "").isEmpty)
    }

    func testTheApprovedExample() {
        let line = labels(instrument: "Cello", content: .thoughts, favourites: true)
            .joined(separator: JournalActiveFilters.separator)
        XCTAssertEqual(line, "Cello · Thoughts · Favourites")
    }

    func testOrderFollowsTheRows() {
        XCTAssertEqual(
            labels(instrument: "Cello", activity: "Practice", thread: "Bach", ensemble: "Trio",
                   content: .sessions, favourites: true, person: true),
            ["Cello", "Practice", "Bach", "Trio", "Sessions", "Favourites", "One person"])
    }

    private func source(_ name: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent("MOTIVO/\(name)"), encoding: .utf8)
    }

    private func clearBody() throws -> String {
        let text = try source("ContentView.swift")
        let start = try XCTUnwrap(text.range(of: "private func clearDetailedFilters() {"))
        let rest = text[start.upperBound...]
        let end = try XCTUnwrap(rest.range(of: "\n    }\n"))
        return String(rest[..<end.lowerBound])
    }

    func testClearFiltersResetsEveryDetailedFilter() throws {
        let body = try clearBody()
        for line in ["selectedInstrument = nil", "selectedActivity = .any", "selectedThread = nil",
                     "selectedEnsembleID = nil", "selectedContentFilter = .all", "savedOnly = false",
                     "activeUserFilterUserID = nil"] {
            XCTAssertTrue(body.contains(line), line)
        }
    }

    /// The search has its own clear button, and Clear filters must not move
    /// the person between Journal and Feed.
    func testClearFiltersLeavesSearchAndTheJournalOrFeedChoice() throws {
        let body = try clearBody()
        XCTAssertFalse(body.contains("searchText"))
        XCTAssertFalse(body.contains("debouncedQuery"))
        XCTAssertFalse(body.contains("selectedScope"))
        XCTAssertFalse(body.contains("selectedJournalLens"))
    }

    func testOneClearFiltersControlAndTheSearchRowIsNotRepeated() throws {
        let view = try source("ContentView.swift")
        XCTAssertEqual(view.components(separatedBy: "Button(\"Clear filters\")").count - 1, 1)
        XCTAssertEqual(view.components(separatedBy: "FilterCardSearchField(").count - 1, 1)
        // The filter rows no longer hold a search field of their own.
        XCTAssertFalse(try source("ContentViewFilterBar.swift").contains("FilterCardSearchField("))
    }
}
