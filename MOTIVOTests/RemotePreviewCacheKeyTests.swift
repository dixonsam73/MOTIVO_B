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
}
