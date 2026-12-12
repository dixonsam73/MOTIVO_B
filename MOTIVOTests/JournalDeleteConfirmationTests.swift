import XCTest
@testable import Etudes

/// C-215: one full swipe deleted an entry and its media, with no question
/// and no undo.
final class JournalDeleteConfirmationTests: XCTestCase {
    func testTheEntryIsNamed() {
        XCTAssertEqual(JournalDeleteConfirmation.title(entryTitle: " Afternoon practice ", isThought: false),
                       "Delete “Afternoon practice”?")
        XCTAssertEqual(JournalDeleteConfirmation.title(entryTitle: "  ", isThought: false), "Delete this entry?")
        XCTAssertEqual(JournalDeleteConfirmation.title(entryTitle: nil, isThought: true), "Delete this thought?")
    }

    func testTheMessageSaysOnlyWhatApplies() {
        XCTAssertEqual(
            JournalDeleteConfirmation.message(attachmentCount: 0, isShared: false, syncIsOn: false),
            "This can’t be undone.")
        XCTAssertEqual(
            JournalDeleteConfirmation.message(attachmentCount: 1, isShared: false, syncIsOn: false),
            "Its attachment is deleted too. This can’t be undone.")
        XCTAssertEqual(
            JournalDeleteConfirmation.message(attachmentCount: 3, isShared: true, syncIsOn: true),
            "Its 3 attachments are deleted too. It is removed from Connected. "
            + "It is deleted on your other devices. This can’t be undone.")
    }

    /// The Journal's swipe may only ask. A full swipe that deletes, or a
    /// swipe button that deletes without the alert, brings the defect back.
    func testTheSwipeOnlyAsks() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let source = try String(contentsOf: root.appendingPathComponent("MOTIVO/ContentView.swift"), encoding: .utf8)

        XCTAssertFalse(source.contains("allowsFullSwipe: true"))
        let swipes = source.components(separatedBy: ".swipeActions(").dropFirst()
        XCTAssertEqual(swipes.count, 3)
        for swipe in swipes {
            let body = swipe.prefix(400)
            XCTAssertTrue(body.contains("askToDelete(session)"))
            XCTAssertFalse(body.contains("deleteSession("))
        }
        XCTAssertEqual(source.components(separatedBy: "deleteSession(objectID: confirmation.objectID)").count, 2,
                       "the alert's Delete button is the one caller")
    }
}
