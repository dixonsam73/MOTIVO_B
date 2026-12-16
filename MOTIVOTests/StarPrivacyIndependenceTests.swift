//
//  StarPrivacyIndependenceTests.swift
//  MOTIVOTests
//
//  C-270: the star chooses the thumbnail and the eye chooses privacy. Neither
//  changes the other, in the editors, at save, or in the viewer.
//

import XCTest
import CoreData
@testable import Etudes

@MainActor
final class StarPrivacyIndependenceTests: XCTestCase {

    private var moc: NSManagedObjectContext!

    override func setUp() async throws {
        try await super.setUp()
        let model = try XCTUnwrap(NSManagedObjectModel.mergedModel(from: [Bundle(for: PersistenceController.self)]))
        let coordinator = NSPersistentStoreCoordinator(managedObjectModel: model)
        try coordinator.addPersistentStore(ofType: NSInMemoryStoreType, configurationName: nil, at: nil, options: nil)
        moc = NSManagedObjectContext(concurrencyType: .mainQueueConcurrencyType)
        moc.persistentStoreCoordinator = coordinator
    }

    override func tearDown() async throws {
        moc = nil
        try await super.tearDown()
    }

    private func attachment(_ kind: String, starred: Bool) -> Attachment {
        let a = Attachment(context: moc)
        a.setValue(UUID(), forKey: "id")
        a.setValue(Date(), forKey: "createdAt")
        a.setValue(kind, forKey: "kind")
        a.setValue(starred, forKey: "isThumbnail")
        return a
    }

    // MARK: - The Journal row: the four combinations

    func testStarredPrivateIsTheJournalThumbnail() {
        let sharedPhoto = attachment("image", starred: false)
        let privateStar = attachment("audio", starred: true)
        let pick = pickJournalThumbnail(from: [sharedPhoto, privateStar], shared: [sharedPhoto])
        XCTAssertEqual(pick, privateStar)
    }

    func testStarredSharedIsTheJournalThumbnail() {
        let photo = attachment("image", starred: false)
        let star = attachment("video", starred: true)
        XCTAssertEqual(pickJournalThumbnail(from: [photo, star], shared: [photo, star]), star)
    }

    func testWithNoStarTheJournalFallsBackToSharedAttachments() {
        let privatePhoto = attachment("image", starred: false)
        let sharedVideo = attachment("video", starred: false)
        XCTAssertEqual(pickJournalThumbnail(from: [privatePhoto, sharedVideo], shared: [sharedVideo]), sharedVideo)
        XCTAssertNil(pickJournalThumbnail(from: [privatePhoto], shared: []))
    }

    /// The owner's own Feed row chooses among shared attachments only, so a
    /// private star is passed over for the fallback.
    func testPrivateStarIsNotTheFeedThumbnail() {
        let sharedAudio = attachment("audio", starred: false)
        let sharedPhoto = attachment("image", starred: false)
        _ = attachment("video", starred: true) // private: not in the shared list
        XCTAssertEqual(pickFavoriteAttachment(from: [sharedAudio, sharedPhoto]), sharedPhoto)
    }

    func testSharedStarIsTheFeedThumbnailAcrossKinds() {
        let photo = attachment("image", starred: false)
        let star = attachment("audio", starred: true)
        XCTAssertEqual(pickFavoriteAttachment(from: [photo, star]), star)
    }

    // MARK: - What a follower's Feed shows

    private func refs(_ entries: [[String: Any]]) -> [BackendSessionViewModel.BackendAttachmentRef] {
        BackendSessionViewModel.parseAttachmentDictArray(entries)
    }

    private func entry(_ kind: String, _ name: String, star: Bool = false) -> [String: Any] {
        var e: [String: Any] = ["kind": kind, "bucket": "attachments", "path": "users/u/p/\(name)"]
        if star { e[BackendSessionViewModel.thumbnailKey] = "true" }
        return e
    }

    func testFollowerSeesTheStarredAttachmentOverAnEarlierPhoto() {
        let list = refs([entry("image", "a.jpg"), entry("video", "b.mp4", star: true), entry("audio", "c.m4a")])
        XCTAssertEqual(BackendSessionViewModel.feedThumbnail(from: list)?.path, "users/u/p/b.mp4")
    }

