import XCTest
@testable import Etudes

@MainActor
final class EditorAttachmentPrivacyTests: XCTestCase {
    func testFailedSaveKeepsDraftAndRetryWritesOnlySurvivingFinalIDs() {
        let original = UUID(), copy = UUID(), final = UUID(), removed = UUID()
        AttachmentPrivacy.setPrivate(id: original, url: nil, false)
        defer {
            AttachmentPrivacy.setPrivate(id: original, url: nil, true)
            AttachmentPrivacy.setPrivate(id: final, url: nil, true)
        }
        var draft = EditorAttachmentPrivacy()
        draft.refresh()
        draft[original] = true
        draft[copy] = false
        draft[removed] = false
        let attempt = AttachmentCommitAttempt(stagedToFinalID: [copy: final], stagedToFinalURL: [:],
                                              committedStagedIDs: [copy], fileRollbacks: [])
        func save(fail: Bool) -> AttachmentCommitTransaction.Outcome {
            AttachmentCommitTransaction.run(.init(
                commit: { attempt },
                save: { if fail { throw CocoaError(.fileWriteOutOfSpace) } },
                finalise: { draft.commit(existing: [original], attempt: $0) },
                discardAttempt: {}))
        }
        XCTAssertNotNil(save(fail: true).error)
        XCTAssertFalse(AttachmentPrivacy.isPrivate(id: original, url: nil))
        XCTAssertTrue(AttachmentPrivacy.isPrivate(id: final, url: nil))
        draft.refresh()
        XCTAssertTrue(draft[original])
        XCTAssertFalse(draft[copy])
        XCTAssertNil(save(fail: false).error)
        let reopened = EditorAttachmentPrivacy()
        XCTAssertTrue(reopened[original])
        XCTAssertFalse(reopened[final])
        XCTAssertTrue(reopened[copy])
        XCTAssertTrue(reopened[removed])
    }

    func testRefreshPreservesLocalTapsAndUntouchedItemsFollowStoredChoices() {
        let edited = UUID(), untouched = UUID()
        defer { AttachmentPrivacy.setPrivate(id: untouched, url: nil, true) }
        var draft = EditorAttachmentPrivacy()
        draft.refresh()
        draft[edited].toggle()
        AttachmentPrivacy.setPrivate(id: untouched, url: nil, false)
        draft.refresh()
        XCTAssertFalse(draft[edited])
        XCTAssertFalse(draft[untouched])
        XCTAssertTrue(AttachmentPrivacy.isPrivate(id: edited, url: nil))
        draft[edited].toggle()
        draft.commit(existing: [edited, untouched], attempt: .empty)
        XCTAssertTrue(EditorAttachmentPrivacy()[edited])
        XCTAssertFalse(EditorAttachmentPrivacy()[untouched])
    }

    // MARK: - A stop between the save and finalise (closing C-279's window)

    /// What the store holds at the moment the entry's save runs is what a
    /// restart's replayed publication would read. A saved attachment made
    /// private in this edit is already private there; one newly shared is
    /// not yet shared.
    func testNewlyPrivateIsStoredBeforeTheSaveAndNewlySharedIsNot() {
        let madePrivate = UUID(), madeShared = UUID(), untouched = UUID(), removed = UUID()
        for id in [madePrivate, untouched, removed] { AttachmentPrivacy.setPrivate(id: id, url: nil, false) }
        defer { for id in [madePrivate, madeShared, untouched, removed] { AttachmentPrivacy.setPrivate(id: id, url: nil, true) } }
        var draft = EditorAttachmentPrivacy()
        draft[madePrivate] = true
        draft[madeShared] = false
        draft[removed] = true
        let existing: Set<UUID> = [madePrivate, madeShared, untouched]

        var held: [UUID] = []
        var atSave: [UUID: Bool] = [:]
        let outcome = AttachmentCommitTransaction.run(.init(
            commit: { .empty },
            save: {
                held = try draft.holdNewlyPrivate(existing: existing)
                for id in [madePrivate, madeShared, untouched, removed] { atSave[id] = AttachmentPrivacy.isPrivate(id: id, url: nil) }
            },
            finalise: { draft.commit(existing: existing, attempt: $0); EditorAttachmentPrivacy.announce(held) },
            discardAttempt: { EditorAttachmentPrivacy.release(held) }))
        XCTAssertNil(outcome.error)

        XCTAssertEqual(held, [madePrivate])
        XCTAssertEqual(atSave[madePrivate], true, "private in the store before the save commits the sharing choice")
        XCTAssertEqual(atSave[madeShared], true, "not shared until the save has held")
        XCTAssertEqual(atSave[untouched], false)
        XCTAssertEqual(atSave[removed], false, "an attachment removed in this edit is not written")

        XCTAssertTrue(AttachmentPrivacy.isPrivate(id: madePrivate, url: nil))
        XCTAssertFalse(AttachmentPrivacy.isPrivate(id: madeShared, url: nil))
    }

