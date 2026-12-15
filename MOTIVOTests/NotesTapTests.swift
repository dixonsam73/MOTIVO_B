//
//  NotesTapTests.swift
//  MOTIVOTests
//
//  C-255 — a tap inside Notes places the cursor and keeps the keyboard; a tap
//  anywhere else on the editor's page still puts it away.
//

import XCTest
@testable import Etudes

final class NotesTapTests: XCTestCase {

    private let notes = CGRect(x: 30, y: 200, width: 340, height: 600)

    func testATapInsideNotesKeepsTheKeyboard() {
        XCTAssertFalse(NotesTap.dismissesKeyboard(at: CGPoint(x: 100, y: 500), notesFrame: notes))
        XCTAssertFalse(NotesTap.dismissesKeyboard(at: CGPoint(x: 30, y: 200), notesFrame: notes), "its first point")
        XCTAssertFalse(NotesTap.dismissesKeyboard(at: CGPoint(x: 360, y: 790), notesFrame: notes), "blank space after the text")
    }

    func testATapOutsideNotesPutsTheKeyboardAway() {
        XCTAssertTrue(NotesTap.dismissesKeyboard(at: CGPoint(x: 100, y: 150), notesFrame: notes), "above")
        XCTAssertTrue(NotesTap.dismissesKeyboard(at: CGPoint(x: 100, y: 820), notesFrame: notes), "below")
        XCTAssertTrue(NotesTap.dismissesKeyboard(at: CGPoint(x: 10, y: 500), notesFrame: notes), "beside")
    }

    func testAnUnknownPositionBehavesAsBefore() {
        XCTAssertTrue(NotesTap.dismissesKeyboard(at: CGPoint(x: 100, y: 500), notesFrame: .null))
        XCTAssertTrue(NotesTap.dismissesKeyboard(at: CGPoint(x: 100, y: 500), notesFrame: .zero))
        XCTAssertTrue(NotesTap.dismissesKeyboard(at: CGPoint(x: 100, y: 500), notesFrame: NotesTap.Frame().rect))
    }

    func testTheEditorAsksBeforeTakingNotesFocusAway() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let editor = try String(contentsOf: root.appendingPathComponent("MOTIVO/AddEditSessionView.swift"), encoding: .utf8)
        // The page's tap is the only place that takes focus from Notes, and
        // it asks first. Both measure in the same (global) space.
        XCTAssertEqual(editor.components(separatedBy: "isNotesFocused = false").count - 1, 1)
        XCTAssertTrue(editor.contains("""
                if NotesTap.dismissesKeyboard(at: tap.location, notesFrame: notesFrame.rect) {
                    isNotesFocused = false
                }
"""))
        XCTAssertTrue(editor.contains("SpatialTapGesture(coordinateSpace: .global)"))
        XCTAssertTrue(editor.contains("onGeometryChange(for: CGRect.self) { $0.frame(in: .global) }"))
        // The description field is still left on any tap.
        XCTAssertTrue(editor.contains("isActivityDetailFocused = false\n                if NotesTap"))
    }
}