    func testFollowerSeesAStarredRecordingOverPhotoAndVideo() {
        let list = refs([entry("image", "a.jpg"), entry("video", "b.mp4"), entry("audio", "c.m4a", star: true)])
        XCTAssertEqual(BackendSessionViewModel.feedThumbnail(from: list)?.path, "users/u/p/c.m4a")
    }

    /// A private or oversized star is never in the published list, so the
    /// existing fallback applies: first photo, then video, then anything.
    func testWithNoMarkTheFeedFallsBackAsBefore() {
        XCTAssertEqual(BackendSessionViewModel.feedThumbnail(
            from: refs([entry("audio", "c.m4a"), entry("video", "b.mp4"), entry("image", "a.jpg")]))?.path, "users/u/p/a.jpg")
        XCTAssertEqual(BackendSessionViewModel.feedThumbnail(
            from: refs([entry("audio", "c.m4a"), entry("video", "b.mp4")]))?.path, "users/u/p/b.mp4")
        XCTAssertEqual(BackendSessionViewModel.feedThumbnail(from: refs([entry("audio", "c.m4a")]))?.path, "users/u/p/c.m4a")
        XCTAssertNil(BackendSessionViewModel.feedThumbnail(from: []))
    }

    /// The mark is a string, because the whole list decodes as strings: any
    /// other type would stop an older build reading the post at all.
    func testTheMarkIsWrittenAsAStringOnlyForAnUploadedStar() throws {
        let entries: [[String: String]] = [["kind": "image", "bucket": "attachments", "path": "p", "thumbnail": "true"]]
        let data = try JSONSerialization.data(withJSONObject: entries)
        XCTAssertNoThrow(try JSONDecoder().decode([[String: String]].self, from: data))

        let shim = code("BackendShim.swift")
        XCTAssertTrue(shim.contains("ref[BackendSessionViewModel.thumbnailKey] = \"true\""))
        let loop = try XCTUnwrap(shim.range(of: "uploadLoop: for (item, prepared) in included"))
        let mark = try XCTUnwrap(shim.range(of: "if item.isThumbnail"))
        let skip = try XCTUnwrap(shim.range(of: "skippedOversizedCount += 1"))
        XCTAssertTrue(loop.lowerBound < mark.lowerBound && mark.lowerBound < skip.lowerBound,
                      "the mark is written only on the uploaded branch, never for a skipped attachment")
        let load = try body(of: "private func loadIncludedAttachments", in: "BackendShim.swift", length: 1600)
        XCTAssertTrue(load.contains("if AttachmentPrivacy.isPrivate(id: id, url: url) { continue }"),
                      "a private attachment, starred or not, is never published")
    }

    // MARK: - A republished post replaces what the row held (Codex audit)

    private typealias Lane = RemotePostAttachmentMetaCache

    /// The starred recording was made private and the post republished with
    /// an empty list: no thumbnail and no count, whatever was held before.
    func testAnEmptyListClearsTheEarlierThumbnail() {
        let before = Lane.resolve(refs: refs([entry("audio", "c.m4a", star: true)]), updatedAt: "t1", cached: nil)
        XCTAssertTrue(before.hasAny)
        let after = Lane.resolve(refs: [], updatedAt: "t2", cached: before)
        XCTAssertEqual(after, Lane.Meta(fav: nil, extraCount: 0, hasAny: false, updatedAt: "t2"))
    }

    /// Same number of attachments, different list: the new list decides.
    func testANewListOfTheSameSizeReplacesTheOld() {
        let before = Lane.resolve(refs: refs([entry("image", "a.jpg"), entry("video", "b.mp4", star: true)]),
                                  updatedAt: "t1", cached: nil)
        XCTAssertEqual(before.fav?.path, "users/u/p/b.mp4")
        let moved = Lane.resolve(refs: refs([entry("image", "a.jpg", star: true), entry("video", "b.mp4")]),
                                 updatedAt: "t2", cached: before)
        XCTAssertEqual(moved.fav?.path, "users/u/p/a.jpg")
        let swapped = Lane.resolve(refs: refs([entry("image", "a.jpg"), entry("audio", "d.m4a")]),
                                   updatedAt: "t3", cached: before)
        XCTAssertEqual(swapped.fav?.path, "users/u/p/a.jpg")
        XCTAssertEqual(swapped.extraCount, 1)
    }

