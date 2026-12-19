//
//  CursorFollowerTests.swift
//  MOTIVOTests
//
//  C-253 — a Thought written from Home keeps its cursor in view wherever in
//  the text it is, not only when text is added at the end (C-251).
//
//  The scroll arithmetic runs here. That it is the cursor being followed, and
//  in both editors, is pinned on the source. The
//  visible result is `JournalNavigationTests.testLongThoughtKeepsLastLineAboveKeyboard`.
//

import XCTest
@testable import Etudes

final class CursorFollowerTests: XCTestCase {

    private func change(top: CGFloat, bottom: CGFloat) -> CGFloat {
        CursorFollower.scrollChange(cursorTop: top, cursorBottom: bottom,
                                    visibleTop: 100, visibleBottom: 500, margin: 12)
    }

    func testACursorInViewMovesNothing() {
        XCTAssertEqual(change(top: 200, bottom: 222), 0)
        XCTAssertEqual(change(top: 112, bottom: 134), 0, "exactly a margin below the top")
        XCTAssertEqual(change(top: 466, bottom: 488), 0, "exactly a margin above the keyboard")
    }

    func testACursorBehindTheKeyboardIsBroughtJustAboveIt() {
        // Two lines below the visible edge: scroll down by the overlap and the margin.
        XCTAssertEqual(change(top: 520, bottom: 542), 54)
        XCTAssertEqual(change(top: 470, bottom: 492), 4, "touching the margin counts")
    }

    func testACursorAboveTheVisibleAreaIsBroughtDown() {
        XCTAssertEqual(change(top: 40, bottom: 62), -72)
        XCTAssertEqual(change(top: 108, bottom: 130), -4)
    }

    func testLastListLineKeepsAddLineVisibleWhenThereIsRoom() {
        func change(actions: CGFloat?, height: CGFloat) -> CGFloat {
            CursorFollower.scrollChange(cursorTop: 470, cursorBottom: 492,
                                        visibleTop: 500 - height, visibleBottom: 500,
                                        actionsBottom: actions)
        }
        XCTAssertEqual(change(actions: 565, height: 160), 77)
        XCTAssertEqual(change(actions: 565, height: 119), 77, "The cursor and actions fit exactly")
        XCTAssertEqual(change(actions: 565, height: 118), 4, "The cursor takes priority")
        XCTAssertEqual(change(actions: nil, height: 160), 4, "An earlier item only follows its cursor")
    }

    func testTheSameRuleAppliesWhereverTheCursorIs() {
        // The rule knows nothing of the text or where in it the cursor sits,
        // so the middle of a long Thought is followed like its end.
        let source = try? String(contentsOf: root.appendingPathComponent("MOTIVO/CursorFollower.swift"), encoding: .utf8)
        XCTAssertEqual(source?.contains("caretRect(for: range.end)"), true, "the cursor, not the end of the text")
        XCTAssertEqual(source?.contains("hasPrefix"), false)
        XCTAssertEqual(source?.contains("animated: false"), true, "no scrolling animation")
    }

    func testCentreTheCardOnlyWhenItFitsBetweenTheSummaryAndTheKeyboard() {
        func change(_ top: CGFloat, _ height: CGFloat) -> CGFloat? {
            CursorFollower.centringChange(card: CGRect(x: 0, y: top, width: 360, height: height),
                                          visibleTop: 200, visibleBottom: 500)
        }
        XCTAssertEqual(change(400, 160), 130)
        XCTAssertEqual(change(180, 160), -90)
        XCTAssertEqual(change(270, 160), 0)
        XCTAssertNil(change(200, 301), "Follow the insertion point in a long note")
    }

    func testBothEditorsFollowTheCursorFromTheNotesCard() throws {
        for file in ["AddEditSessionView.swift", "PostRecordDetailsView.swift"] {
            let editor = try String(contentsOf: root.appendingPathComponent("MOTIVO/\(file)"), encoding: .utf8)
            XCTAssertEqual(editor.components(separatedBy: "CursorFollower()").count - 1, 1)
            XCTAssertTrue(editor.contains(".background { CursorFollower() }"))
            XCTAssertFalse(editor.contains("notesKeyboardInset"), "Do not subtract the keyboard twice")
            XCTAssertFalse(editor.contains("current.hasPrefix(previous)"))
        }
    }

    private var root: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    }
}
