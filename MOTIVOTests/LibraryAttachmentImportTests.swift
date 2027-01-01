import XCTest
@testable import Etudes

/// An item chosen from Photos says it is arriving, can be cancelled, and
/// reports a failure, in both entry editors.
@MainActor
final class LibraryAttachmentImportTests: XCTestCase {

    /// A load that waits until the test lets it finish.
    private final class Gate: @unchecked Sendable {
        private let lock = NSLock()
        private var waiting: CheckedContinuation<Data?, Error>?
        private var early: Result<Data?, Error>?
        private(set) var started = 0

        func load() async throws -> Data? {
            try await withCheckedThrowingContinuation { continuation in
                lock.lock()
                started += 1
                if let early { self.early = nil; lock.unlock(); continuation.resume(with: early); return }
                waiting = continuation
                lock.unlock()
            }
        }

        func finish(_ result: Result<Data?, Error>) {
            lock.lock()
            let continuation = waiting
            waiting = nil
            if continuation == nil { early = result }
            lock.unlock()
            continuation?.resume(with: result)
        }
    }

    private struct Refused: Error {}

    private func settle() async {
        for _ in 0..<20 { await Task.yield() }
        try? await Task.sleep(for: .milliseconds(30))
    }

    // MARK: - A video

    func testAVideoShowsItsTileAtOnceAndIsStagedWhenItArrives() async {
        let importing = LibraryAttachmentImport()
        let gate = Gate()
        var staged: [Data] = []
        var failures: [String] = []
        XCTAssertFalse(importing.isPending)

        importing.begin(kind: .video, load: { try await gate.load() },
                        stage: { staged.append($0) }, failed: { failures.append($0) })
        // Before anything has loaded: the tile is up, and Photos and Save are off.
        XCTAssertTrue(importing.isPending)
        XCTAssertTrue(importing.showsPending)
        XCTAssertEqual(importing.placeholder?.kind, .video)
        XCTAssertEqual(LibraryAttachmentImport.label(.video), "Attaching video…")

        gate.finish(.success(Data("video".utf8)))
        await settle()
        XCTAssertEqual(staged, [Data("video".utf8)])
        XCTAssertFalse(importing.isPending)
        XCTAssertNil(importing.placeholder, "the tile gives way to the attachment")
        XCTAssertTrue(failures.isEmpty)
    }

    func testCancellingDropsWhatArrivesAndTheSameVideoCanBeChosenAgain() async {
        let importing = LibraryAttachmentImport()
        let first = Gate()
        var staged: [Data] = []
        var failures: [String] = []

        importing.begin(kind: .video, load: { try await first.load() },
                        stage: { staged.append($0) }, failed: { failures.append($0) })
        importing.cancel()
        XCTAssertFalse(importing.isPending)
        XCTAssertNil(importing.placeholder)

        // Photos may still hand the data over after the cancel.
        first.finish(.success(Data("late".utf8)))
        await settle()
        XCTAssertTrue(staged.isEmpty, "a cancelled import stages nothing")
        XCTAssertTrue(failures.isEmpty, "and is not reported as a failure")

        let again = Gate()
        importing.begin(kind: .video, load: { try await again.load() },
                        stage: { staged.append($0) }, failed: { failures.append($0) })
        XCTAssertTrue(importing.showsPending)
        again.finish(.success(Data("again".utf8)))
        await settle()
        XCTAssertEqual(staged, [Data("again".utf8)])
        XCTAssertFalse(importing.isPending)
    }

    func testAFailedVideoRemovesTheTileAndSaysSo() async {
        for result: Result<Data?, Error> in [.failure(Refused()), .success(nil), .success(Data())] {
            let importing = LibraryAttachmentImport()
            let gate = Gate()
            var staged: [Data] = []
            var failures: [String] = []
            importing.begin(kind: .video, load: { try await gate.load() },
                            stage: { staged.append($0) }, failed: { failures.append($0) })
            gate.finish(result)
            await settle()
            XCTAssertTrue(staged.isEmpty)
            XCTAssertEqual(failures, ["This video couldn’t be attached. Please try again."])
            XCTAssertFalse(importing.isPending)
            XCTAssertNil(importing.placeholder)
        }
        XCTAssertEqual(LibraryAttachmentImport.failureMessage(.image),
                       "This photo couldn’t be attached. Please try again.")
    }

    // MARK: - A photo

