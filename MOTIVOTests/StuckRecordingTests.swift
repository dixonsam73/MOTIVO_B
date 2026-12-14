//
//  StuckRecordingTests.swift
//  MOTIVOTests
//
//  C-242. A recording's converted copy turns out over the limit at upload.
//  The entry is not published and stays queued; the person is told which
//  recording it is, once, and Share Without It adds that one recording to
//  the queued entry's agreed omissions, only while the notice still
//  describes what is queued.
//
//  The conversion is replaced by a seam that reports any size, so no real
//  recording is needed.
//
//  SYNTHETIC ONLY: loopback stub, synthetic owners and token, a disposable
//  Session, attachment and scratch file. No personal media.
//

import XCTest
import CoreData
@testable import Etudes

@MainActor
final class StuckRecordingTests: XCTestCase {
    private var queue: SessionSyncQueue { SessionSyncQueue.shared }
    private var ctx: NSManagedObjectContext { PersistenceController.shared.container.viewContext }
    private let ownerA = QueueStubFixture.ownerUID
    private let ownerB = "00000000-0000-0000-0000-0000000c2420"
    private let titlesKey = AttachmentTitlePersistenceKeys.legacyAudioTitlesKey
    private var created: [UUID] = []
    private var scratch: [URL] = []
    private var privacyKeys: [(UUID, URL)] = []
    private var titlesBefore: Any?

    override func setUp() async throws {
        try await super.setUp()
        QueueStubFixture.connect()
        try LocalStackSupport.requireRealBackend(baseURL: QueueStubServer.baseURL.absoluteString)
        queue.clear()
        titlesBefore = UserDefaults.standard.object(forKey: titlesKey)
        // Every "conversion" in these tests comes out one byte over the limit.
        HTTPBackendPublishService.unitTestConnectedAudioDerivativeBytes = { _ in Int(ConnectedUploadLimit.bytes) + 1 }
    }

    override func tearDown() async throws {
        QueueStubFixture.attachTimeline(to: self)
        HTTPBackendPublishService.unitTestConnectedAudioDerivativeBytes = nil
        QueueStubServer.releaseAll()
        queue.clear()
        for id in created { if let o = fetchSession(id) { ctx.delete(o) } }
        try? ctx.save()
        created = []
        for (id, url) in privacyKeys { AttachmentPrivacy.setPrivate(id: id, url: url, true) }
        privacyKeys = []
        for f in scratch { try? FileManager.default.removeItem(at: f) }
        scratch = []
        UserDefaults.standard.set(titlesBefore, forKey: titlesKey)
        QueueStubFixture.disconnect()
        try await super.tearDown()
    }

    // MARK: Fixtures

    private func signIn(_ uid: String) {
        NetworkManager.shared.setBearerToken(QueueStubFixture.token(sub: uid, jti: "signin-\(uid.suffix(4))"))
        UserDefaults.standard.set(uid, forKey: "supabaseUserID_v1")
        queue.noteIdentityChanged(reason: "test:identity→\(uid.suffix(4))")
    }

    private func fetchSession(_ id: UUID) -> NSManagedObject? {
        let r = NSFetchRequest<NSManagedObject>(entityName: "Session")
        r.predicate = NSPredicate(format: "id == %@", id as CVarArg)
        r.fetchLimit = 1
        return (try? ctx.fetch(r))?.first
    }

    /// A shared session with one share-enabled recording. The file is not real
    /// audio; the seam stands in for its conversion.
    private func sessionWithRecording(named name: String?) throws -> (session: UUID, recording: UUID, file: URL) {
        let sid = UUID(), aid = UUID()
        let s = NSEntityDescription.insertNewObject(forEntityName: "Session", into: ctx)
        s.setValue(sid, forKey: "id")
        s.setValue(Date(), forKey: "timestamp")
        s.setValue("c242 fixture", forKey: "title")
        s.setValue(true, forKey: "isPublic")
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let url = docs.appendingPathComponent("\(aid.uuidString).m4a")
        try Data("not really audio".utf8).write(to: url)
        scratch.append(url)
        let a = NSEntityDescription.insertNewObject(forEntityName: "Attachment", into: ctx)
        a.setValue(aid, forKey: "id")
        a.setValue(Date(), forKey: "createdAt")
        a.setValue(url.path, forKey: "fileURL")
        a.setValue("audio", forKey: "kind")
        a.setValue(s, forKey: "session")
        try ctx.save()
        AttachmentPrivacy.setPrivate(id: aid, url: url, false)
        privacyKeys.append((aid, url))
        created.append(sid)
        if let name {
            var titles = (UserDefaults.standard.dictionary(forKey: titlesKey) as? [String: String]) ?? [:]
            titles[aid.uuidString] = name
            UserDefaults.standard.set(titles, forKey: titlesKey)
        }
        return (sid, aid, url)
    }

