import CoreData
import XCTest
@testable import Etudes

/// C-283. Check the files as well as the row. A name could survive Cancel
/// even when the recording it referred to had already been removed.
final class SavedClipEditsTests: XCTestCase {
    private func export(_ bytes: [UInt8], ext: String) throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID()).\(ext)")
        try Data(bytes).write(to: url)
        addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        return url
    }

    func testRepeatedReplaceAndDiscardRemoveOnlyTheTemporaryCuts() throws {
        for ext in ["m4a", "mp4"] {
            var edits = SavedClipEdits()
            let id = UUID()
            let first = try export([1, 2], ext: ext), last = try export([1], ext: ext)
            edits.stage(first, for: id)
            edits.stage(last, for: id)
            XCTAssertFalse(FileManager.default.fileExists(atPath: first.path))
            XCTAssertEqual(edits.drafts[id], last)
            edits.discard()
            XCTAssertFalse(FileManager.default.fileExists(atPath: last.path))
            XCTAssertTrue(edits.drafts.isEmpty)
        }
    }

    @MainActor
    func testFailedSaveKeepsTheOriginalAndRetryCommitsTheCutWithTheSameIdentity() throws {
        try exerciseSave(kind: .video, sharedFile: false)
    }

    @MainActor
    func testAnotherAttachmentUsingTheOriginalKeepsItsFile() throws {
        try exerciseSave(kind: .audio, sharedFile: true)
    }

    @MainActor
    private func exerciseSave(kind: AttachmentKind, sharedFile: Bool) throws {
        let context = PersistenceController(inMemory: true).container.viewContext
        let session = Session(context: context)
        session.id = UUID()
        session.timestamp = Date()
        session.title = "Trim test"
        session.isPublic = false
        let path = try AttachmentStore.saveData(Data([1, 2, 3]), suggestedName: UUID().uuidString,
                                                ext: kind == .video ? "mov" : "m4a")
        let original = URL(fileURLWithPath: path)
        defer { AttachmentStore.deleteAttachmentFile(at: original) }
        let row = try AttachmentStore.addAttachment(kind: kind, filePath: path, to: session,
                                                  isThumbnail: true, displayName: "Take", ctx: context)
        if sharedFile {
            _ = try AttachmentStore.addAttachment(kind: kind, filePath: path, to: session,
                                                  isThumbnail: false, ctx: context)
        }
        try context.save()
        let id = try XCTUnwrap(row.id)
        let loop = RecordingLoop.binding(for: id)
        defer { loop.wrappedValue = nil }
        if kind == .audio {
            var passage = AudioPassage(isOpen: true)
            passage.move(.a, to: 1, duration: 5)
            passage.move(.b, to: 3, duration: 5)
            loop.wrappedValue = RecordingLoop(passage, duration: 5)
        }
        let cut = try export([2], ext: kind == .video ? "mp4" : "m4a")
        var edits = SavedClipEdits()
        edits.stage(cut, for: id)
        var next: URL?
        func save(failing: Bool) throws -> AttachmentCommitTransaction.Outcome {
            let ticket = try AttemptScopedUndo.open(in: context)
            var attempt = SavedClipEdits.Attempt()
            return AttachmentCommitTransaction.run(.init(
                commit: {
                    try attempt.prepare(edits, originals: [id: original], keeping: [id], session: session, in: context)
                    next = URL(fileURLWithPath: try XCTUnwrap(row.fileURL))
                    XCTAssertNotEqual(next, original)
                    XCTAssertEqual(try Data(contentsOf: original), Data([1, 2, 3]))
                    return .empty
                },
                save: {
                    if failing { throw CocoaError(.fileWriteOutOfSpace) }
                    try context.save()
                },
                finalise: { _ in
                    AttemptScopedUndo.release(ticket)
                    attempt.finish(in: context)
                    edits.discard()
                },
                discardAttempt: {
                    AttemptScopedUndo.undoAndRelease(ticket)
                    attempt.rollback()
                }))
        }
        guard case .saveFailed = try save(failing: true) else { return XCTFail("Expected a failed save") }
        if kind == .audio { XCTAssertNotNil(loop.wrappedValue) }
        XCTAssertEqual(row.fileURL, path)
        XCTAssertEqual(try Data(contentsOf: original), Data([1, 2, 3]))
        XCTAssertFalse(FileManager.default.fileExists(atPath: try XCTUnwrap(next).path))
        XCTAssertEqual(try Data(contentsOf: XCTUnwrap(edits.drafts[id])), Data([2]))

        XCTAssertNil(try save(failing: false).error)
        XCTAssertNil(loop.wrappedValue)
        let saved = try XCTUnwrap(next)
        defer { AttachmentStore.deleteAttachmentFile(at: saved) }
        context.refresh(row, mergeChanges: false)
        XCTAssertEqual(row.fileURL, saved.path)
        XCTAssertEqual(row.id, id)
        XCTAssertEqual(row.displayName, "Take")
        XCTAssertTrue(row.isThumbnail)
        XCTAssertEqual(saved.pathExtension, cut.pathExtension)
        XCTAssertEqual(try Data(contentsOf: saved), Data([2]))
        XCTAssertEqual(FileManager.default.fileExists(atPath: path), sharedFile)
        XCTAssertFalse(FileManager.default.fileExists(atPath: cut.path))
    }
}