    func testAFastPhotoNeverShowsATileButStillHoldsSave() async {
        let importing = LibraryAttachmentImport()
        let gate = Gate()
        var staged: [Data] = []
        importing.begin(kind: .image, placeholderAfter: .milliseconds(400), load: { try await gate.load() },
                        stage: { staged.append($0) }, failed: { _ in XCTFail("not a failure") })
        XCTAssertTrue(importing.isPending, "Photos and Save are held at once: saving now would leave the photo out")
        XCTAssertFalse(importing.showsPending, "no tile flashes for an ordinary photo")

        gate.finish(.success(Data("photo".utf8)))
        await settle()
        XCTAssertEqual(staged, [Data("photo".utf8)])
        try? await Task.sleep(for: .milliseconds(500))
        XCTAssertNil(importing.placeholder, "and no tile appears afterwards")
        XCTAssertFalse(importing.isPending)
    }

    func testASlowPhotoShowsItsTileAfterAMoment() async {
        let importing = LibraryAttachmentImport()
        let gate = Gate()
        var staged: [Data] = []
        importing.begin(kind: .image, placeholderAfter: .milliseconds(100), load: { try await gate.load() },
                        stage: { staged.append($0) }, failed: { _ in XCTFail("not a failure") })
        XCTAssertNil(importing.placeholder)
        try? await Task.sleep(for: .milliseconds(300))
        XCTAssertEqual(importing.placeholder?.kind, .image)
        XCTAssertEqual(LibraryAttachmentImport.label(.image), "Attaching photo…")

        gate.finish(.success(Data("photo".utf8)))
        await settle()
        XCTAssertEqual(staged, [Data("photo".utf8)])
        XCTAssertNil(importing.placeholder)
    }

    // MARK: - Both editors use it

    func testBothEditorsShowTheTileAndHoldPhotosAndSave() throws {
        let source = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("MOTIVO")
        func read(_ name: String) throws -> String {
            try String(contentsOf: source.appendingPathComponent(name), encoding: .utf8)
        }
        let editors: [(page: String, grid: String, save: String)] = [
            ("AddEditSessionView.swift", "AddEditSessionView.swift", "AddEditSessionView+Attachments.swift"),
            ("PostRecordDetailsView.swift", "PostRecordDetailsView+Attachments.swift", "PostRecordDetailsView.swift"),
        ]
        for editor in editors {
            let page = try read(editor.page), grid = try read(editor.grid), save = try read(editor.save)
            XCTAssertTrue(page.contains("@StateObject var libraryImport = LibraryAttachmentImport()"), editor.page)
            // The chosen item is cleared at once, so it can be chosen again.
            XCTAssertTrue(page.contains("guard let item = chosen else { return }"), editor.page)
            XCTAssertTrue(page.contains("photoPickerItem = nil"), editor.page)
            XCTAssertTrue(page.contains("load: { try await item.loadTransferable(type: Data.self) },"), editor.page)
            XCTAssertTrue(page.contains("failed: { consentState.present(notice: $0) })"), editor.page)
            XCTAssertFalse(page.contains(".task(id: photoPickerItem)"), editor.page)
            // The tile, with its cancel.
            XCTAssertTrue(grid.contains("AttachingPlaceholderTile(kind: attaching.kind) { libraryImport.cancel() }"), editor.grid)
            // Photos and Save are held.
            XCTAssertTrue(page.contains("photo: { if !libraryImport.isPending { showPhotoPicker = true } }"), editor.page)
            // Both go off the moment an item is chosen, not when the tile appears.
            XCTAssertTrue(page.contains("photoDisabled: libraryImport.isPending)"), editor.page)
            XCTAssertTrue(page.contains("&& !libraryImport.isPending   "), editor.page)
            XCTAssertFalse(page.contains("photoDisabled: libraryImport.showsPending"), editor.page)
            XCTAssertFalse(page.contains("&& !libraryImport.showsPending"), editor.page)
            XCTAssertTrue(save.contains(
                "private func saveAfterConnectedPreflight() {\n        // An item chosen from Photos is still arriving: saving now would leave it out.\n        guard !libraryImport.isPending else { return }"),
                editor.save)
        }
        let tools = try read("EntryEditorControls.swift")
        XCTAssertTrue(tools.contains(".disabled(photoDisabled)"))
        let tile = try read("LibraryAttachmentImport.swift")
        XCTAssertTrue(tile.contains("ProgressView()"))
        XCTAssertTrue(tile.contains("Image(systemName: \"xmark\")"))
    }
}