    private func publish(_ id: UUID, sessionID: UUID?, title: String = "c242",
                         omissions: [UUID]? = nil) -> SessionSyncQueue.PostPublishPayload {
        SessionSyncQueue.PostPublishPayload(
            id: id, sessionID: sessionID, sessionTimestamp: nil, title: title,
            durationSeconds: 60, activityType: nil, activityDetail: nil,
            instrumentLabel: nil, mood: nil, effort: nil, isPublic: true,
            authorisedOmissions: omissions
        ).withOwner(ownerA)
    }

    private func unshare(_ id: UUID) -> SessionSyncQueue.PostPublishPayload {
        SessionSyncQueue.PostPublishPayload(
            id: id, sessionID: nil, sessionTimestamp: nil, title: nil,
            durationSeconds: nil, activityType: nil, activityDetail: nil,
            instrumentLabel: nil, mood: nil, effort: nil, isPublic: false
        ).withOwner(ownerA)
    }

    /// Queues a shared entry whose recording converts over the limit, flushes,
    /// and returns the notice.
    private func stuckEntry(named name: String? = "Evening take",
                            omissions: [UUID]? = nil) async throws
        -> (post: UUID, recording: UUID, file: URL, notice: SessionSyncQueue.StuckRecordingNotice) {
        let fixture = try sessionWithRecording(named: name)
        let id = UUID()
        XCTAssertTrue(queue.enqueue(publish(id, sessionID: fixture.session, omissions: omissions)))
        await queue.flushNow()
        let notice = try XCTUnwrap(queue.stuckRecordingNotices.first { $0.id == id }, "setup: the notice was raised")
        return (id, fixture.recording, fixture.file, notice)
    }

    // MARK: The failure itself

    /// The entry is not published, is not dropped, and the recording is named.
    func testAnOversizedConversionPublishesNothingKeepsTheEntryQueuedAndNamesTheRecording() async throws {
        let start = QueueStubServer.arrivals.count
        let stuck = try await stuckEntry(named: "Evening take")

        XCTAssertEqual(QueueStubServer.count(QueueStubServer.key("POST", stuck.post)), 0, "no row was created")
        XCTAssertFalse(QueueStubServer.hasRow(stuck.post))
        XCTAssertTrue(Array(QueueStubServer.arrivals.dropFirst(start)).allSatisfy { !$0.hasPrefix("POST OBJ") },
                      "no object was uploaded")
        let queued = try XCTUnwrap(queue.items.first { $0.id == stuck.post }, "the entry is still queued")
        XCTAssertEqual(queued.op, .publish)
        XCTAssertNil(queued.authorisedOmissions, "nothing was left out for the person")

        XCTAssertEqual(stuck.notice.attachmentID, stuck.recording)
        XCTAssertEqual(stuck.notice.name, "Evening take")
        XCTAssertEqual(StuckRecordingCopy.title(name: stuck.notice.name), "“Evening take” is too large to share.")
    }

    /// The queue's duplicate check reads an error's text for "409". A recording
    /// called "Take 409 final" must not be taken for a duplicate and dropped.
    func testARecordingNamedLikeADuplicateErrorIsNotAcknowledged() async throws {
        let stuck = try await stuckEntry(named: "Take 409 final")
        XCTAssertTrue(queue.items.contains { $0.id == stuck.post }, "still queued")
        XCTAssertEqual(stuck.notice.name, "Take 409 final")
    }

    func testAnUnnamedRecordingReadsNaturally() async throws {
        let stuck = try await stuckEntry(named: nil)
        XCTAssertEqual(stuck.notice.name, "")
        XCTAssertEqual(StuckRecordingCopy.title(name: ""), "A recording is too large to share.")
        XCTAssertEqual(StuckRecordingCopy.title(name: "  "), "A recording is too large to share.")
    }

    /// Retries fail the same way and say nothing more.
    func testTheNoticeIsRaisedOncePerEntryNotOnEveryRetry() async throws {
        let stuck = try await stuckEntry()
        await queue.flushNow()
        await queue.flushNow()
        XCTAssertEqual(queue.stuckRecordingNotices.filter { $0.id == stuck.post }.count, 1)

        queue.dismissStuckRecording(stuck.notice)
        await queue.flushNow()
        XCTAssertTrue(queue.stuckRecordingNotices.isEmpty, "not raised again in this launch after Not Now")
    }

    // MARK: Share Without It

