import XCTest
@testable import Etudes

/// C-217: the editor's Cancel discarded notes and new attachments without
/// asking.
final class EditorDraftFingerprintTests: XCTestCase {
    private func loaded() -> EditorDraftFingerprint {
        EditorDraftFingerprint(
            instrument: URL(string: "x-coredata://store/Instrument/p1"),
            timestamp: Date(timeIntervalSince1970: 1_800_000_000),
            durationSeconds: 1500, activity: 0, activityDetail: "Evening Practice",
            customActivityName: "", threadLabel: nil, isShared: false,
            notes: "", notesArePrivate: false, focus: nil,
            attachmentIDs: [], attachmentSizes: [], removedAttachmentIDs: [],
            scoreIDs: [], editedSketches: [:])
    }

    func testAnUntouchedEditorCancelsWithoutAsking() {
        XCTAssertFalse(EditorDraftFingerprint.shouldConfirmDiscard(baseline: loaded(), current: loaded()))
    }

    func testAnEditorThatNeverLoadedCancelsWithoutAsking() {
        var typed = loaded()
        typed.notes = "x"
        XCTAssertFalse(EditorDraftFingerprint.shouldConfirmDiscard(baseline: nil, current: typed))
    }

    func testEachKindOfChangeAsks() {
        let changes: [(String, (inout EditorDraftFingerprint) -> Void)] = [
            ("notes", { $0.notes = "Bar 12 is rushing" }),
            ("a new attachment", { $0.attachmentIDs = [UUID()]; $0.attachmentSizes = [10] }),
            ("an attachment removed", { $0.removedAttachmentIDs = [UUID()] }),
            ("a redrawn sketch", { $0.editedSketches = [UUID(): "edit.pdf"] }),
            ("a trimmed recording", { $0.editedClips = [UUID(): URL(fileURLWithPath: "/tmp/cut.m4a")] }),
            ("the title", { $0.activityDetail = "Lesson" }),
            ("the duration", { $0.durationSeconds = 1800 }),
            ("the date", { $0.timestamp = Date(timeIntervalSince1970: 1_800_000_600) }),
            ("the instrument", { $0.instrument = URL(string: "x-coredata://store/Instrument/p2") }),
            ("sharing", { $0.isShared = true }),
            ("private notes", { $0.notesArePrivate = true }),
            ("focus", { $0.focus = 3 }),
            ("the thread", { $0.threadLabel = "Bach" }),
            ("a score", { $0.scoreIDs = [UUID()] }),
        ]
        for (name, change) in changes {
            var current = loaded()
            change(&current)
            XCTAssertTrue(EditorDraftFingerprint.shouldConfirmDiscard(baseline: loaded(), current: current), name)
        }
    }

    /// Cancel, and nothing else in the editor's toolbar, decides through the
    /// fingerprint; a swipe down is held while there are changes.
    func testCancelGoesThroughTheCheck() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let source = try String(contentsOf: root.appendingPathComponent("MOTIVO/AddEditSessionView.swift"), encoding: .utf8)
        let cancel = try XCTUnwrap(source.range(of: "Button(\"Cancel\") {"))
        let body = source[cancel.upperBound...].prefix(700)
        let check = try XCTUnwrap(body.range(of: "EditorDraftFingerprint.shouldConfirmDiscard"))
        let discard = try XCTUnwrap(body.range(of: "cancelAndCleanup_AESV_bestEffort()"))
        XCTAssertLessThan(check.lowerBound, discard.lowerBound)
        XCTAssertTrue(source.contains(".interactiveDismissDisabled("))
    }
}
