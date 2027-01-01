//
//  ConnectedVideoPublishTests.swift
//  MOTIVOTests
//
//  C-75. A shared entry's video goes to the Feed as a prepared copy, made
//  at upload. The copy is what is uploaded, never the original. A video
//  whose copy is refused for good stops the entry, the person is told
//  which video and why, and the copy is not made again on every flush. An
//  interrupted copy is simply made again.
//
//  The copy is replaced by a seam, so no real video is needed; the copy
//  itself is tested in VideoShareCopyTests.
//
//  SYNTHETIC ONLY: loopback stub, synthetic owner and token, a disposable
//  Session, attachment and scratch file. No personal media.
//

import XCTest
import CoreData
@testable import Etudes

@MainActor
final class ConnectedVideoPublishTests: XCTestCase {
    private var queue: SessionSyncQueue { SessionSyncQueue.shared }
    private var ctx: NSManagedObjectContext { PersistenceController.shared.container.viewContext }
    private let owner = QueueStubFixture.ownerUID
    private var created: [UUID] = []
    private var scratch: [URL] = []
    private var privacyKeys: [(UUID, URL)] = []
    /// How many times a copy was asked for.
    private var copies = 0

    override func setUp() async throws {
        try await super.setUp()
        QueueStubFixture.connect()
        try LocalStackSupport.requireRealBackend(baseURL: QueueStubServer.baseURL.absoluteString)
        queue.clear()
        HTTPBackendPublishService.videoCopyRefusals = [:]
        copies = 0
    }

    override func tearDown() async throws {
        QueueStubFixture.attachTimeline(to: self)
        HTTPBackendPublishService.unitTestConnectedVideoCopy = nil
        HTTPBackendPublishService.videoCopyRefusals = [:]
        QueueStubServer.releaseAll()
        queue.clear()
        let fetch = NSFetchRequest<NSManagedObject>(entityName: "Session")
        for id in created {
            fetch.predicate = NSPredicate(format: "id == %@", id as CVarArg)
            if let o = (try? ctx.fetch(fetch))?.first { ctx.delete(o) }
        }
        try? ctx.save()
        created = []
        for (id, url) in privacyKeys { AttachmentPrivacy.setPrivate(id: id, url: url, true) }
        privacyKeys = []
        for f in scratch { try? FileManager.default.removeItem(at: f) }
        scratch = []
        QueueStubFixture.disconnect()
        try await super.tearDown()
    }

    private func copy(_ result: Result<Int, VideoShareCopy.Failure>) {
        HTTPBackendPublishService.unitTestConnectedVideoCopy = { [weak self] _ in
            self?.copies += 1
            return result
        }
    }

    /// A shared entry with one share-enabled video, queued. The file is not
    /// a real video; the seam stands in for its copy.
    private func queuedEntryWithVideo(ext: String = "mov") throws -> (post: UUID, video: UUID, file: URL) {
        try queuedEntry(kind: "video", ext: ext, data: Data("the original, which must never be sent".utf8))
    }

    private func queuedEntry(kind: String, ext: String, data: Data) throws -> (post: UUID, video: UUID, file: URL) {
        let sid = UUID(), aid = UUID(), post = UUID()
        let s = NSEntityDescription.insertNewObject(forEntityName: "Session", into: ctx)
        s.setValue(sid, forKey: "id")
        s.setValue(Date(), forKey: "timestamp")
        s.setValue("c75 fixture", forKey: "title")
        s.setValue(true, forKey: "isPublic")
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let url = docs.appendingPathComponent("\(aid.uuidString).\(ext)")
        try data.write(to: url)
        scratch.append(url)
        let a = NSEntityDescription.insertNewObject(forEntityName: "Attachment", into: ctx)
        a.setValue(aid, forKey: "id")
        a.setValue(Date(), forKey: "createdAt")
        a.setValue(url.path, forKey: "fileURL")
        a.setValue(kind, forKey: "kind")
        a.setValue(s, forKey: "session")
        try ctx.save()
        AttachmentPrivacy.setPrivate(id: aid, url: url, false)
        privacyKeys.append((aid, url))
        created.append(sid)
        XCTAssertTrue(queue.enqueue(SessionSyncQueue.PostPublishPayload(
            id: post, sessionID: sid, sessionTimestamp: nil, title: "c75",
            durationSeconds: 60, activityType: nil, activityDetail: nil,
            instrumentLabel: nil, mood: nil, effort: nil, isPublic: true
        ).withOwner(owner)))
        return (post, aid, url)
    }