    /// A failed save leaves the store exactly as it was, and a retry holds again.
    func testAFailedSavePutsTheHeldChoiceBack() {
        let id = UUID()
        AttachmentPrivacy.setPrivate(id: id, url: nil, false)
        defer { AttachmentPrivacy.setPrivate(id: id, url: nil, true) }
        var draft = EditorAttachmentPrivacy()
        draft[id] = true

        func save(fail: Bool) -> AttachmentCommitTransaction.Outcome {
            var held: [UUID] = []
            return AttachmentCommitTransaction.run(.init(
                commit: { .empty },
                save: {
                    held = try draft.holdNewlyPrivate(existing: [id])
                    if fail { throw CocoaError(.fileWriteOutOfSpace) }
                },
                finalise: { draft.commit(existing: [id], attempt: $0); EditorAttachmentPrivacy.announce(held) },
                discardAttempt: { EditorAttachmentPrivacy.release(held) }))
        }
        XCTAssertNotNil(save(fail: true).error)
        XCTAssertFalse(AttachmentPrivacy.isPrivate(id: id, url: nil), "shared again, as stored before the attempt")
        XCTAssertTrue(draft[id], "the draft keeps the choice for a retry")
        XCTAssertNil(save(fail: false).error)
        XCTAssertTrue(AttachmentPrivacy.isPrivate(id: id, url: nil))
    }

    /// The editor holds before its save, hands the held ids to finalise, and
    /// releases them when the attempt is discarded.
    func testTheEditorHoldsBeforeItsSaveAndReleasesOnFailure() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let s = try String(contentsOf: root.appendingPathComponent("MOTIVO/AddEditSessionView.swift"), encoding: .utf8)
        let stage = try XCTUnwrap(s.range(of: "try SharingHandoff.stage(choice, on: s)"))
        let hold = try XCTUnwrap(s.range(of: "heldPrivate = try attachmentPrivacy.holdNewlyPrivate("))
        let save = try XCTUnwrap(s.range(of: "try viewContext.save()", range: hold.upperBound..<s.endIndex))
        let finalise = try XCTUnwrap(s.range(of: "EditorAttachmentPrivacy.announce(heldPrivate)"))
        let release = try XCTUnwrap(s.range(of: "EditorAttachmentPrivacy.release(heldPrivate)"))
        XCTAssertTrue(stage.lowerBound < hold.lowerBound && hold.lowerBound < save.lowerBound
                      && save.lowerBound < finalise.lowerBound && finalise.lowerBound < release.lowerBound)
        XCTAssertEqual(s.distance(from: hold.upperBound, to: save.lowerBound) < 200, true,
                       "nothing sits between the hold and the save")
    }

    // MARK: - A privacy write that fails (C-279)

    /// The store reports the failure and keeps saying what the file holds.
    func testARefusedWriteReportsFailureAndLeavesTheStoreUnchanged() {
        let id = UUID()
        XCTAssertTrue(AttachmentPrivacy.setPrivate(id: id, url: nil, false))
        defer { AttachmentPrivacy.unitTestRefuseWrites = false; AttachmentPrivacy.setPrivate(id: id, url: nil, true) }

        var announced = 0
        let observer = NotificationCenter.default.addObserver(
            forName: AttachmentPrivacy.didChangeNotification, object: nil, queue: nil) { _ in announced += 1 }
        defer { NotificationCenter.default.removeObserver(observer) }

        AttachmentPrivacy.unitTestRefuseWrites = true
        XCTAssertFalse(AttachmentPrivacy.setPrivate(id: id, url: nil, true))
        XCTAssertFalse(AttachmentPrivacy.isPrivate(id: id, url: nil), "the store still says what the file holds")
        XCTAssertEqual(announced, 0, "a change that was not written is not announced")

        AttachmentPrivacy.unitTestRefuseWrites = false
        XCTAssertTrue(AttachmentPrivacy.setPrivate(id: id, url: nil, true))
        XCTAssertTrue(AttachmentPrivacy.isPrivate(id: id, url: nil))
    }

    /// A newly private choice that cannot be written fails the save, before
    /// the store save runs. The draft is kept and a retry succeeds.
    func testARefusedWriteFailsTheSaveAndARetrySucceeds() {
        let id = UUID()
        AttachmentPrivacy.setPrivate(id: id, url: nil, false)
        defer { AttachmentPrivacy.unitTestRefuseWrites = false; AttachmentPrivacy.setPrivate(id: id, url: nil, true) }
        var draft = EditorAttachmentPrivacy()
        draft[id] = true

        var storeSaves = 0
        func save() -> AttachmentCommitTransaction.Outcome {
            var held: [UUID] = []
            return AttachmentCommitTransaction.run(.init(
                commit: { .empty },
                save: {
                    held = try draft.holdNewlyPrivate(existing: [id])
                    storeSaves += 1   // stands for `viewContext.save()`, which commits the sharing choice
                },
                finalise: { draft.commit(existing: [id], attempt: $0); EditorAttachmentPrivacy.announce(held) },
                discardAttempt: { EditorAttachmentPrivacy.release(held) }))
        }

        AttachmentPrivacy.unitTestRefuseWrites = true
        XCTAssertTrue(save().error is EditorAttachmentPrivacy.NotStored)
        XCTAssertEqual(storeSaves, 0, "the sharing choice is not committed")
        XCTAssertFalse(AttachmentPrivacy.isPrivate(id: id, url: nil), "stored privacy is as it was")
        XCTAssertTrue(draft[id], "the draft keeps the choice")

        AttachmentPrivacy.unitTestRefuseWrites = false
        XCTAssertNil(save().error)
        XCTAssertEqual(storeSaves, 1)
        XCTAssertTrue(AttachmentPrivacy.isPrivate(id: id, url: nil))
    }
}
