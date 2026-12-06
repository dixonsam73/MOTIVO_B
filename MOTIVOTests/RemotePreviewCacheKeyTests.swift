import XCTest
@testable import Etudes

/// C-204, seen 2026-11-29: a shared manuscript sketch was edited and shared
/// again, and the follower's device went on showing the old picture until
/// Études was restarted. An edited attachment is uploaded again under the
/// same storage path, and the picture caches went by the path alone.
final class RemotePreviewCacheKeyTests: XCTestCase {

    private let post = UUID()

    func testAnEditedPostGetsItsPicturesAgain() {
        let before = RemotePreviewCache.key(postID: post, bucket: "attachments", path: "u/p/a.jpg",
                                            postUpdatedAt: "2026-11-29T14:10:00Z")
        let after = RemotePreviewCache.key(postID: post, bucket: "attachments", path: "u/p/a.jpg",
                                           postUpdatedAt: "2026-11-29T14:12:30Z")
        XCTAssertNotEqual(before, after, "the same path after an edit is another picture")
    }

    func testAnUnchangedPostKeepsItsCachedPictures() {
        let one = RemotePreviewCache.key(postID: post, bucket: "attachments", path: "u/p/a.jpg",
                                         postUpdatedAt: "2026-11-29T14:10:00Z")
        let two = RemotePreviewCache.key(postID: post, bucket: "attachments", path: "u/p/a.jpg",
                                         postUpdatedAt: "2026-11-29T14:10:00Z")
        XCTAssertEqual(one, two)
        // A post with no edit time still has one stable key.
        XCTAssertEqual(RemotePreviewCache.key(postID: post, bucket: "b", path: "p", postUpdatedAt: nil),
                       RemotePreviewCache.key(postID: post, bucket: "b", path: "p", postUpdatedAt: nil))
    }

    func testAnotherPostOrPathIsStillAnotherPicture() {
        let base = RemotePreviewCache.key(postID: post, bucket: "attachments", path: "u/p/a.jpg", postUpdatedAt: "t")
        XCTAssertNotEqual(base, RemotePreviewCache.key(postID: UUID(), bucket: "attachments", path: "u/p/a.jpg", postUpdatedAt: "t"))
        XCTAssertNotEqual(base, RemotePreviewCache.key(postID: post, bucket: "attachments", path: "u/p/b.jpg", postUpdatedAt: "t"))
    }