    private func uploads(since start: Int) -> [String] {
        Array(QueueStubServer.arrivals.dropFirst(start)).filter { $0.hasPrefix("POST OBJ") }
    }

    // MARK: The copy is what goes

    func testTheCopyIsUploadedAsMP4AndTheOriginalIsNot() async throws {
        copy(.success(1_000))
        let start = QueueStubServer.arrivals.count
        let entry = try queuedEntryWithVideo(ext: "mov")
        await queue.flushNow()

        XCTAssertEqual(copies, 1)
        XCTAssertTrue(QueueStubServer.hasRow(entry.post))
        XCTAssertFalse(queue.items.contains { $0.id == entry.post }, "sent and acknowledged")
        XCTAssertEqual(uploads(since: start), [QueueStubServer.objectKey("POST", "\(entry.video.uuidString).mp4")],
                       "one object, under the copy's own type")
        XCTAssertTrue(FileManager.default.fileExists(atPath: entry.file.path), "the original is still in the journal")
        let left = try FileManager.default.contentsOfDirectory(atPath: FileManager.default.temporaryDirectory.path)
            .filter { $0.hasPrefix("EtudesConnectedVideo-\(entry.video.uuidString)") }
        XCTAssertEqual(left, [], "the copy does not outlive the upload")
    }

    // MARK: Photos (C-75 step 5)

    func testAPhotoGoesAsItsCopyAndTheJournalsFileIsUntouched() async throws {
        let made = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).jpg")
        try PhotoFixture.write(.jpeg, to: made)
        scratch.append(made)
        let original = try Data(contentsOf: made)
        let start = QueueStubServer.arrivals.count
        let entry = try queuedEntry(kind: "image", ext: "jpg", data: original)
        await queue.flushNow()

