//
//  SaveSharingCopyTests.swift
//  MOTIVOTests
//
//  C-236. The Save button's wording and the attachment line under it.
//

import XCTest
@testable import Etudes

final class SaveSharingCopyTests: XCTestCase {

    func testButtonSaysWhereTheEntryGoes() {
        for thought in [true, false] {
            XCTAssertEqual(SaveSharingCopy.buttonTitle(sharingAvailable: true, isShared: false, isThought: thought), "Save Privately")
            XCTAssertEqual(SaveSharingCopy.buttonTitle(sharingAvailable: true, isShared: true, isThought: thought), "Save & Share")
        }
    }

    func testWithoutSharingTheButtonKeepsItsPlainWording() {
        for shared in [true, false] {
            XCTAssertEqual(SaveSharingCopy.buttonTitle(sharingAvailable: false, isShared: shared, isThought: false), "Save Session")
            XCTAssertEqual(SaveSharingCopy.buttonTitle(sharingAvailable: false, isShared: shared, isThought: true), "Save Thought")
        }
    }

    func testAttachmentLine() {
        func line(_ total: Int, _ shared: Int) -> String? {
            SaveSharingCopy.attachmentLine(sharingAvailable: true, isShared: true, total: total, shared: shared)
        }
        XCTAssertNil(line(0, 0))
        XCTAssertEqual(line(1, 0), "Attachment stays private")
        XCTAssertEqual(line(3, 0), "Attachments stay private")
        XCTAssertEqual(line(1, 1), "1 attachment to share")
        XCTAssertEqual(line(3, 3), "3 attachments to share")
        XCTAssertEqual(line(3, 1), "1 attachment to share · 2 private")
        XCTAssertEqual(line(3, 2), "2 attachments to share · 1 private")
        XCTAssertEqual(line(2, 5), "2 attachments to share", "never more shared than there are")
    }

    func testNoAttachmentLineForAPrivateEntryOrWithoutSharing() {
        XCTAssertNil(SaveSharingCopy.attachmentLine(sharingAvailable: true, isShared: false, total: 3, shared: 1))
        XCTAssertNil(SaveSharingCopy.attachmentLine(sharingAvailable: false, isShared: true, total: 3, shared: 1))
    }

    func testWithdrawalWarningOnlyWhenASharedEntryIsBeingMadePrivate() {
        XCTAssertEqual(SaveSharingCopy.withdrawalWarning, "Saving removes the shared post and its comments.")
        XCTAssertTrue(SaveSharingCopy.showsWithdrawalWarning(sharingAvailable: true, wasShared: true, isShared: false))
        XCTAssertFalse(SaveSharingCopy.showsWithdrawalWarning(sharingAvailable: true, wasShared: true, isShared: true))
        XCTAssertFalse(SaveSharingCopy.showsWithdrawalWarning(sharingAvailable: true, wasShared: false, isShared: false))
        XCTAssertFalse(SaveSharingCopy.showsWithdrawalWarning(sharingAvailable: false, wasShared: true, isShared: false))
    }

    // MARK: - Wiring

    private func source(_ name: String) -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        return (try? String(contentsOf: root.appendingPathComponent("MOTIVO/\(name)"), encoding: .utf8)) ?? ""
    }

    func testBothEditorsUseTheCopyAndKeepTheNotesControl() {
        for file in ["AddEditSessionView.swift", "PostRecordDetailsView.swift"] {
            let s = source(file)
            XCTAssertTrue(s.contains("Text(saveButtonTitle)"), file)
            XCTAssertTrue(s.contains(".accessibilityLabel(saveButtonTitle)"), file)
            XCTAssertTrue(s.contains("SaveAttachmentLine(text: saveAttachmentLine)"), file)
            XCTAssertTrue(s.contains("Text(SaveSharingCopy.notesPrivate)"), file)
            XCTAssertFalse(s.contains("Only you will see these notes."), file)
            // The eye and what it says to VoiceOver are as they were.
            XCTAssertTrue(s.contains(#""Make notes visible to others" : "Make notes private""#), file)
            XCTAssertTrue(s.contains(#""eye.slash" : "eye""#), file)
        }
        let editor = source("AddEditSessionView.swift")
        XCTAssertTrue(editor.contains("wasSharedAtOpen = s.isPublic"))
        XCTAssertTrue(editor.contains("Text(SaveSharingCopy.withdrawalWarning)"))
    }
}
