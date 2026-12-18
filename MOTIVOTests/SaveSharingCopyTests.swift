//
//  SaveSharingCopyTests.swift
//  MOTIVOTests
//
//  C-236. The Save button's wording and the audience summary under it.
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

    func testMixedSharingNamesOnlyIncludedMaterial() {
        let mixed = EntryAudience(shared: true, thought: false, hasNotes: true, privateNotes: false,
                                  focus: false, files: 2, privateFiles: 1, recordingsOnly: true)
        XCTAssertEqual(mixed.title, "Followers will see the session, Notes and 1 recording")
        XCTAssertEqual(mixed.detail, "1 recording stays private.")
        let privateNotes = EntryAudience(shared: true, thought: false, hasNotes: true, privateNotes: true,
                                         focus: true, files: 1, privateFiles: 1, recordingsOnly: true)
        XCTAssertEqual(privateNotes.title, "The post includes the session and Focus")
        XCTAssertEqual(privateNotes.detail, "Notes and 1 recording stay private.")
    }

    func testPrivateAndWithdrawingOverridePerFileChoices() {
        let thought = EntryAudience(shared: false, thought: true, hasNotes: true, privateNotes: false,
                                    focus: true, files: 1, privateFiles: 0, recordingsOnly: true)
        XCTAssertEqual(thought.title, "Only you will see this thought")
        XCTAssertEqual(thought.detail, "Notes and the recording stay private.")
        let withdrawn = EntryAudience(shared: false, thought: false, withdrawing: true, hasNotes: true,
                                      privateNotes: true, focus: true, files: 3,
                                      privateFiles: 1, recordingsOnly: false)
        XCTAssertEqual(withdrawn.title, "This session will become private")
        XCTAssertNil(withdrawn.detail)
    }

    func testEmptyAndNonAudioEntriesDoNotPromiseNotesFocusOrRecordings() {
        let empty = EntryAudience(shared: true, thought: false, hasNotes: false, privateNotes: true,
                                  focus: false, files: 0, privateFiles: 0, recordingsOnly: true)
        XCTAssertEqual(empty.title, "Followers will see the session")
        XCTAssertNil(empty.detail)
        let files = EntryAudience(shared: true, thought: true, hasNotes: false, privateNotes: false,
                                  focus: true, files: 3, privateFiles: 1, recordingsOnly: false)
        XCTAssertEqual(files.title, "Followers will see 2 attachments")
        XCTAssertEqual(files.detail, "1 attachment stays private.")
    }

    func testThoughtDescribesTheTextAndOnlyTheVisibleAttachments() {
        func thought(hidden: Bool, files: Int, kept: Int, text: Bool = true) -> EntryAudience {
            EntryAudience(shared: true, thought: true, hasNotes: text, privateNotes: hidden,
                          focus: false, files: files, privateFiles: kept, recordingsOnly: false)
        }
        XCTAssertEqual(thought(hidden: false, files: 0, kept: 0).title, "Followers will see your text")
        let both = thought(hidden: false, files: 1, kept: 0)
        XCTAssertEqual(both.title, "Followers will see your text and 1 attachment")
        XCTAssertNil(both.detail)
        let photo = thought(hidden: true, files: 1, kept: 0)
        XCTAssertEqual(photo.title, "Followers will see 1 attachment")
        XCTAssertEqual(photo.detail, "Your text stays private.")
        let mixed = thought(hidden: true, files: 2, kept: 1)
        XCTAssertEqual(mixed.detail, "Your text and 1 attachment stay private.")
        for empty in [thought(hidden: true, files: 0, kept: 0),
                      thought(hidden: true, files: 2, kept: 2),
                      thought(hidden: false, files: 0, kept: 0, text: false)] {
            XCTAssertEqual(empty.title, "Nothing to share yet")
            XCTAssertTrue(empty.shared)
        }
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
            XCTAssertTrue(s.contains("if appModeManager.canShareWithFollowers {"))
            XCTAssertTrue(s.contains("EntrySharingSummary(audience: audience)"), file)
            XCTAssertTrue(s.contains("EntryNotesHeading(canChoosePrivacy: appModeManager.canUseNotesPrivacy && isPublic"), file)
            XCTAssertTrue(s.contains("privateFiles: stagedAttachments.filter"), file)
        }
        let editor = source("AddEditSessionView.swift")
        XCTAssertTrue(editor.contains("wasSharedAtOpen = s.isPublic"))
        let controls = source("EntryEditorControls.swift")
        XCTAssertTrue(controls.contains("Text(SaveSharingCopy.withdrawalWarning)"))
        XCTAssertTrue(controls.contains("privateNotes.toggle()"))
        XCTAssertTrue(controls.contains("Make Notes private"))
    }

    func testSharingControlsHaveTheSameGateInTheRowTileAndViewer() {
        for editor in ["AddEditSessionView", "PostRecordDetailsView"] {
            let views = source(editor + ".swift") + source(editor + "+Attachments.swift")
            XCTAssertTrue(views.contains("var showsAttachmentPrivacy: Bool { appModeManager.canUseAttachmentPrivacy && isPublic }"), editor)
            XCTAssertTrue(views.contains("canChoosePrivacy: showsAttachmentPrivacy"), editor)
            XCTAssertTrue(views.contains("if showsAttachmentPrivacy {") || views.contains("showPrivacy: showsAttachmentPrivacy"), editor)
            XCTAssertTrue(views.contains("onTogglePrivacy: showsAttachmentPrivacy ?"), editor)
        }
    }
}
