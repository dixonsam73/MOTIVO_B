//
//  ConnectedVideoSendTests.swift
//  MOTIVOTests
//
//  C-75, step 3: a video sent to a Person or an Ensemble goes as its
//  prepared copy. The original is never uploaded, a video is judged by its
//  length before anyone is picked, and a copy that cannot be made stops
//  the send with its reason. What the send flow does with these is checked
//  against the source, since it lives in a view; the copy itself is tested
//  on a generated clip in `VideoShareCopyTests`.
//

import XCTest
@testable import Etudes

/// Records what a direct send hands to the upload.
final class VideoSendProbe: BackendConnectedAttachmentService {
    var fail = false
    private(set) var uploads: [ConnectedAttachmentUploadPayload] = []
    /// The bytes of the file as it was when the upload was called.
    private(set) var uploadedBytes: [Data] = []

    func upload(_ payload: ConnectedAttachmentUploadPayload) async -> Result<ConnectedAttachmentUploadReference, Error> {
        uploads.append(payload)
        let bytes = (try? Data(contentsOf: payload.localURL)) ?? Data()
        uploadedBytes.append(bytes)
        if fail { return .failure(ConnectedAttachmentError.invalidAttachment) }
        return .success(.init(assetID: UUID(), storageBucket: "attachments", storagePath: "test.mp4",
                              filename: payload.filename, attachmentName: payload.attachmentName,
                              mimeType: payload.mimeType, byteCount: Int64(bytes.count), pageCount: payload.pageCount))
    }
    func deliver(_ reference: ConnectedAttachmentUploadReference, to recipientUserIDs: [String]) async -> Result<Void, Error> { .success(()) }
    func fetchReceived() async -> Result<[ConnectedAttachment], Error> { .success([]) }
    func markViewed(id: UUID) async -> Result<Void, Error> { .success(()) }
    func markSavedToScores(id: UUID) async -> Result<Void, Error> { .success(()) }
    func softDelete(id: UUID) async -> Result<Void, Error> { .success(()) }
    func download(_ attachment: ConnectedAttachment) async -> Result<Data, Error> { .failure(ConnectedAttachmentError.downloadUnavailable) }
}

final class ConnectedVideoSendTests: XCTestCase {

    private var original: URL!