        XCTAssertTrue(QueueStubServer.hasRow(entry.post))
        XCTAssertFalse(queue.items.contains { $0.id == entry.post }, "sent and acknowledged")
        XCTAssertEqual(uploads(since: start), [QueueStubServer.objectKey("POST", "\(entry.video.uuidString).jpg")])
        XCTAssertEqual(try Data(contentsOf: entry.file), original, "the journal's photo still carries what it carried")
        XCTAssertTrue(PhotoShareCopy.problems(in: entry.file).contains("{GPS}"))
        let left = try FileManager.default.contentsOfDirectory(atPath: FileManager.default.temporaryDirectory.path)
            .filter { $0.hasPrefix("EtudesConnectedPhoto-\(entry.video.uuidString)") }
        XCTAssertEqual(left, [], "the copy does not outlive the upload")
    }

    func testAPhotoThatCannotBeCopiedStopsTheEntryAndSaysSo() async throws {
        let start = QueueStubServer.arrivals.count
        let entry = try queuedEntry(kind: "image", ext: "jpg", data: Data("not a photo".utf8))
        await queue.flushNow()

        XCTAssertEqual(uploads(since: start), [], "the original is never the fallback")
        XCTAssertFalse(QueueStubServer.hasRow(entry.post), "and the entry is not published without it")
        XCTAssertTrue(queue.items.contains { $0.id == entry.post }, "it stays queued")
        let notice = try XCTUnwrap(queue.currentStuckRecordingNotice)
        XCTAssertEqual(notice.attachmentID, entry.video)
        XCTAssertEqual(notice.reason, .cannotPrepare)
        XCTAssertTrue(notice.isPhoto)
        XCTAssertFalse(notice.isVideo)
    }

    /// Codex, 2027-01-01: a 45.8 MB JPEG came out at 58.7 MB, and the
    /// entry was published without it with nothing said.
    func testAPhotoWhoseCopyIsOverTheLimitStopsTheEntryUntilThePersonChooses() async throws {
        let made = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).png")
        try PhotoFixture.writeNoise(megapixels: 18, to: made)
        scratch.append(made)
        let start = QueueStubServer.arrivals.count
        let entry = try queuedEntry(kind: "image", ext: "png", data: try Data(contentsOf: made))
        await queue.flushNow()

        XCTAssertEqual(uploads(since: start), [])
        XCTAssertFalse(QueueStubServer.hasRow(entry.post), "not published without the photo unasked")
        XCTAssertTrue(queue.items.contains { $0.id == entry.post })
        let notice = try XCTUnwrap(queue.currentStuckRecordingNotice)
        XCTAssertEqual(notice.reason, .tooLarge)
        XCTAssertTrue(notice.isPhoto)
        let left = try FileManager.default.contentsOfDirectory(atPath: FileManager.default.temporaryDirectory.path)
            .filter { $0.hasPrefix("EtudesConnectedPhoto-\(entry.video.uuidString)") }
        XCTAssertEqual(left, [], "the refused copy is not kept")

        // Share Without It is the consent to leave it out.
        XCTAssertTrue(queue.shareWithoutStuckRecording(notice))
        await queue.flushNow()
        XCTAssertTrue(QueueStubServer.hasRow(entry.post))
        XCTAssertEqual(uploads(since: start), [], "and the photo was never sent")
    }

    // MARK: Refused for good

    func testAVideoThatIsTooLongStopsTheEntryAndSaysSo() async throws {
        copy(.failure(.tooLong(seconds: 91.5)))
        let start = QueueStubServer.arrivals.count
        let entry = try queuedEntryWithVideo()
        await queue.flushNow()

        XCTAssertFalse(QueueStubServer.hasRow(entry.post), "no row was created")
        XCTAssertEqual(uploads(since: start), [], "and the original was not sent in its place")
        let queued = try XCTUnwrap(queue.items.first { $0.id == entry.post }, "the entry is still queued")
        XCTAssertNil(queued.authorisedOmissions, "nothing was left out for the person")
        let notice = try XCTUnwrap(queue.stuckRecordingNotices.first { $0.id == entry.post })
        XCTAssertEqual(notice.attachmentID, entry.video)
        XCTAssertEqual(notice.reason, .tooLong)
        XCTAssertTrue(notice.isVideo)
    }

    func testARefusedVideoIsNotCopiedAgainOnEveryFlush() async throws {
        copy(.failure(.failedChecks(["hidden picture 3 before, 0 after"])))
        let entry = try queuedEntryWithVideo()
        await queue.flushNow()
        await queue.flushNow()
        await queue.flushNow()

        XCTAssertEqual(copies, 1, "three flushes, one attempt")
        XCTAssertEqual(queue.stuckRecordingNotices.filter { $0.id == entry.post }.count, 1, "and one notice")
        XCTAssertEqual(queue.stuckRecordingNotices.first?.reason, .cannotPrepare)
        XCTAssertFalse(QueueStubServer.hasRow(entry.post))
    }

    func testShareWithoutItThenPublishesTheEntryWithoutTheVideo() async throws {
        copy(.failure(.tooLarge(bytes: Int(ConnectedUploadLimit.bytes) + 1)))
        let start = QueueStubServer.arrivals.count
        let entry = try queuedEntryWithVideo()
        await queue.flushNow()
        let notice = try XCTUnwrap(queue.stuckRecordingNotices.first { $0.id == entry.post })
        XCTAssertEqual(notice.reason, .tooLarge)

        XCTAssertTrue(queue.shareWithoutStuckRecording(notice))
        await queue.flushNow()
        XCTAssertTrue(QueueStubServer.hasRow(entry.post), "published without it")
        XCTAssertEqual(uploads(since: start), [])
        XCTAssertTrue(FileManager.default.fileExists(atPath: entry.file.path))
    }

    // MARK: Interrupted, or no room

    func testAnInterruptedCopyKeepsTheEntryQueuedSaysNothingAndIsMadeAgain() async throws {
        copy(.failure(.interrupted))
        let start = QueueStubServer.arrivals.count
        let entry = try queuedEntryWithVideo()
        await queue.flushNow()

        XCTAssertTrue(queue.items.contains { $0.id == entry.post }, "still queued")
        XCTAssertTrue(queue.stuckRecordingNotices.isEmpty, "nothing is wrong with the video")
        XCTAssertFalse(QueueStubServer.hasRow(entry.post))
        XCTAssertEqual(uploads(since: start), [])

        copy(.success(1_000))
        await queue.flushNow()
        XCTAssertEqual(copies, 2, "made again")
        XCTAssertTrue(QueueStubServer.hasRow(entry.post))
        XCTAssertFalse(queue.items.contains { $0.id == entry.post })
    }

    func testNoRoomIsSaidOnceAndTriedAgain() async throws {
        copy(.failure(.storageFull))
        let entry = try queuedEntryWithVideo()
        await queue.flushNow()
        XCTAssertEqual(queue.stuckRecordingNotices.first { $0.id == entry.post }?.reason, .storageFull)

        copy(.success(1_000))
        await queue.flushNow()
        XCTAssertEqual(copies, 2, "space can be freed while the app is open")
        XCTAssertTrue(QueueStubServer.hasRow(entry.post))
    }

    // MARK: Wording

    func testTheNoticeSaysWhatWentWrong() {
        typealias Copy = StuckRecordingCopy
        XCTAssertEqual(Copy.title(name: "Bass line", reason: .tooLong, isVideo: true), "“Bass line” is too long to share.")
        XCTAssertEqual(Copy.title(name: "", reason: .tooLong, isVideo: true), "A video is too long to share.")
        XCTAssertEqual(Copy.title(name: "", reason: .tooLarge, isVideo: true), "A video is too large to share.")
        XCTAssertEqual(Copy.title(name: " ", reason: .cannotPrepare, isVideo: true), "A video couldn’t be prepared for sharing.")
        XCTAssertEqual(Copy.title(name: "Bass line", reason: .storageFull, isVideo: true), "Not enough storage to share “Bass line”.")
        XCTAssertEqual(Copy.title(name: "", reason: .storageFull, isVideo: true), "Not enough storage to share a video.")
        XCTAssertEqual(Copy.message(reason: .tooLong, isVideo: true), "Connected videos can be up to 1:15. Open the entry to trim it.")
        XCTAssertNil(Copy.message(reason: .tooLarge, isVideo: false), "a recording's notice is as it was")
        XCTAssertEqual(Copy.title(name: "Evening take"), "“Evening take” is too large to share.")
    }

    func testEveryRefusalHasAReasonAndNoneIsTemporary() {
        typealias Service = HTTPBackendPublishService
        let id = UUID()
        XCTAssertEqual(Service.stuckVideo(.tooLong(seconds: 80), id: id, name: "").reason, .tooLong)
        let large = Service.stuckVideo(.tooLarge(bytes: 60_000_000), id: id, name: "A")
        XCTAssertEqual(large.reason, .tooLarge)
        XCTAssertEqual(large.bytes, 60_000_000)
        XCTAssertEqual(large.name, "A")
        XCTAssertTrue(large.isVideo)
        XCTAssertEqual(Service.stuckVideo(.storageFull, id: id, name: "").reason, .storageFull)
        for failure in [VideoShareCopy.Failure.noPicture, .soundUnusable("x"), .failedChecks(["y"]), .couldNotPrepare("z")] {
            XCTAssertEqual(Service.stuckVideo(failure, id: id, name: "").reason, .cannotPrepare)
        }
    }
}