    /// The one recording is added to what was already agreed, the entry then
    /// publishes, and the recording and its sharing choice are untouched.
    func testShareWithoutItAddsOnlyThatRecordingKeepsEarlierOmissionsAndThenPublishes() async throws {
        let earlier = UUID()
        let stuck = try await stuckEntry(omissions: [earlier])

        XCTAssertTrue(queue.shareWithoutStuckRecording(stuck.notice))
        XCTAssertEqual(queue.items.first { $0.id == stuck.post }?.authorisedOmissions, [earlier, stuck.recording])
        XCTAssertTrue(queue.stuckRecordingNotices.isEmpty)

        await queue.flushNow()
        XCTAssertTrue(QueueStubServer.hasRow(stuck.post), "the entry was published without it")
        XCTAssertFalse(queue.items.contains { $0.id == stuck.post }, "and acknowledged")

        XCTAssertTrue(FileManager.default.fileExists(atPath: stuck.file.path), "the recording is still in the journal")
        XCTAssertFalse(AttachmentPrivacy.isPrivate(id: stuck.recording, url: stuck.file), "its sharing choice was not rewritten")
    }

    func testNotNowChangesNothing() async throws {
        let stuck = try await stuckEntry()
        let before = queue.items
        queue.dismissStuckRecording(stuck.notice)
        XCTAssertEqual(queue.items, before)
        XCTAssertTrue(queue.stuckRecordingIsCurrent(stuck.notice), "the queued intent is the same one")
        await queue.flushNow()
        XCTAssertFalse(QueueStubServer.hasRow(stuck.post), "still not published")
        XCTAssertEqual(queue.items.first { $0.id == stuck.post }?.authorisedOmissions, nil)
    }

    // MARK: A notice that no longer describes what is queued

    func testAfterAnEditTheOldNoticeChangesNothing() async throws {
        let stuck = try await stuckEntry()
        let session = try XCTUnwrap(queue.items.first { $0.id == stuck.post }?.sessionID)
        XCTAssertTrue(queue.enqueue(publish(stuck.post, sessionID: session, title: "edited")), "the entry is saved again")

        XCTAssertFalse(queue.stuckRecordingIsCurrent(stuck.notice))
        XCTAssertFalse(queue.shareWithoutStuckRecording(stuck.notice))
        let queued = try XCTUnwrap(queue.items.first { $0.id == stuck.post })
        XCTAssertEqual(queued.title, "edited")
        XCTAssertNil(queued.authorisedOmissions, "the newer save's choices stand")
    }

    func testAfterUnsharingTheOldNoticeDoesNotReviveThePublication() async throws {
        let stuck = try await stuckEntry()
        XCTAssertTrue(queue.enqueue(unshare(stuck.post)))

        XCTAssertFalse(queue.shareWithoutStuckRecording(stuck.notice))
        XCTAssertEqual(queue.items.first { $0.id == stuck.post }?.op, .unshare, "still a withdrawal")
        await queue.flushNow()
        XCTAssertFalse(QueueStubServer.hasRow(stuck.post))
    }

    func testAfterTheQueuedEntryIsGoneTheOldNoticeDoesNotBringItBack() async throws {
        let stuck = try await stuckEntry()
        queue.clear()
        XCTAssertFalse(queue.shareWithoutStuckRecording(stuck.notice))
        XCTAssertTrue(queue.items.isEmpty)
    }

    func testAfterAnAccountChangeTheOldNoticeChangesNothing() async throws {
        let stuck = try await stuckEntry()
        signIn(ownerB)
        defer { signIn(ownerA) }

        XCTAssertFalse(queue.stuckRecordingIsCurrent(stuck.notice))
        XCTAssertFalse(queue.shareWithoutStuckRecording(stuck.notice))
        XCTAssertNil(queue.items.first { $0.id == stuck.post }?.authorisedOmissions, "the first account's entry is as it was")
        XCTAssertFalse(QueueStubServer.subjects.contains(ownerB), "nothing was sent as the other account")
    }

    // MARK: A stale notice is not shown and opens nothing

    func testAfterAnEditTheNoticeIsNoLongerShownAndOpensNothing() async throws {
        let stuck = try await stuckEntry()
        XCTAssertEqual(queue.currentStuckRecordingNotice, stuck.notice, "setup: it is the one on show")
        let session = try XCTUnwrap(stuck.notice.sessionID)

        XCTAssertTrue(queue.enqueue(publish(stuck.post, sessionID: session, title: "edited")))
        XCTAssertNil(queue.currentStuckRecordingNotice)
        XCTAssertTrue(queue.stuckRecordingNotices.isEmpty, "removed, not merely hidden")
        XCTAssertNil(queue.entryToOpenForStuckRecording(stuck.notice), "an alert already on screen opens nothing")
    }

    func testAfterUnsharingTheNoticeIsNoLongerShown() async throws {
        let stuck = try await stuckEntry()
        XCTAssertTrue(queue.enqueue(unshare(stuck.post)))
        XCTAssertNil(queue.currentStuckRecordingNotice)
        XCTAssertNil(queue.entryToOpenForStuckRecording(stuck.notice))
    }

