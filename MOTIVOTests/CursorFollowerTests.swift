//
//  CursorFollowerTests.swift
//  MOTIVOTests
//
//  C-253 — a Thought written from Home keeps its cursor in view wherever in
//  the text it is, not only when text is added at the end (C-251).
//
//  The scroll arithmetic runs here. That it is the cursor being followed, and
//  only in the editor opened by Write a thought, is pinned on the source; the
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

    func testTheSameRuleAppliesWhereverTheCursorIs() {
        // The rule knows nothing of the text or where in it the cursor sits,
        // so the middle of a long Thought is followed like its end.
        let source = try? String(contentsOf: root.appendingPathComponent("MOTIVO/CursorFollower.swift"), encoding: .utf8)
        XCTAssertEqual(source?.contains("caretRect(for: range.end)"), true, "the cursor, not the end of the text")
        XCTAssertEqual(source?.contains("hasPrefix"), false)
        XCTAssertEqual(source?.contains("animated: false"), true, "no scrolling animation")
    }

    func testOnlyAThoughtWrittenFromHomeIsFollowed() throws {
        let editor = try String(contentsOf: root.appendingPathComponent("MOTIVO/AddEditSessionView.swift"), encoding: .utf8)
        XCTAssertEqual(editor.components(separatedBy: "CursorFollower()").count - 1, 1)
        XCTAssertTrue(editor.contains("if writingFromHome { CursorFollower() }"))
        // The end-only following it replaces is gone.
        XCTAssertFalse(editor.contains("ScrollViewReader"))
        XCTAssertFalse(editor.contains("current.hasPrefix(previous)"))
    }

    private var root: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    }
}
