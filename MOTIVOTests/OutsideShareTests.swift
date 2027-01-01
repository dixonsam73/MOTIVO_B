//
//  OutsideShareTests.swift
//  MOTIVOTests
//
//  C-75 step 6. A video leaves for another app as a copy made for it, on
//  both share screens, and the folders made for shares are cleared. The
//  copy itself is tested in `VideoShareCopyTests`.
//

import XCTest
@testable import Etudes

final class OutsideShareTests: XCTestCase {
    private var directory: URL!

    override func setUpWithError() throws {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent("outside-tests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: directory)
    }

    private func folder(_ name: String, madeSecondsAgo age: TimeInterval = 0) throws -> URL {
        let url = directory.appendingPathComponent(name, isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        try Data("x".utf8).write(to: url.appendingPathComponent("file.mov"))
        try FileManager.default.setAttributes([.creationDate: Date().addingTimeInterval(-age)], ofItemAtPath: url.path)
        return url
    }

    private func exists(_ url: URL) -> Bool { FileManager.default.fileExists(atPath: url.path) }

    // MARK: - Clearing

    func testOnlyShareFoldersAreRecognised() {
        let id = UUID().uuidString
        XCTAssertTrue(ShareTemporaries.isShareFolder("ShareVia-\(id)"))
        XCTAssertTrue(ShareTemporaries.isShareFolder("share-\(id)"))
        XCTAssertTrue(ShareTemporaries.isShareFolder(ShareTemporaries.newFolder().lastPathComponent))
        // A Connected copy being made, and the journal's own staging.
        for name in ["share-sound-\(id).mov", "EtudesConnectedVideo-\(id)-\(id).mp4", "EtudesConnectedPhoto-\(id)-\(id).jpg",
                     "ShareVia-", "share-notes", "ShareVia-\(id)-old", id, "ConnectedSend-\(id)"] {
            XCTAssertFalse(ShareTemporaries.isShareFolder(name), name)
        }
    }

    func testClearingRemovesShareFoldersAndNothingElse() throws {
        let id = UUID().uuidString
        let video = try folder("ShareVia-\(id)"), photo = try folder("share-\(UUID().uuidString)")
        let other = try folder("ConnectedSend-\(id)")
        let sound = directory.appendingPathComponent("share-sound-\(id).mov")
        try Data("x".utf8).write(to: sound)
        // A FILE with a share folder's name is not one.
        let file = directory.appendingPathComponent("share-\(UUID().uuidString)")
        try Data("x".utf8).write(to: file)

        ShareTemporaries.clear(in: directory)
        XCTAssertFalse(exists(video))
        XCTAssertFalse(exists(photo))
        XCTAssertTrue(exists(other))
        XCTAssertTrue(exists(sound), "a Connected copy's working file is left alone")
        XCTAssertTrue(exists(file))
    }

    func testAShareStillInUseIsKeptWhenAnotherIsMade() throws {
        let fresh = try folder("ShareVia-\(UUID().uuidString)", madeSecondsAgo: 60)
        let old = try folder("ShareVia-\(UUID().uuidString)", madeSecondsAgo: OutsideVideoShare.keptSeconds + 60)
        let oldPhoto = try folder("share-\(UUID().uuidString)", madeSecondsAgo: OutsideVideoShare.keptSeconds + 60)

        ShareTemporaries.clear(olderThan: OutsideVideoShare.keptSeconds, in: directory)
        XCTAssertTrue(exists(fresh), "its share sheet may still be open")
        XCTAssertFalse(exists(old))
        XCTAssertFalse(exists(oldPhoto))
    }

    // MARK: - The file for another app

    func testAVideoThatCannotBeCopiedLeavesNoFolder() async throws {
        let broken = directory.appendingPathComponent("\(UUID().uuidString).mov")
        try Data("not a video".utf8).write(to: broken)
        let before = Set(try FileManager.default.contentsOfDirectory(atPath: FileManager.default.temporaryDirectory.path)
            .filter(ShareTemporaries.isShareFolder))
        do {
            _ = try await OutsideVideoShare.file(for: broken, name: "")
            XCTFail("the journal's file was handed over")
        } catch {
            XCTAssertEqual(OversizedShareCopy.outsideVideoError(error), "This video couldn’t be prepared for sharing.")
        }
        let after = Set(try FileManager.default.contentsOfDirectory(atPath: FileManager.default.temporaryDirectory.path)
            .filter(ShareTemporaries.isShareFolder))
        XCTAssertTrue(after.subtracting(before).isEmpty)
    }

    func testWhatThePersonIsTold() {
        XCTAssertEqual(OversizedShareCopy.preparingVideo, "Preparing video…")
        XCTAssertNil(OversizedShareCopy.outsideVideoError(CancellationError()), "cancelling says nothing")
        XCTAssertEqual(OversizedShareCopy.outsideVideoError(VideoShareCopy.Failure.interrupted),
                       "Preparing the video was interrupted. Keep Études open and try again.")
        XCTAssertEqual(OversizedShareCopy.outsideVideoError(VideoShareCopy.Failure.storageFull),
                       "There isn’t enough storage to prepare this video.")
        XCTAssertEqual(OversizedShareCopy.outsideVideoError(VideoShareCopy.Failure.failedChecks(["x"])),
                       "This video couldn’t be prepared for sharing.")
        XCTAssertEqual(OversizedShareVia.safe("  a/b:c\nd  "), "a b c d")
    }

    func testAFileKnownByItsIdLeavesUnderAPlainName() throws {
        let source = directory.appendingPathComponent("\(UUID().uuidString).jpg")
        try Data("picture".utf8).write(to: source)
        let named = OversizedShareVia.named(source, as: "Photo")
        addTeardownBlock { try? FileManager.default.removeItem(at: named.deletingLastPathComponent()) }
        XCTAssertEqual(named.lastPathComponent, "Photo.jpg")
        XCTAssertTrue(ShareTemporaries.isShareFolder(named.deletingLastPathComponent().lastPathComponent), "so it is cleared later")
        XCTAssertEqual(try Data(contentsOf: named), Data("picture".utf8))
    }

    // MARK: - The routes

    func testBothShareScreensMakeTheCopyAndTheAppClearsAtLaunch() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("MOTIVO")
        func source(_ name: String) throws -> String {
            try String(contentsOf: root.appendingPathComponent(name), encoding: .utf8)
        }
        // The share screen: a video never reaches the route that hands a file over as it is.
        let flow = try source("ConnectedAttachmentShareUI.swift")
        let start = try XCTUnwrap(flow.range(of: "private func shareOutside(measured: URL? = nil) {"))
        let body = String(flow[start.lowerBound...].prefix(2_400))
        let video = try XCTUnwrap(body.range(of: "Self.kind(forMIMEType: item.mimeType) == .video {"))
        let asItIs = try XCTUnwrap(body.range(of: "OversizedShareVia.fileForOutsideShare("))
        XCTAssertLessThan(video.lowerBound, asItIs.lowerBound)
        let branch = String(body[video.lowerBound..<asItIs.lowerBound])
        XCTAssertTrue(branch.contains("shareVideoOutside(url, name: item.memberName)\n            return\n        }\n        do {"),
                      "and returns before the as-it-is route")
        let made = try XCTUnwrap(flow.range(of: "private func shareVideoOutside(_ url: URL, name: String) {"))
        let copy = String(flow[made.lowerBound...].prefix(600))
        XCTAssertTrue(copy.contains("let file = try await OutsideVideoShare.file(for: url, name: name)"))
        let failure = try XCTUnwrap(copy.range(of: "} catch {"))
        XCTAssertFalse(copy[failure.upperBound...].contains("onIOSShare"), "nothing leaves when the copy cannot be made")
        XCTAssertTrue(flow.contains("PreparingVideoOverlay { preparingVideo?.cancel(); preparingVideo = nil }"))
        // A photo or recording known only by its file's id leaves under its kind.
        XCTAssertTrue(body.contains("if case .sessionAttachment(let item) = request, item.memberName.isEmpty,"))
        XCTAssertTrue(body.contains("return .file(OversizedShareVia.named(file, as: sessionAttachmentName(for: item)))"))

        // The too-large sheet.
        let sheet = try source("OversizedShare.swift")
        XCTAssertTrue(sheet.contains("if item.kind == .video, let source = item.fileURL {"))
        XCTAssertTrue(sheet.contains("sharingVia = OversizedShareVia(url: try await OutsideVideoShare.file("))
        XCTAssertTrue(sheet.contains("shareViaError = OversizedShareCopy.outsideVideoError(error)"))
        XCTAssertTrue(sheet.contains("ShareTemporaries.clear(olderThan: keptSeconds)"))

        XCTAssertTrue(try source("MOTIVOApp.swift").contains("ShareTemporaries.clear()"))
    }
}
