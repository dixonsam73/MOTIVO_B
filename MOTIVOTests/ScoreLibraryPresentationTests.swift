import XCTest
@testable import Etudes

final class ScoreLibraryPresentationTests: XCTestCase {
    private let current = ScoreLibraryItem(title: "Studies", fileName: "a.pdf", pageCount: 48, lastViewedPage: 7)
    private let favourite = ScoreLibraryItem(title: "Suite", fileName: "b.pdf", pageCount: 6, isFavourite: true)
    private let sameTitle = ScoreLibraryItem(title: "Studies", fileName: "c.pdf", pageCount: 12)

    func testBrowseFeaturesOnlyTheOpenCopyAndKeepsStoreOrder() {
        let library = ScoreLibraryPresentation(mode: .browse, query: "  ", active: current,
                                               matches: [favourite, current, sameTitle])
        XCTAssertEqual(library.current, current)
        XCTAssertEqual(library.heading, "More scores")
        XCTAssertEqual(library.rows, [favourite, sameTitle])
        XCTAssertEqual(ScoreLibraryPresentation.position(current), "Page 7 of 48")
    }

    func testNoEmptyLibraryUnderTheOnlyOpenScoreAndCloseRestoresItsRow() {
        let open = ScoreLibraryPresentation(mode: .browse, query: "", active: current, matches: [current])
        XCTAssertNil(open.heading)
        XCTAssertTrue(open.rows.isEmpty)
        let closed = ScoreLibraryPresentation(mode: .browse, query: "", active: nil, matches: [current])
        XCTAssertEqual(closed.heading, "Library")
        XCTAssertEqual(closed.rows, [current])
    }

    func testSearchingShowsExactlyTheMatchesIncludingAnOpenScore() {
        let matching = ScoreLibraryPresentation(mode: .browse, query: "stud", active: current,
                                                matches: [current, sameTitle])
        XCTAssertNil(matching.current)
        XCTAssertEqual(matching.heading, "Search results")
        XCTAssertEqual(matching.rows, [current, sameTitle])
        let empty = ScoreLibraryPresentation(mode: .browse, query: "other", active: current, matches: [])
        XCTAssertNil(empty.current)
        XCTAssertTrue(empty.searching)
        XCTAssertTrue(empty.rows.isEmpty)
    }

    func testAttachAlwaysIncludesTheOpenScoreWhenItMatches() {
        for query in ["", "stud"] {
            let picker = ScoreLibraryPresentation(mode: .attach, query: query, active: current, matches: [current])
            XCTAssertNil(picker.current)
            XCTAssertEqual(picker.rows, [current])
        }
    }

    func testMissingAndOutOfBoundsPositionsAreDisplayedWithinTheScore() {
        var score = sameTitle
        XCTAssertEqual(ScoreLibraryPresentation.position(score), "Page 1 of 12")
        score.lastViewedPage = 17
        XCTAssertEqual(ScoreLibraryPresentation.position(score), "Page 12 of 12")
        XCTAssertEqual(score.lastViewedPage, 17)
    }
}
