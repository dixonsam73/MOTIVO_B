//
//  JournalEmptyResultTests.swift
//  MOTIVOTests
//
//  C-230: the empty-result line names the content asked for and what
//  narrowed it. The old line said "sessions" and "filters" in every case.
//

import XCTest
@testable import Etudes

final class JournalEmptyResultTests: XCTestCase {

    private func line(_ content: ContentFilter, _ scope: FeedScope = .mine, search: Bool, filters: Bool) -> String {
        JournalEmptyResult.message(content: content, scope: scope, hasSearch: search, hasFilters: filters)
    }

    func testSearchAloneSaysSearch() {
        XCTAssertEqual(line(.all, search: true, filters: false), "No entries match your search.")
        XCTAssertEqual(line(.thoughts, search: true, filters: false), "No Thoughts match your search.")
    }

    func testFiltersAloneSayFilters() {
        XCTAssertEqual(line(.sessions, search: false, filters: true), "No sessions match your filters.")
        XCTAssertEqual(line(.all, search: false, filters: true), "No entries match your filters.")
    }

    func testBothSayBoth() {
        XCTAssertEqual(line(.thoughts, search: true, filters: true), "No Thoughts match your search and filters.")
    }

    func testContentChoiceAloneIsNotCalledAFilter() {
        XCTAssertEqual(line(.thoughts, search: false, filters: false), "No Thoughts yet.")
        XCTAssertEqual(line(.sessions, search: false, filters: false), "No sessions yet.")
    }

    /// Thoughts can be in view whenever Content is All, so "sessions" is
    /// used only when Sessions is the choice.
    func testOnlyTheSessionsChoiceSaysSessions() {
        for content in ContentFilter.allCases where content != .sessions {
            for scope in FeedScope.allCases {
                for search in [true, false] {
                    for filters in [true, false] {
                        XCTAssertFalse(line(content, scope, search: search, filters: filters).contains("sessions"))
                    }
                }
            }
        }
    }

    func testFeedCallsMixedContentPosts() {
        XCTAssertEqual(line(.all, .all, search: false, filters: true), "No posts match your filters.")
    }

    func testTheOldFixedLineIsGone() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let source = try String(contentsOf: root.appendingPathComponent("MOTIVO/ContentView.swift"), encoding: .utf8)
        XCTAssertFalse(source.contains("\"No sessions match your filters.\""))
    }
}