    override func setUpWithError() throws {
        original = FileManager.default.temporaryDirectory.appendingPathComponent("send-\(UUID().uuidString).mov")
        try Data("the original, with its location".utf8).write(to: original)
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: original)
        super.tearDown()
    }

    private func payload() -> ConnectedAttachmentUploadPayload {
        .init(localURL: original, filename: "Scale study.mov", attachmentName: "Scale study", mimeType: "video/quicktime")
    }

    private func sendFolders() -> [String] {
        ((try? FileManager.default.contentsOfDirectory(atPath: FileManager.default.temporaryDirectory.path)) ?? [])
            .filter { $0.hasPrefix("EtudesConnectedSend-") }
    }

    // MARK: - The copy is what is uploaded

    func testTheCopyIsUploadedAndTheOriginalIsNot() async throws {
        let before = Set(sendFolders())
        let probe = VideoSendProbe()
        var asked: [(URL, URL, URL)] = []
        let reference = try await ConnectedVideoSend.upload(payload(), using: probe) { source, destination, scratch in
            asked.append((source, destination, scratch))
            try Data("the prepared copy".utf8).write(to: destination)
            return .init(url: destination, bytes: 17, seconds: 12, hasSound: true)
        }

        XCTAssertEqual(asked.count, 1)
        XCTAssertEqual(asked[0].0, original, "the copy is made from the attachment")
        XCTAssertEqual(asked[0].1.deletingLastPathComponent(), asked[0].2, "its working files stay in the send's own folder")

        XCTAssertEqual(probe.uploads.count, 1)
        let sent = try XCTUnwrap(probe.uploads.first)
        XCTAssertNotEqual(sent.localURL, original)
        XCTAssertEqual(sent.localURL, asked[0].1)
        XCTAssertEqual(probe.uploadedBytes.first, Data("the prepared copy".utf8))
        XCTAssertEqual(sent.mimeType, "video/mp4")
        XCTAssertEqual(sent.filename, "Scale study.mov", "the service gives the stored name the copy's extension")
        XCTAssertEqual(sent.attachmentName, "Scale study")
        XCTAssertEqual(HTTPBackendConnectedAttachmentService.safePathExtension(for: sent), "mp4")
        XCTAssertEqual(reference.mimeType, "video/mp4")

        XCTAssertEqual(Set(sendFolders()), before, "nothing of the copy is kept")
        XCTAssertEqual(try Data(contentsOf: original), Data("the original, with its location".utf8))
    }

    func testACopyThatCannotBeMadeStopsTheSendAndUploadsNothing() async {
        let failures: [VideoShareCopy.Failure] = [.interrupted, .tooLong(seconds: 90), .tooLarge(bytes: 60_000_000),
                                                  .noPicture, .soundUnusable("x"), .storageFull,
                                                  .failedChecks(["x"]), .couldNotPrepare("x")]
        for failure in failures {
            let before = Set(sendFolders())
            let probe = VideoSendProbe()
            do {
                _ = try await ConnectedVideoSend.upload(payload(), using: probe) { _, _, _ in throw failure }
                XCTFail("\(failure) should stop the send")
            } catch {
                XCTAssertEqual(error as? VideoShareCopy.Failure, failure)
            }
            XCTAssertTrue(probe.uploads.isEmpty, "\(failure): the original is never the fallback")
            XCTAssertEqual(Set(sendFolders()), before)
        }
    }

    func testAFailedUploadKeepsNothingAndTheNextSendMakesTheCopyAgain() async {
        let before = Set(sendFolders())
        let probe = VideoSendProbe()
        probe.fail = true
        var made = 0
        let makeCopy: ConnectedVideoSend.MakeCopy = { _, destination, _ in
            made += 1
            try Data("copy".utf8).write(to: destination)
            return .init(url: destination, bytes: 4, seconds: 1, hasSound: false)
        }
        for _ in 0..<2 {
            do {
                _ = try await ConnectedVideoSend.upload(payload(), using: probe, makeCopy: makeCopy)
                XCTFail("the upload fails")
            } catch {
                XCTAssertNil(error as? VideoShareCopy.Failure)
            }
        }
        XCTAssertEqual(made, 2)
        XCTAssertEqual(probe.uploads.count, 2)
        XCTAssertEqual(Set(sendFolders()), before)
    }

    // MARK: - Judged by length before anyone is picked

    private func header(seconds: Int) -> Data {
        func bytes(_ value: Int, _ count: Int) -> [UInt8] { (0..<count).reversed().map { UInt8((value >> ($0 * 8)) & 0xff) } }
        func box(_ type: String, _ body: [UInt8]) -> [UInt8] { bytes(body.count + 8, 4) + Array(type.utf8) + body }
        return Data(box("ftyp", Array("qt  ".utf8))
            + box("moov", box("mvhd", [0, 0, 0, 0] + bytes(0, 8) + bytes(600, 4) + bytes(600 * seconds, 4) + bytes(0, 80))))
    }

    func testAVideoIsJudgedByItsLengthNotItsSize() throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("send-length-\(UUID().uuidString).mov")
        defer { try? FileManager.default.removeItem(at: file) }

        try header(seconds: 99).write(to: file)
        XCTAssertEqual(ConnectedVideoSend.refusal(forVideoAt: file), .tooLong(seconds: 99))

        // Short, however large the original is: a 4K clip is far over the
        // limit as recorded and well under it as a copy.
        var large = header(seconds: 41)
        large.append(Data(count: Int(ConnectedUploadLimit.bytes) + 1_000_000))
        try large.write(to: file)
        XCTAssertNil(ConnectedVideoSend.refusal(forVideoAt: file))

        try header(seconds: 75).write(to: file)
        XCTAssertNil(ConnectedVideoSend.refusal(forVideoAt: file), "the maximum itself may go")

        // A length that cannot be read is left to the copy.
        try Data("not a video".utf8).write(to: file)
        XCTAssertNil(ConnectedVideoSend.refusal(forVideoAt: file))
        XCTAssertNil(ConnectedVideoSend.refusal(forVideoAt: file.appendingPathExtension("missing")))
    }

    func testTheSheetForALongVideoOffersTrimAndOutsideEtudes() {
        let item = OversizedShareItem(id: UUID(), kind: .video, name: "", refusal: .tooLong(seconds: 99),
                                      fileURL: original)
        XCTAssertTrue(item.isLongVideo)
        XCTAssertTrue(item.canTrim)
        XCTAssertEqual(OversizedShareCopy.title(for: [item]), "Share a highlight")
        XCTAssertTrue(OversizedShareCopy.foot(for: [item]).contains("Share Outside Études"))
    }

    // MARK: - Wording

    func testEveryCopyFailureTellsTheSenderWhatToDo() {
        XCTAssertTrue(ConnectedVideoSend.message(for: .interrupted).contains("send again"))
        XCTAssertTrue(ConnectedVideoSend.message(for: .tooLong(seconds: 90)).contains("1:15"))
        XCTAssertTrue(ConnectedVideoSend.message(for: .tooLarge(bytes: 1)).contains("Trim"))
        XCTAssertTrue(ConnectedVideoSend.message(for: .storageFull).contains("storage"))
        for failure in [VideoShareCopy.Failure.noPicture, .soundUnusable("codec"), .failedChecks(["a"]), .couldNotPrepare("-11800")] {
            let message = ConnectedVideoSend.message(for: failure)
            XCTAssertTrue(message.contains("still in your journal"))
            XCTAssertFalse(message.contains("codec") || message.contains("-11800"), "no internals in the wording")
        }
        // The send flow's one error line uses it.
        XCTAssertEqual(DeliveryMessage.sending(VideoShareCopy.Failure.storageFull),
                       ConnectedVideoSend.message(for: .storageFull))
        XCTAssertEqual(DeliveryMessage.sending(ConnectedAttachmentError.fileTooLarge),
                       ConnectedAttachmentError.fileTooLarge.localizedDescription, "other errors read as before")
    }

    func testOnlyVideosAreCopied() {
        XCTAssertTrue(ConnectedVideoSend.isVideo(mimeType: "video/quicktime"))
        XCTAssertTrue(ConnectedVideoSend.isVideo(mimeType: "Video/MP4"))
        for other in ["audio/mp4", "image/jpeg", "application/pdf", ""] {
            XCTAssertFalse(ConnectedVideoSend.isVideo(mimeType: other))
        }
    }

    // MARK: - Names (C-325)

    func testAnUnnamedVideoIsNeverShownOrSentUnderItsFilesID() throws {
        func request(_ title: String, automatic: String? = nil) -> ConnectedSessionAttachmentShareRequest {
            .init(title: title, url: original, mimeType: "video/quicktime", pageCount: 0, automaticTitle: automatic)
        }
        // Never named: the title is the file's name, which is its id.
        let unnamed = request("A267B393-3DE4-4B6E-BE4E-D690E74099C2.mov")
        XCTAssertEqual(unnamed.memberName, "")
        XCTAssertEqual(unnamed.senderName, "", "the row then reads \"Video\"")
        XCTAssertEqual(OversizedShareCopy.displayName(
            .init(id: UUID(), kind: .video, name: unnamed.senderName, refusal: .tooLong(seconds: 94), fileURL: original)), "Video")

        // Recorded in Études: its automatic title, on the sender's screens.
        let recorded = request("A267B393-3DE4-4B6E-BE4E-D690E74099C2.mov", automatic: " 27 Dec 2026, 20:04 ")
        XCTAssertEqual(recorded.memberName, "")
        XCTAssertEqual(recorded.senderName, "27 Dec 2026, 20:04")

        // Named by the member: that name, whatever the automatic title is.
        let named = request("Scale study", automatic: "27 Dec 2026, 20:04")
        XCTAssertEqual(named.memberName, "Scale study")
        XCTAssertEqual(named.senderName, "Scale study")
        XCTAssertEqual(request("  ").senderName, "")

        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("MOTIVO")
        let flow = try String(contentsOf: root.appendingPathComponent("ConnectedAttachmentShareUI.swift"), encoding: .utf8)
        // Sent as "Video", not under the id; and the automatic title, which
        // says when it was recorded, is used for nothing that is sent.
        XCTAssertTrue(flow.contains("filename: item.memberName.isEmpty ? sessionAttachmentName(for: item) : item.title,"))
        XCTAssertEqual(flow.components(separatedBy: "automaticTitle").count - 1, 2,
                       "declared and read by senderName, and nowhere else in the send flow")
        XCTAssertEqual(HTTPBackendConnectedAttachmentService.safeFilename("Video", pathExtension: "mp4"), "Video.mp4")
    }

    func testTheViewerOffersTrimForTheAttachmentOnScreenWhateverItsKind() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("MOTIVO")
        let viewer = try String(contentsOf: root.appendingPathComponent("AttachmentViewerView.swift"), encoding: .utf8)
        XCTAssertTrue(viewer.contains("media.indices.contains(currentIndex) ? media[currentIndex].url : nil"))
        XCTAssertFalse(viewer.contains("imageURLs.indices.contains(currentIndex) ? imageURLs[currentIndex] : nil"),
                       "this looked among the photos only, so a video was never offered Trim")
        XCTAssertTrue(viewer.contains("automaticTitle: payload.automaticTitle"))
    }

    // MARK: - The send flow

    func testTheSendFlowChecksTheLengthFirstAndUploadsOnlyTheCopy() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("MOTIVO")
        let flow = try String(contentsOf: root.appendingPathComponent("ConnectedAttachmentShareUI.swift"), encoding: .utf8)

        // Before anyone is picked: the length rule comes before the size rule.
        let measure = try XCTUnwrap(flow.range(of: "private func measureForSend() -> Bool"))
        let rest = flow[measure.upperBound...]
        let length = try XCTUnwrap(rest.range(of: "ConnectedVideoSend.refusal(forVideoAt: payload.localURL)"))
        let size = try XCTUnwrap(rest.range(of: "Int64(bytes) > ConnectedUploadLimit.bytes"))
        XCTAssertLessThan(length.lowerBound, size.lowerBound)

        // At send: a video takes the copy route before the plain upload, and
        // the plain upload appears once, after it.
        let video = try XCTUnwrap(flow.range(of: "return try await ConnectedVideoSend.upload(payload, using: service)"))
        let plain = try XCTUnwrap(flow.range(of: "return try await service.upload(payload).get()"))
        XCTAssertLessThan(video.lowerBound, plain.lowerBound)
        XCTAssertEqual(flow.components(separatedBy: "service.upload(payload)").count - 1, 1)
        XCTAssertTrue(flow.contains("if ConnectedVideoSend.isVideo(mimeType: payload.mimeType) {"))
    }
}
