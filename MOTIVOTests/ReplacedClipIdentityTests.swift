import XCTest
@testable import Etudes

/// C-282. After Replace the viewer plays a new file. Rename, star, privacy,
/// delete and a further trim must still reach the attachment it opened.
final class ReplacedClipIdentityTests: XCTestCase {
    private let tmp = FileManager.default.temporaryDirectory
    private let docs = URL(fileURLWithPath: "/Documents")

    func testAnUntouchedClipIsKnownByItsOwnURL() {
        let clip = tmp.appendingPathComponent("\(UUID()).m4a")
        XCTAssertEqual(PresenterURLs().url(for: clip), clip)
    }

    /// Timer and Session Review resolve a staged clip from the id in its
    /// file name. A trim export has a random name of its own.
    func testStagedClipKeepsItsIdAcrossRepeatedReplaces() {
        for ext in ["m4a", "mov"] {
            let id = UUID()
            let opened = tmp.appendingPathComponent("\(id).\(ext)")
            var urls = PresenterURLs()
            var playing = opened
            for _ in 0..<3 {
                let next = tmp.appendingPathComponent("viewer-\(UUID()).mp4")
                urls.replace(playing, with: next)
                playing = next
                let known = urls.url(for: playing)
                XCTAssertEqual(known, opened)
                XCTAssertEqual(UUID(uuidString: known.deletingPathExtension().lastPathComponent), id)
            }
        }
    }

    /// Entry editing resolves a saved clip from the list it opened the
    /// viewer with. A replace renames the stored file.
    func testSavedClipIsStillTheOpenedOneAfterItsFileIsRenamed() {
        for name in ["take.m4a", "clip.mp4"] {
            let opened = docs.appendingPathComponent(name)
            let other = docs.appendingPathComponent("other-" + name)
            var urls = PresenterURLs()
            let first = docs.appendingPathComponent("1-" + name)
            let second = docs.appendingPathComponent("2-" + name)
            urls.replace(opened, with: first)
            urls.replace(first, with: second)
            XCTAssertEqual(urls.url(for: second), opened)
            XCTAssertEqual(urls.url(for: other), other, "a neighbour is untouched")
            XCTAssertEqual(urls.url(for: first), first, "the superseded file names nothing")
        }
    }

    func testReplacingAFileInPlaceKeepsItsURL() {
        let clip = docs.appendingPathComponent("take.m4a")
        var urls = PresenterURLs()
        urls.replace(clip, with: clip)
        XCTAssertEqual(urls.url(for: clip), clip)
    }

    /// Session Review and entry editing copy a staged export into their own
    /// file and remove it. The viewer must still have something to play.
    func testTheViewersCopyOutlivesTheExportItCameFrom() throws {
        let export = tmp.appendingPathComponent("\(UUID()).mp4")
        try Data([4, 2]).write(to: export)
        let playing = try XCTUnwrap(AttachmentViewerView.linkedCopy(of: export))
        defer { try? FileManager.default.removeItem(at: playing) }
        try FileManager.default.removeItem(at: export)
        XCTAssertEqual(try Data(contentsOf: playing), Data([4, 2]))
        XCTAssertNil(UUID(uuidString: playing.deletingPathExtension().lastPathComponent),
                     "never mistaken for a staged attachment's own file")
    }

    func testEveryPresenterCallbackUsesTheOpenedURL() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let source = try String(contentsOf: root.appendingPathComponent("MOTIVO/AttachmentViewerView.swift"), encoding: .utf8)
        let viewer = try XCTUnwrap(source.range(of: "private struct MediaPage")).lowerBound
        let body = String(source[..<viewer])
        let raw = try NSRegularExpression(pattern:
            #"\b(onFavourite|onTogglePrivacy|onDelete|isPrivate|isFavourite|titleForURL|automaticTitleForURL|onReplaceAttachment)\?\((?!host\()"#)
        let hits = raw.matches(in: body, range: NSRange(body.startIndex..., in: body)).map {
            String(body[Range($0.range, in: body)!])
        }
        XCTAssertEqual(hits, [], "a callback that names the item by the file being played")
        for call in ["cb(host(target), trimmed, kind)", "cbLegacy(host(target), trimmed)",
                     "cb2(host(url), newURL, globalKind)",
                     "playbackURLForTrimmedCopy(source: host(url)"] {
            XCTAssertTrue(body.contains(call), call)
        }
        let paths = body.components(separatedBy: "case .deferred:")
        XCTAssertEqual(paths.count, 2)
        for path in paths {
            XCTAssertEqual(path.components(separatedBy: "presenterURLs.replace(url, with: finalURL)").count - 1, 1)
        }
        let deferred = try XCTUnwrap(paths.last)
        XCTAssertTrue(deferred.contains("onReplaceAttachment?(host(url), tempURL, globalKind)"))
        XCTAssertFalse(deferred.contains("AttachmentStore.replaceAttachmentFile"), "Only the entry save can replace saved media")
    }

    /// A copy made by Save as new is not in the list the editor opened the
    /// viewer with. Renaming it must still find it.
    func testEntryEditingResolvesACopyMadeInsideTheViewer() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let source = try String(contentsOf: root.appendingPathComponent("MOTIVO/AddEditSessionView+Attachments.swift"), encoding: .utf8)
        XCTAssertEqual(source.components(separatedBy: "viewerAttachmentID_edit(for: url, opened:").count - 1, 3,
                       "video title, audio rename, video rename")
        XCTAssertTrue(source.contains("viewerAttachmentID_edit(for: originalURL, opened:"), "replace")
    }
}
