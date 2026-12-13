//
//  SyncRecoveryCopyTests.swift
//  MOTIVOTests
//
//  C-237. The words on the "Other versions" list.
//

import XCTest
@testable import Etudes

final class SyncRecoveryCopyTests: XCTestCase {

    func testTitleIntroAndSuccess() {
        XCTAssertEqual(SyncRecoveryCopy.title, "Other versions")
        XCTAssertEqual(SyncRecoveryCopy.intro, "Copies kept during sync. Restore one to use it. Dismiss removes a copy from this list.")
        XCTAssertEqual(SyncRecoveryCopy.restored, "Restored")
    }

    func testLabels() {
        let id = UUID().uuidString
        XCTAssertEqual(SyncRecoveryCopy.label(restore: "session:\(id)", winner: "server"), "Edited on two devices")
        XCTAssertEqual(SyncRecoveryCopy.label(restore: "attachment:\(id)", winner: "local"), "Edited on two devices")
        XCTAssertEqual(SyncRecoveryCopy.label(restore: "media:\(id)", winner: "server"), "Changed on two devices")
        XCTAssertEqual(SyncRecoveryCopy.label(restore: "profile", winner: "server"), "Changed on two devices")
        XCTAssertEqual(SyncRecoveryCopy.label(restore: "avatar:/tmp/a.jpg", winner: "server"), "Changed on two devices")
        XCTAssertEqual(SyncRecoveryCopy.label(restore: "score:\(id)", winner: "server"), "Renamed on two devices")
        XCTAssertEqual(SyncRecoveryCopy.label(restore: "deleted:\(id)", winner: "deleted"), "Deleted on another device")
        XCTAssertEqual(SyncRecoveryCopy.label(restore: "deleted-attachment:\(id)", winner: "deleted"), "Deleted on another device")
        XCTAssertEqual(SyncRecoveryCopy.label(restore: nil, winner: "server"), "Edited on two devices")
        XCTAssertEqual(SyncRecoveryCopy.label(restore: nil, winner: "deleted"), "Deleted on another device")
    }

    func testRestoreAsksOnlyWhenItReplacesSomething() {
        let id = UUID().uuidString
        func q(_ restore: String?, whole: Bool = true) -> SyncRecoveryCopy.Question? {
            SyncRecoveryCopy.restoreQuestion(restore: restore, hasWholeVersion: whole)
        }
        XCTAssertEqual(q("session:\(id)"), .init(title: "Restore this version?", message: "It replaces the entry now in your journal."))
        XCTAssertEqual(q("session:\(id)", whole: false),
                       .init(title: "Restore this version?", message: "It replaces the title and notes now in your journal."))
        XCTAssertEqual(q("attachment:\(id)"),
                       .init(title: "Restore these details?", message: "They replace the attachment’s current name and settings."))
        XCTAssertEqual(q("media:\(id)"), .init(title: "Restore this file?", message: "It replaces the one now in the entry."))
        XCTAssertEqual(q("profile"), .init(title: "Restore these details?", message: "They replace the ones now on your profile."))
        XCTAssertEqual(q("avatar:/tmp/a.jpg"), .init(title: "Restore this photo?", message: "It replaces your current profile photo."))
        XCTAssertEqual(q("score:\(id)"), .init(title: "Restore this title?", message: "It replaces the score’s current title."))
        XCTAssertNil(q("deleted:\(id)"))
        XCTAssertNil(q("deleted-attachment:\(id)"))
        XCTAssertNil(q(nil))
    }

    func testCaptionsDropTheDeviceUnlessThatWouldConfuseTwoFields() {
        XCTAssertEqual(SyncRecoveryCopy.caption(for: "Notes (this device)", among: ["Notes (this device)", "Title (this device)"]), "Notes")
        XCTAssertEqual(SyncRecoveryCopy.caption(for: "Name (other device)", among: ["Name (other device)"]), "Name")
        XCTAssertEqual(SyncRecoveryCopy.caption(for: "Name (this device)", among: ["Name (this device)", "Name (other device)"]),
                       "Name (this device)")
        XCTAssertEqual(SyncRecoveryCopy.caption(for: "Duration", among: ["Duration"]), "Duration")
    }

    // MARK: - Wording only

    private func source(_ name: String) -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        return (try? String(contentsOf: root.appendingPathComponent("MOTIVO/SyncTest/\(name)"), encoding: .utf8)) ?? ""
    }

    func testTheViewStillRestoresAndDismissesThroughTheSameCalls() {
        let view = source("SyncRecoveryView.swift")
        XCTAssertTrue(view.contains("JournalRecovery.restore(entry, store: store)"))
        XCTAssertTrue(view.contains("JournalRecovery.dismiss(entry, store: store)"))
        XCTAssertTrue(view.contains("case .restored: notice = SyncRecoveryCopy.restored"))
        XCTAssertTrue(view.contains("Text(SyncRecoveryCopy.intro)"))
        XCTAssertFalse(view.contains("Displaced by sync"))
        XCTAssertFalse(source("SyncTestProfileSection.swift").contains("\"Displaced by sync\""))
        XCTAssertTrue(source("SyncTestProfileSection.swift").contains("kept under Other versions."))
    }
}
