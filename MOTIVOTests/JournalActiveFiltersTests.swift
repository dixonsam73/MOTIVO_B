//
//  JournalActiveFiltersTests.swift
//  MOTIVOTests
//
//  C-233, C-240: the journal's search field is always in view, with one
//  pill under it for each detailed filter in force and a single "Clear
//  filters". The pills and their layout are tested here; what a pill and
//  Clear filters reset is checked against the source, since it lives in a
//  view.
//

import XCTest
@testable import Etudes

final class JournalActiveFiltersTests: XCTestCase {

    private func labels(instrument: String? = nil, activity: String? = nil, thread: String? = nil,
                        ensemble: String? = nil, content: ContentFilter = .all,
                        favourites: Bool = false, person: Bool = false) -> [String] {
        JournalActiveFilters.pills(instrument: instrument, activity: activity, thread: thread, ensemble: ensemble,
                                   content: content, favourites: favourites, person: person).map(\.label)
    }

    func testNothingSetIsNoLine() {
        XCTAssertTrue(labels().isEmpty)
        XCTAssertTrue(labels(instrument: "  ", thread: "").isEmpty)
    }

    func testEachPillKnowsWhichFilterItRemoves() {
        let pills = JournalActiveFilters.pills(instrument: nil, activity: "Practice", thread: "Bach", ensemble: nil,
                                               content: .sessions, favourites: false, person: false)
        XCTAssertEqual(pills.map(\.kind), [.activity, .thread, .content])
        XCTAssertEqual(pills.map(\.label), ["Practice", "Bach", "Sessions"])
        XCTAssertEqual(JournalActiveFilters.removeLabel(pills[1]), "Remove Bach filter")
    }

    func testClearFiltersAppearsFromTwoPills() {
        XCTAssertFalse(JournalActiveFilters.showsClearAll(pillCount: 1))
        XCTAssertTrue(JournalActiveFilters.showsClearAll(pillCount: 2))
    }

    /// A pill's × resets its own filter and no other.
    func testEachPillRemovesOnlyItsOwnFilter() throws {
        let text = try source("ContentView.swift")
        let start = try XCTUnwrap(text.range(of: "private func removeDetailedFilter(_ kind: JournalActiveFilters.Kind) {"))
        let rest = text[start.upperBound...]
        let body = String(rest[..<(try XCTUnwrap(rest.range(of: "\n    }\n"))).lowerBound])
        let expected = ["case .instrument: selectedInstrument = nil", "case .activity: selectedActivity = .any",
                        "case .thread: selectedThread = nil", "case .ensemble: selectedEnsembleID = nil",
                        "case .content: selectedContentFilter = .all", "case .favourites: savedOnly = false",
                        "case .person: activeUserFilterUserID = nil"]
        for line in expected { XCTAssertTrue(body.contains(line), line) }
        XCTAssertEqual(body.components(separatedBy: " = ").count - 1, expected.count)
        XCTAssertFalse(body.contains("searchText"))
    }

    // MARK: Wrapping

    private func place(_ widths: [CGFloat], width: CGFloat, trailing: Bool = false) -> [PillFlowLayout.Placement] {
        PillFlowLayout.place(sizes: widths.map { CGSize(width: $0, height: 30) }, width: width, spacing: 8, lastIsTrailing: trailing)
    }

    func testPillsWrapOntoANewLineWhenTheyDoNotFit() {
        let p = place([100, 100, 100], width: 250)
        XCTAssertEqual(p.map(\.x), [0, 108, 0])
        XCTAssertEqual(p.map(\.y), [0, 0, 38])
    }

    func testClearFiltersSitsAtTheRightOfTheLastLine() {
        let p = place([100, 80], width: 300, trailing: true)
        XCTAssertEqual(p[1].x, 220)
        XCTAssertEqual(p[1].y, 0)
        // No room beside the pills: its own line, still at the right.
        let q = place([100, 100, 80], width: 250, trailing: true)
        XCTAssertEqual(q[2].x, 170)
        XCTAssertEqual(q[2].y, 38)
    }

    /// A pill wider than the card is given the card's width, so its text
    /// wraps inside the pill and is not cut off.
    func testAPillWiderThanTheLineIsHeldToTheLine() {
        let p = place([400, 60], width: 250)
        XCTAssertEqual(p[0].width, 250)
        XCTAssertEqual(p[1].y, 38)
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
        let pills = try source("JournalActiveFilters.swift")
        XCTAssertEqual((view + pills).components(separatedBy: "Button(\"Clear filters\")").count - 1, 1)
        // The old joined line is gone: the pills are the only summary.
        XCTAssertFalse(view.contains("activeFilterLabels"))
        XCTAssertEqual(view.components(separatedBy: "JournalFilterPills(").count - 1, 1)
        XCTAssertEqual(view.components(separatedBy: "FilterCardSearchField(").count - 1, 1)
        // The filter rows no longer hold a search field of their own.
        XCTAssertFalse(try source("ContentViewFilterBar.swift").contains("FilterCardSearchField("))
    }
}