    /// The feed row, the feed's prewarm and the entry page of someone else's
    /// post all go by the post's edit time. A site that went by the path
    /// alone would fail silently as a stale picture.
    func testEveryPlaceThatCachesASharedPictureGoesByThePostsEditTime() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        func source(_ name: String) throws -> String {
            try String(contentsOf: root.appendingPathComponent("MOTIVO/\(name)"), encoding: .utf8)
        }
        let row = try source("ContentViewRowSupport.swift")
        XCTAssertTrue(row.contains("RemotePreviewCache.key(postID: postID, bucket: ref.bucket, path: ref.path, postUpdatedAt: postUpdatedAt)"))
        XCTAssertTrue(try source("ContentViewRemotePostRowTwin.swift")
            .contains("RemoteAttachmentPreview(ref: fav, postID: post.id, postUpdatedAt: post.updatedAt)"))
        let feed = try source("ContentView.swift")
        XCTAssertTrue(feed.contains("RemotePreviewCache.key(postID: post.id, bucket: fav.bucket, path: fav.path, postUpdatedAt: post.updatedAt)"))
        XCTAssertFalse(feed.contains("\"feedThumb|"), "no second copy of the key")
        let page = try source("BackendSessionDetailView.swift")
        XCTAssertTrue(page.contains("\"\\(bucket)|\\(path)|\\(postUpdatedAt ?? \"\")\" as NSString"))
        XCTAssertEqual(page.components(separatedBy: "postUpdatedAt: model.updatedAtRaw").count - 1,
                       page.components(separatedBy: "BackendThumbCell(").count - 1,
                       "every thumb cell on the page is given the post's edit time")
    }

    // MARK: - The publisher moves the post's edit time (found 2026-12-06)

    /// The first fix keyed followers' caches on the post's `updated_at`,
    /// but nothing ever changed it after the post was created: on Device A
    /// an edited sketch still needed a restart. The server showed the file
    /// re-uploaded and the post's `updated_at` unmoved. The publisher now
    /// writes it with the attachment references, which every publish does.
    func testPublishingAPostsAttachmentsMovesItsEditTime() throws {
        let refs = [["kind": "image", "bucket": "attachments", "path": "owner/POST/ATT.jpg"]]
        let first = Date(timeIntervalSince1970: 1_800_000_000)
        let later = first.addingTimeInterval(40)

        let a = HTTPBackendPublishService.attachmentsPatchPayload(refs: refs, now: first)
        let b = HTTPBackendPublishService.attachmentsPatchPayload(refs: refs, now: later)
        XCTAssertEqual(a["attachments"] as? [[String: String]], refs)
        XCTAssertEqual(b["attachments"] as? [[String: String]], refs, "the same references, as after an edit")
        let stampA = try XCTUnwrap(a["updated_at"] as? String)
        let stampB = try XCTUnwrap(b["updated_at"] as? String)
        XCTAssertNotEqual(stampA, stampB, "the edit time is what tells the two publishes apart")
        XCTAssertNotNil(Self.fractional.date(from: stampA), "a timestamp the server accepts")

        // So a follower's cache key changes with it.
        let id = UUID()
        XCTAssertNotEqual(RemotePreviewCache.key(postID: id, bucket: "attachments", path: "owner/POST/ATT.jpg", postUpdatedAt: stampA),
                          RemotePreviewCache.key(postID: id, bucket: "attachments", path: "owner/POST/ATT.jpg", postUpdatedAt: stampB))

        // Clearing a post's attachments goes the same way.
        XCTAssertNotNil(HTTPBackendPublishService.attachmentsPatchPayload(refs: [])["updated_at"])
    }

    /// Codex, 2026-12-06: the edit time was written to the whole second, so
    /// two publishes 0.7 s apart inside one second carried the same
    /// `updated_at` and a follower kept the first picture.
    func testTwoPublishesInTheSameSecondAreTwoEditTimes() throws {
        let refs = [["kind": "image", "bucket": "attachments", "path": "owner/POST/ATT.jpg"]]
        let first = Date(timeIntervalSince1970: 1_800_000_000.1)
        let later = first.addingTimeInterval(0.7)
        XCTAssertEqual(Int(first.timeIntervalSince1970), Int(later.timeIntervalSince1970), "the same second")

        let stampA = try XCTUnwrap(HTTPBackendPublishService.attachmentsPatchPayload(refs: refs, now: first)["updated_at"] as? String)
        let stampB = try XCTUnwrap(HTTPBackendPublishService.attachmentsPatchPayload(refs: refs, now: later)["updated_at"] as? String)
        XCTAssertNotEqual(stampA, stampB, "0.7 s apart is another edit time")

        let id = UUID()
        XCTAssertNotEqual(RemotePreviewCache.key(postID: id, bucket: "attachments", path: "owner/POST/ATT.jpg", postUpdatedAt: stampA),
                          RemotePreviewCache.key(postID: id, bucket: "attachments", path: "owner/POST/ATT.jpg", postUpdatedAt: stampB))

        // Still ISO 8601 in UTC, which is what the column takes, and the
        // time it names is the time it was given.
        let readA = try XCTUnwrap(Self.fractional.date(from: stampA))
        let readB = try XCTUnwrap(Self.fractional.date(from: stampB))
        XCTAssertTrue(stampA.hasSuffix("Z"))
        XCTAssertEqual(readA.timeIntervalSince1970, first.timeIntervalSince1970, accuracy: 0.001)
        XCTAssertEqual(readB.timeIntervalSince1970, later.timeIntervalSince1970, accuracy: 0.001)
    }

    private static let fractional: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()

    func testTheAttachmentsPatchIsTheOnePayload() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let shim = try String(contentsOf: root.appendingPathComponent("MOTIVO/BackendShim.swift"), encoding: .utf8)
        XCTAssertTrue(shim.contains("let payload = Self.attachmentsPatchPayload(refs: refs)"))
        XCTAssertEqual(shim.components(separatedBy: "patchPostAttachments(postID: payload.id").count - 1, 2,
                       "both ends of a publish, with references and with none, go through it")
    }
}