    func testAfterAnAccountChangeTheNoticeIsNoLongerShownAndOpensNothing() async throws {
        let stuck = try await stuckEntry()
        signIn(ownerB)
        defer { signIn(ownerA) }
        XCTAssertNil(queue.currentStuckRecordingNotice, "the other account is not shown the first one's recording")
        XCTAssertTrue(queue.stuckRecordingNotices.isEmpty)
        XCTAssertNil(queue.entryToOpenForStuckRecording(stuck.notice))
        XCTAssertTrue(queue.items.contains { $0.id == stuck.post }, "the first account's entry is still queued for it")
    }

    func testOnceTheEntryIsSentItsNoticeGoes() async throws {
        let stuck = try await stuckEntry()
        // The recording is made private elsewhere, so the same queued publish now goes.
        AttachmentPrivacy.setPrivate(id: stuck.recording, url: stuck.file, true)
        await queue.flushNow()
        XCTAssertTrue(QueueStubServer.hasRow(stuck.post), "setup: it was sent")
        XCTAssertTrue(queue.stuckRecordingNotices.isEmpty)
        XCTAssertNil(queue.currentStuckRecordingNotice)
    }

    /// Open Entry on a notice that is still current gives the entry and
    /// leaves the queue exactly as it was.
    func testOpenEntryGivesTheRightEntryAndLeavesTheQueueAlone() async throws {
        let stuck = try await stuckEntry()
        let before = queue.items
        XCTAssertEqual(queue.entryToOpenForStuckRecording(stuck.notice), stuck.notice.sessionID)
        XCTAssertNotNil(stuck.notice.sessionID)
        XCTAssertEqual(queue.items, before)
        XCTAssertTrue(queue.stuckRecordingNotices.isEmpty, "the notice has gone")
    }

    /// Two entries waiting: dealing with the first, by any button, leaves
    /// the second to be shown next.
    func testDismissingOneOfTwoKeepsTheOther() async throws {
        for action in 0..<3 {
            queue.clear()
            let first = try await stuckEntry(named: "First")
            let second = try await stuckEntry(named: "Second")
            XCTAssertEqual(queue.stuckRecordingNotices.count, 2)
            XCTAssertEqual(queue.currentStuckRecordingNotice, first.notice)
            switch action {
            case 0: queue.dismissStuckRecording(first.notice)
            case 1: _ = queue.entryToOpenForStuckRecording(first.notice)
            default: XCTAssertTrue(queue.shareWithoutStuckRecording(first.notice))
            }
            XCTAssertEqual(queue.currentStuckRecordingNotice, second.notice, "action \(action)")
            XCTAssertEqual(queue.stuckRecordingNotices, [second.notice], "action \(action)")
        }
    }

    /// The view shows only a current notice and rechecks at the Open Entry tap.
    func testTheViewShowsOnlyACurrentNoticeAndRechecksBeforeOpening() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let view = try String(contentsOf: root.appendingPathComponent("MOTIVO/StuckRecording.swift"), encoding: .utf8)
        XCTAssertTrue(view.contains("shown = queue.currentStuckRecordingNotice"))
        XCTAssertFalse(view.contains("stuckRecordingNotices.first"))
        // One taken down while on screen once it is stale.
        XCTAssertTrue(view.contains("if queue.stuckRecordingNotices.contains(shown), queue.stuckRecordingIsCurrent(shown) { return }"))
        // Seen on the simulator: the alert closing used to dismiss whichever
        // notice was then first, losing the second entry's. Closing dismisses nothing.
        XCTAssertTrue(view.contains("set: { if !$0 { shown = nil; advance() } }"))
        XCTAssertTrue(view.contains("if let entry = queue.entryToOpenForStuckRecording(notice), entry == sessionID {"))
    }

    // MARK: Wording and wiring

    func testButtonsAndNoClaimThatAnythingWasPublished() throws {
        XCTAssertEqual(StuckRecordingCopy.shareWithout, "Share Without It")
        XCTAssertEqual(StuckRecordingCopy.openEntry, "Open Entry")
        XCTAssertEqual(StuckRecordingCopy.notNow, "Not Now")
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let view = try String(contentsOf: root.appendingPathComponent("MOTIVO/StuckRecording.swift"), encoding: .utf8)
        let code = view.components(separatedBy: .newlines)
            .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }.joined(separator: "\n")
        for word in ["was shared", "were shared", "has been", "published"] {
            XCTAssertFalse(code.contains(word), word)
        }
        // Open Entry only dismisses the notice and opens the entry.
        let open = try XCTUnwrap(code.range(of: "Button(StuckRecordingCopy.openEntry) {"))
        let body = String(code[open.upperBound...].prefix(220))
        XCTAssertTrue(body.contains("queue.entryToOpenForStuckRecording(notice)"))
        XCTAssertTrue(body.contains("openEntry(entry)"))
        XCTAssertFalse(body.contains("shareWithout"))
    }
}