    /// While the list is not known, what was held is reused for the same
    /// edit of the post only. For a newer edit it is never used.
    func testHeldMetadataIsOnlyReusedForTheSameEdit() {
        let held = Lane.resolve(refs: refs([entry("audio", "c.m4a", star: true)]), updatedAt: "t1", cached: nil)
        XCTAssertEqual(Lane.resolve(refs: nil, updatedAt: "t1", cached: held), held)
        let newer = Lane.resolve(refs: nil, updatedAt: "t2", cached: held)
        XCTAssertNil(newer.fav)
        XCTAssertFalse(newer.hasAny)
    }

    // MARK: - A preview that cannot be had (Codex audit)

    private func unavailable(_ paths: Set<String>) -> (BackendSessionViewModel.BackendAttachmentRef) -> Bool {
        { paths.contains($0.path) }
    }

    func testAnUnavailableStarFallsBackToASharedPhoto() {
        let list = refs([entry("audio", "c.m4a"), entry("image", "a.jpg"), entry("video", "b.mp4", star: true)])
        XCTAssertEqual(BackendSessionViewModel.feedThumbnail(from: list, isUnavailable: unavailable([]))?.path,
                       "users/u/p/b.mp4", "the starred attachment is tried first")
        XCTAssertEqual(BackendSessionViewModel.feedThumbnail(
            from: list, isUnavailable: unavailable(["users/u/p/b.mp4"]))?.path, "users/u/p/a.jpg")
        XCTAssertEqual(BackendSessionViewModel.feedThumbnail(
            from: list, isUnavailable: unavailable(["users/u/p/b.mp4", "users/u/p/a.jpg"]))?.path,
            "users/u/p/c.m4a", "a recording keeps its waveform")
    }

    /// Every attachment is tried once at most, and with none left the row
    /// stays on its first choice.
    func testTheFallbackEndsOnTheFirstChoice() {
        let list = refs([entry("image", "a.jpg"), entry("video", "b.mp4", star: true)])
        XCTAssertEqual(BackendSessionViewModel.feedThumbnailOrder(from: list).map(\.path),
                       ["users/u/p/b.mp4", "users/u/p/a.jpg"])
        XCTAssertEqual(BackendSessionViewModel.feedThumbnail(
            from: list, isUnavailable: { _ in true })?.path, "users/u/p/b.mp4")
    }

    func testOnlyALastingRefusalMakesAPreviewUnavailable() {
        XCTAssertTrue(RemotePreviewUnavailable.isUnavailable(httpStatus: 404))
        XCTAssertTrue(RemotePreviewUnavailable.isUnavailable(httpStatus: 400))
        for status in [200, 401, 408, 429, 500, 503] {
            XCTAssertFalse(RemotePreviewUnavailable.isUnavailable(httpStatus: status), "\(status) is still loading")
        }
        XCTAssertFalse(RemotePreviewUnavailable.isUnavailable(signingError: URLError(.notConnectedToInternet)))
        XCTAssertFalse(RemotePreviewUnavailable.isUnavailable(signingError: NetworkManager.NetworkError.transportError("x")))
        XCTAssertTrue(RemotePreviewUnavailable.isUnavailable(
            signingError: NetworkManager.NetworkError.httpError(status: 404, body: nil)))
    }

    /// Not asked for again while held, tried again after five minutes, and
    /// an older edit's key never stands for the current one.
    func testAnUnavailablePreviewIsHeldThenRetried() {
        let store = RemotePreviewUnavailable()
        let id = UUID()
        let old = RemotePreviewCache.key(postID: id, bucket: "attachments", path: "p", postUpdatedAt: "t1")
        let new = RemotePreviewCache.key(postID: id, bucket: "attachments", path: "p", postUpdatedAt: "t2")
        let now = Date()
        store.mark(old, now: now)
        XCTAssertTrue(store.contains(old, now: now.addingTimeInterval(60)))
        XCTAssertFalse(store.contains(new, now: now), "a late result for an older edit does not touch the current post")
        XCTAssertFalse(store.contains(old, now: now.addingTimeInterval(RemotePreviewUnavailable.lifetime + 1)))
    }

    func testFeedRowAndPrewarmMakeTheSameChoice() {
        for file in ["ContentViewRemotePostRowTwin.swift", "ContentView.swift"] {
            XCTAssertTrue(code(file).contains("RemotePreviewUnavailable.shared.contains("), file)
        }
        let row = code("ContentViewRemotePostRowTwin.swift")
        XCTAssertTrue(row.contains("post.attachments == nil ? nil : model.attachmentRefs"),
                      "only a list that is not known may fall back to held metadata")
        XCTAssertFalse(row.contains("cached.hasAny { return true }"))
    }

    // MARK: - Saving keeps the member's privacy choice

    private var sourceRoot: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("MOTIVO")
    }

    private func code(_ file: String) -> String {
        let raw = (try? String(contentsOf: sourceRoot.appendingPathComponent(file), encoding: .utf8)) ?? ""
        return raw.components(separatedBy: .newlines)
            .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }
            .joined(separator: "\n")
    }

    private func body(of function: String, in file: String, length: Int = 1200) throws -> String {
        let s = code(file)
        let start = try XCTUnwrap(s.range(of: function), "\(file): \(function) not found")
        return String(s[start.lowerBound...].prefix(length))
    }

    /// Review used to mark the chosen thumbnail shared after every save.
    func testReviewSaveDoesNotShareTheStarredAttachment() throws {
        let s = code("PostRecordDetailsView+Attachments.swift")
        let finalise = try XCTUnwrap(s.range(of: "func finaliseStagedAttachmentCommit"))
        let rest = String(s[finalise.upperBound...])
        XCTAssertFalse(rest.contains("setPrivate(id: finalID, url: finalURL, false)"),
                       "saving must not make the starred attachment shared")
        XCTAssertTrue(rest.contains("migratePrivacy("), "the staged privacy choice is still carried to the saved attachment")
    }

    func testReviewStarDoesNotWritePrivacy() throws {
        let toggle = try body(of: "func toggleThumbnail(", in: "PostRecordDetailsView+Attachments.swift", length: 300)
        XCTAssertFalse(toggle.contains("setPrivate"))
    }

    /// The entry editor: no star handler writes privacy, no eye handler clears
    /// the star, and a private star survives reopening.
    func testEntryEditorKeepsStarAndPrivacyApart() {
        for file in ["AddEditSessionView.swift", "AddEditSessionView+Attachments.swift"] {
            let s = code(file)
            XCTAssertFalse(s.contains("setPrivate(id: att.id, url: fileURL, false)"),
                           "\(file): starring must not make an attachment shared")
            XCTAssertFalse(s.contains("if newPriv, selectedThumbnailID =="),
                           "\(file): making an attachment private must not remove its star")
        }
        let preload = code("AddEditSessionView+Attachments.swift")
        XCTAssertFalse(preload.contains("if !isPrivate(id: id, url: resolvedURL)"),
                       "a private star must still be shown when the entry is reopened")
    }

    /// Both controls stay visible together.
    func testTheEyeIsNotHiddenByTheStar() {
        XCTAssertFalse(code("EntryEditorControls.swift").contains("canChoosePrivacy && !thumbnail"))
        XCTAssertFalse(code("AddEditSessionView.swift").contains(".opacity((selectedThumbnailID == att.id) ? 0 : 1)"))
        XCTAssertFalse(code("PostRecordDetailsView+Attachments.swift").contains(".opacity(isThumbnail ? 0 : 1)"))
        let detail = code("SessionDetailView.swift")
        XCTAssertFalse(detail.contains("!isStarred && !isPrivateAttachment"))
        XCTAssertFalse(detail.contains("!isThumb && !AttachmentPrivacy"))
    }

    func testTheViewerKeepsStarAndPrivacyApart() throws {
        let s = code("AttachmentViewerView.swift")
        let favourite = try body(of: "private func optimisticIsFavourite", in: "AttachmentViewerView.swift", length: 400)
        XCTAssertFalse(favourite.contains("optimisticIsPrivate"), "a private attachment can show its star")
        let star = try XCTUnwrap(s.range(of: "let isFavNow = optimisticIsFavourite(url)"))
        XCTAssertFalse(String(s[star.upperBound...].prefix(700)).contains("onTogglePrivacy"),
                       "the viewer's star must not change privacy")
        let eye = try XCTUnwrap(s.range(of: "let wasPrivate = optimisticIsPrivate(url)"))
        XCTAssertFalse(String(s[eye.upperBound...].prefix(300)).contains("onFavourite"),
                       "the viewer's eye must not remove the star")
    }

    /// The timer keeps a chosen photo whatever its privacy when it restores.
    func testTheTimerDoesNotDropAPrivateStar() {
        let s = code("PracticeTimerView.swift")
        XCTAssertFalse(s.contains("AttachmentPrivacy.isPrivate(id: sel"))
        XCTAssertFalse(s.contains("func toggleThumbnailForImage"))
    }
}
