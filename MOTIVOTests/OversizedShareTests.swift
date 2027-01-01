//
//  OversizedShareTests.swift
//  MOTIVOTests
//
//  C-241: an attachment too large to share is named, with the reason that
//  actually refused it and the limit that applied; it can be trimmed, sent
//  another way, or left out. The limit itself is unchanged. The rules and
//  wording are tested directly; what the two editors and the send-to-a-
//  person flow do with them is checked against the source, since that
//  lives in views.
//

import XCTest
import PDFKit
@testable import Etudes

final class OversizedShareTests: XCTestCase {

    private let limit = Int(ConnectedUploadLimit.bytes)

    private func candidate(_ format: MediaFormat?, bytes: Int, seconds: Double? = nil,
                           preparable: Bool = true, uploadsOwnFile: Bool = true) -> ConnectedSharePreflight.Candidate {
        .init(id: UUID(), format: format, localBytes: bytes, durationSeconds: seconds,
              preparable: preparable, uploadsOwnFile: uploadsOwnFile)
    }

    private func refusal(_ c: ConnectedSharePreflight.Candidate) -> ShareRefusal? {
        ConnectedSharePreflight.refusal(for: c, limitBytes: limit)
    }

    // MARK: The limit is unchanged, and there is one of it

    func testTheLimitIsStillFiftyMebibytes() {
        XCTAssertEqual(ConnectedUploadLimit.bytes, 52_428_800)
    }

    func testEveryCheckUsesTheOneLimit() throws {
        XCTAssertTrue(try source("AddEditSessionView.swift").contains("publishUploadLimitBytes: Int64 = ConnectedUploadLimit.bytes"))
        XCTAssertTrue(try source("ConnectedAttachmentSharing.swift").contains("maxUploadBytes: Int64 = ConnectedUploadLimit.bytes"))
        XCTAssertTrue(try source("BackendShim.swift").contains("maxUploadBytes: Int64 = ConnectedUploadLimit.bytes"))
        for file in ["AddEditSessionView.swift", "ConnectedAttachmentSharing.swift", "BackendShim.swift"] {
            XCTAssertFalse(try code(file).contains("50 * 1024 * 1024"), file)
        }
    }

    // MARK: The reason is the test that refused it

    /// C-75: a video goes as a prepared copy, so its length decides.
    func testAVideoIsRefusedByItsLengthNotItsOwnSize() {
        XCTAssertEqual(refusal(candidate(.mov, bytes: 212_000_000, seconds: 400)), .tooLong(seconds: 400))
        XCTAssertEqual(refusal(candidate(.mov, bytes: limit, seconds: 400)), .tooLong(seconds: 400))
        XCTAssertNil(refusal(candidate(.mov, bytes: 212_000_000, seconds: 60)))
        XCTAssertNil(refusal(candidate(.mov, bytes: limit + 1)), "length unknown: the copy made at upload decides")
        XCTAssertEqual(refusal(candidate(.jpeg, bytes: limit + 1)), .tooLarge(bytes: limit + 1), "a photo is still its own size")
    }

    /// Audio for a post is converted first: its length decides, not its size.
    func testPostAudioIsRefusedByLengthWhateverItsSize() {
        XCTAssertEqual(refusal(candidate(.wav, bytes: 1_000, seconds: 48 * 60)), .tooLong(seconds: 48 * 60))
        XCTAssertNil(refusal(candidate(.wav, bytes: 400_000_000, seconds: 5 * 60)))
    }

    /// With no length to go by, the file's size is what was tested, so the
    /// reason is its size and no length is claimed.
    func testAudioOfUnknownLengthIsRefusedBySize() {
        XCTAssertEqual(refusal(candidate(.wav, bytes: 80_000_000)), .tooLarge(bytes: 80_000_000))
    }

    func testSomethingThatCannotBeReadIsNotCalledTooLarge() {
        XCTAssertEqual(refusal(candidate(.pdf, bytes: 10, preparable: false, uploadsOwnFile: false)), .unreadable)
        XCTAssertEqual(refusal(candidate(.wav, bytes: 10, seconds: 60, preparable: false)), .unreadable)
        XCTAssertEqual(OversizedShareCopy.title([.unreadable]), "Can’t be shared")
        XCTAssertEqual(OversizedShareCopy.title([.tooLarge(bytes: 1), .unreadable]), "Can’t be shared")
        XCTAssertEqual(OversizedShareCopy.title([.tooLarge(bytes: 1), .tooLong(seconds: 1)]), "Too large to share")
        XCTAssertEqual(OversizedShareCopy.detail(.unreadable, kind: .pdf, limitBytes: limit), "No page could be read")
        XCTAssertEqual(OversizedShareCopy.detail(.unreadable, kind: .audio, limitBytes: limit), "Couldn’t be read")
    }

    // MARK: PDFs: the check matches what is uploaded

    /// A post carries a picture of one page. A large PDF whose page can be
    /// drawn is not refused for the PDF's own size.
    func testALargePDFIsNotRefusedForItsOwnSize() {
        XCTAssertNil(refusal(candidate(.pdf, bytes: 80_000_000, uploadsOwnFile: false)))
    }

    func testBothCandidateBuildersTreatAPDFAsAPicture() throws {
        let staged = ConnectedSharePreflight.candidate(forStaged: UUID(), data: Data(), kind: .pdf, sourceFormat: nil)
        XCTAssertFalse(staged.uploadsOwnFile)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("C241-\(UUID().uuidString).pdf")
        try Data("not a pdf".utf8).write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }
        XCTAssertFalse(ConnectedSharePreflight.candidate(forPersisted: UUID(), url: url).uploadsOwnFile)
        let photo = ConnectedSharePreflight.candidate(forStaged: UUID(), data: Data(), kind: .image, sourceFormat: nil)
        XCTAssertTrue(photo.uploadsOwnFile)
    }

    /// The picture that is uploaded is still measured: the upload's own size
    /// check sits on the file it sends.
    func testTheUploadedFileIsStillMeasured() throws {
        let shim = try code("BackendShim.swift")
        let upload = try XCTUnwrap(shim.range(of: "private func uploadStorageObject("))
        let body = String(shim[upload.lowerBound...].prefix(700))
        XCTAssertTrue(body.contains("localFileSizeBytes(localURL)"))
        XCTAssertTrue(body.contains("if size > limit"))
    }

    // MARK: Recorded audio is judged as the upload will treat it

    /// The upload converts every audio file by its extension, and an Études
    /// recording is saved as .m4a. Judged with no format it was measured by
    /// size, so a long recording passed at Save and then could never upload.
    func testAnEtudesRecordingIsJudgedByLengthLikeEveryOtherAudio() {
        let recording = ConnectedSharePreflight.candidate(forStaged: UUID(), data: Data(count: 2_000),
                                                         kind: .audio, sourceFormat: nil)
        XCTAssertEqual(recording.format, .m4a)
        XCTAssertTrue(MediaFormat.m4a.needsConnectedAudioDerivative)
    }

    // MARK: Wording

    func testSizeAndLimitInTheUnitsIOSShows() {
        let big = OversizedShareCopy.sizeAndLimit(bytes: 212_000_000, limitBytes: limit)
        XCTAssertEqual(big.size, "212 MB")
        XCTAssertEqual(big.limit, "52 MB")
        XCTAssertEqual(OversizedShareCopy.detail(.tooLarge(bytes: 212_000_000), kind: .video, limitBytes: limit),
                       "212 MB · limit 52 MB")
        XCTAssertEqual(OversizedShareCopy.sizeAndLimit(bytes: 1_300_000_000, limitBytes: limit).size, "1.3 GB")
    }

    /// Near the limit both figures show a decimal, so the row cannot read
    /// "52 MB · limit 52 MB".
    func testNearTheBoundaryTheTwoFiguresNeverLookEqual() {
        for bytes in [limit + 1, 52_450_000, 52_900_000, 52_999_999, 53_000_000, 53_400_000, 53_600_000, 54_000_000] {
            let pair = OversizedShareCopy.sizeAndLimit(bytes: bytes, limitBytes: limit)
            XCTAssertNotEqual(pair.size, pair.limit, "\(bytes)")
            let size = try? XCTUnwrap(Double(pair.size.replacingOccurrences(of: " MB", with: "")))
            let shown = try? XCTUnwrap(Double(pair.limit.replacingOccurrences(of: " MB", with: "")))
            XCTAssertGreaterThan(size ?? 0, shown ?? .infinity, "\(bytes): \(pair)")
        }
        let justOver = OversizedShareCopy.sizeAndLimit(bytes: limit + 1, limitBytes: limit)
        XCTAssertEqual(justOver.size, "52.5 MB")
        XCTAssertEqual(justOver.limit, "52.4 MB")
    }

    func testAudioShowsLengthAndTheLengthLimit() {
        XCTAssertEqual(OversizedShareCopy.detail(.tooLong(seconds: 48 * 60), kind: .audio, limitBytes: limit),
                       "48 min · limit about 24 min")
        // The first length that is refused still reads longer than the limit.
        let longest = ConnectedAudioDerivative.maxPredictedDurationSeconds(limitBytes: limit)
        XCTAssertEqual(OversizedShareCopy.detail(.tooLong(seconds: longest + 1), kind: .audio, limitBytes: limit),
                       "25 min · limit about 24 min")
        XCTAssertEqual(OversizedShareCopy.minutes(72 * 60, roundingUp: true), "1 h 12 min")
    }

    func testRowLine() {
        let video = OversizedShareItem(id: UUID(), kind: .video, name: "Brahms", refusal: .tooLarge(bytes: 212_000_000), fileURL: nil)
        XCTAssertEqual(OversizedShareCopy.meta(video, limitBytes: limit, videoSeconds: 400), "Video · 6:40 · 212 MB · limit 52 MB")
        XCTAssertEqual(OversizedShareCopy.meta(video, limitBytes: limit), "Video · 212 MB · limit 52 MB")
        let audio = OversizedShareItem(id: UUID(), kind: .audio, name: "", refusal: .tooLong(seconds: 2880), fileURL: nil)
        XCTAssertEqual(OversizedShareCopy.meta(audio, limitBytes: limit), "48 min · limit about 24 min",
                       "one with no name is called by its kind once, not twice")
        XCTAssertEqual(OversizedShareCopy.displayName(audio), "Audio")
        XCTAssertEqual(OversizedShareCopy.displayName(video), "Brahms")
    }

    // MARK: C-75: a video that is too long

    func testALongVideoIsAskedForAsAHighlight() {
        let long = OversizedShareItem(id: UUID(), kind: .video, name: "Brahms", refusal: .tooLong(seconds: 91.4), fileURL: nil)
        let big = OversizedShareItem(id: UUID(), kind: .image, name: "", refusal: .tooLarge(bytes: 80_000_000), fileURL: nil)
        let recording = OversizedShareItem(id: UUID(), kind: .audio, name: "", refusal: .tooLong(seconds: 2880), fileURL: nil)

        XCTAssertEqual(OversizedShareCopy.title(for: [long]), "Share a highlight")
        XCTAssertEqual(OversizedShareCopy.title(for: [long, big]), "Too large to share")
        XCTAssertEqual(OversizedShareCopy.title(for: [recording]), "Too large to share", "a long recording is not a video")
        XCTAssertEqual(OversizedShareCopy.note(for: [long, big]), OversizedShareCopy.highlightNote)
        XCTAssertNil(OversizedShareCopy.note(for: [big, recording]))
        XCTAssertTrue(OversizedShareCopy.highlightNote.contains("a minute or less"))

        XCTAssertEqual(OversizedShareCopy.meta(long, limitBytes: limit, videoSeconds: 91.4), "Video · 1:31 · limit 1:15",
                       "its length is said once")
        XCTAssertEqual(OversizedShareCopy.foot(for: [long]),
                       "This will stay in your journal. To share the full recording, use Share Outside Études.")
        XCTAssertEqual(OversizedShareCopy.foot(for: [big]), "This will stay in your journal.")
        XCTAssertEqual(OversizedShareCopy.shareOutside, "Share Outside Études")
    }

    func testNothingStillSaysShareVia() throws {
        XCTAssertFalse(try code("OversizedShare.swift").contains("Share via"))
    }

    func testSingularAndPluralAndNoPromiseAboutOtherAttachments() throws {
        XCTAssertEqual(OversizedShareCopy.foot(count: 1), "This will stay in your journal.")
        XCTAssertEqual(OversizedShareCopy.foot(count: 3), "These will stay in your journal.")
        XCTAssertEqual(OversizedShareCopy.shareWithout(count: 1), "Share Without It")
        XCTAssertEqual(OversizedShareCopy.shareWithout(count: 2), "Share Without These")
        XCTAssertEqual(OversizedShareCopy.trimNote, "Share the trimmed copy. Keep the original private.")
        XCTAssertFalse(try code("OversizedShare.swift").contains("will be shared"))
    }

    func testTheLaterNoticeNamesWhatWasLeftOut() {
        XCTAssertEqual(OversizedShareCopy.laterNotice(names: ["Brahms, first movement"], kinds: ["video"]),
                       "“Brahms, first movement” wasn’t shared. It’s still in your journal.")
        XCTAssertEqual(OversizedShareCopy.laterNotice(names: ["A", "B"], kinds: ["video", "video"]),
                       "“A” and “B” weren’t shared. They’re still in your journal.")
        XCTAssertEqual(OversizedShareCopy.laterNotice(names: ["A", "B", "C"], kinds: []),
                       "“A”, “B” and “C” weren’t shared. They’re still in your journal.")
        XCTAssertEqual(OversizedShareCopy.laterNotice(names: [""], kinds: ["video"]),
                       "A video wasn’t shared. It’s still in your journal.")
        XCTAssertEqual(OversizedShareCopy.laterTitle, "Too large to share")
    }

    func testTheUploadSendsNamesWithTheNotice() throws {
        let shim = try code("BackendShim.swift")
        XCTAssertTrue(shim.contains("\"names\": skippedOversizedNames"))
        XCTAssertTrue(shim.contains("skippedOversizedNames.append("))
        XCTAssertTrue(try code("ContentView.swift").contains("OversizedShareCopy.laterNotice("))
    }

    // MARK: Trim

    func testOnlySizeRefusedAudioAndVideoOfferTrim() {
        let url = URL(fileURLWithPath: "/tmp/x.mov")
        func item(_ kind: AttachmentKind, _ refusal: ShareRefusal, _ url: URL?) -> OversizedShareItem {
            OversizedShareItem(id: UUID(), kind: kind, name: "", refusal: refusal, fileURL: url)
        }
        XCTAssertTrue(item(.video, .tooLarge(bytes: 1), url).canTrim)
        XCTAssertTrue(item(.audio, .tooLong(seconds: 1), url).canTrim)
        XCTAssertFalse(item(.image, .tooLarge(bytes: 1), url).canTrim)
        XCTAssertFalse(item(.pdf, .unreadable, url).canTrim)
        XCTAssertFalse(item(.audio, .unreadable, url).canTrim)
        XCTAssertFalse(item(.video, .tooLarge(bytes: 1), nil).canTrim)
    }

    /// A trimmed copy is measured by the same rule as anything else, so one
    /// that is still too long is still refused.
    func testATrimmedCopyCanStillBeRefused() {
        XCTAssertEqual(refusal(candidate(.mp4, bytes: 98_000_000, seconds: 185)), .tooLong(seconds: 185))
        XCTAssertEqual(refusal(candidate(.m4a, bytes: 5_000_000, seconds: 30 * 60)), .tooLong(seconds: 30 * 60))
        XCTAssertEqual(refusal(candidate(.mp4, bytes: 40_000_000, seconds: 80)), .tooLong(seconds: 80))
        XCTAssertNil(refusal(candidate(.mp4, bytes: 40_000_000, seconds: 75)))
    }

    private func body(of function: String, in text: String, length: Int = 1400) throws -> String {
        let start = try XCTUnwrap(text.range(of: function), function)
        let rest = text[start.upperBound...]
        let end = rest.range(of: "\n    }\n")?.lowerBound ?? rest.index(rest.startIndex, offsetBy: min(length, rest.count))
        return String(rest[..<end])
    }

    /// After a trim: the original private, the copy shared, the copy measured
    /// again, and nothing saved or published. Both editors.
    func testATrimSelectsTheCopyKeepsTheOriginalAndDoesNotPublish() throws {
        let sites: [(String, String, String, [String])] = [
            ("AddEditSessionView+Oversized.swift", "func oversizedTrimmed_AESV(", "oversizedShareItems_AESV()", ["save()"]),
            ("PostRecordDetailsView.swift", "func oversizedTrimmed_PRDV(", "oversizedShareItems_PRDV()", ["commitSaveAndDismiss()"]),
        ]
        for (file, function, recheck, publishes) in sites {
            let text = try body(of: function, in: try code(file))
            if file == "AddEditSessionView+Oversized.swift" {
                XCTAssertTrue(text.contains("attachmentPrivacy[item.id] = true"), file)
                XCTAssertTrue(text.contains("attachmentPrivacy[newID] = false"), file)
                XCTAssertFalse(text.contains("AttachmentPrivacy.setPrivate"), file)
            } else {
                XCTAssertTrue(text.contains("setPrivate(id: item.id"), file)
                XCTAssertTrue(text.contains(", true)"), file)
                XCTAssertTrue(text.contains("setPrivate(id: newID, url: nil, false)"), file)
            }
            XCTAssertTrue(text.contains("let remaining = \(recheck)"), "\(file): the copy is measured again")
            XCTAssertTrue(text.contains("if remaining.isEmpty"), file)
            for call in publishes + ["confirmShareWithoutOmittedAttachments", "isPublic =", "removeStagedAttachment", "removeItem("] {
                XCTAssertFalse(text.contains(call), "\(file): a trim must not \(call)")
            }
        }
    }

    /// Staging the copy adds an attachment and removes none.
    func testStagingATrimmedCopyKeepsTheOriginal() throws {
        let aesv = try body(of: "func stageTrimmedCopy_AESV(", in: try code("AddEditSessionView+Oversized.swift"), length: 3000)
        XCTAssertTrue(aesv.contains("stagedAttachments.insert(copy, at: index + 1)"))
        XCTAssertFalse(aesv.contains("stagedAttachments.remove"))
        XCTAssertFalse(aesv.contains("deletedExistingAttachmentIDs"))
    }

    /// Cancelling the trimmer closes the trimmer and nothing else; cancelling
    /// the list clears the question and changes no draft, privacy or sharing.
    func testCancellingChangesNothing() throws {
        let sheet = try code("OversizedShare.swift")
        XCTAssertTrue(sheet.contains("onCancel: { trimming = nil },"))
        for word in ["setPrivate", "isPublic", "stagedAttachments", "AttachmentPrivacy"] {
            XCTAssertFalse(sheet.contains(word), "the sheet itself must not touch \(word)")
        }
        for (file, function) in [("AddEditSessionView+Oversized.swift", "func closeOversized_AESV() {"),
                                 ("PostRecordDetailsView.swift", "func closeOversized_PRDV() {")] {
            let text = try body(of: function, in: try code(file))
            XCTAssertEqual(text.trimmingCharacters(in: .whitespacesAndNewlines)
                            .components(separatedBy: .newlines).map { $0.trimmingCharacters(in: .whitespaces) },
                           ["consentState.dismiss()", "oversizedItems = []"], file)
        }
    }

    /// The trimmer opened from the list cannot replace the original.
    func testTheTrimmerOpenedFromTheListOnlySavesACopy() throws {
        let trimmer = try code("MediaTrimView.swift")
        // Nor can the trim of a lossless recording (C-321).
        XCTAssertTrue(trimmer.contains("if !copyOnly && !losslessOriginal {"))
        XCTAssertTrue(trimmer.contains("Text(copyOnly ? OversizedShareCopy.trimSave : \"Save as new\")"))
        let sheet = try code("OversizedShare.swift")
        XCTAssertTrue(sheet.contains("copyOnly: true,"))
        XCTAssertTrue(sheet.contains("copyNote: OversizedShareCopy.trimNote"))
        XCTAssertTrue(sheet.contains("onReplaceAttachment: { _, _, _ in },"))
    }

    // MARK: Share Outside Études

    func testShareViaHandsOverALinkUnderTheMembersNameAndKeepsTheFile() throws {
        let fm = FileManager.default
        let source = fm.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).mov")
        try Data("film".utf8).write(to: source)
        defer { try? fm.removeItem(at: source) }

        let named = OversizedShareVia.named(source, as: "Brahms: first/movement")
        XCTAssertEqual(named.lastPathComponent, "Brahms  first movement.mov")
        XCTAssertEqual(try Data(contentsOf: named), Data("film".utf8))
        XCTAssertTrue(fm.fileExists(atPath: source.path))
        try? fm.removeItem(at: named.deletingLastPathComponent())
        XCTAssertTrue(fm.fileExists(atPath: source.path), "removing the link leaves the original")

        XCTAssertEqual(OversizedShareVia.named(source, as: "  "), source)
    }

    // MARK: Share Without It

    /// Leaving the large ones out removes nothing and rewrites no sharing
    /// choice: it carries their ids to the queue and saves.
    func testShareWithoutLeavesTheOriginalsAndEveryOtherChoiceAlone() throws {
        for file in ["AddEditSessionView+Attachments.swift", "PostRecordDetailsView.swift"] {
            let text = try body(of: "func confirmShareWithoutOmittedAttachments() {", in: try code(file))
            XCTAssertTrue(text.contains("authorisedOmissions = consentState.pendingOmissions"), file)
            for word in ["setPrivate", "removeStagedAttachment", "removeItem(", "deletedExistingAttachmentIDs", "isPublic ="] {
                XCTAssertFalse(text.contains(word), "\(file): \(word)")
            }
        }
    }

    /// The old alert no longer asks the question; the sheet does, in both.
    func testBothEditorsAskWithTheSheet() throws {
        for (file, presenter) in [("AddEditSessionView.swift", "oversizedPresenter_AESV"),
                                  ("PostRecordDetailsView.swift", "oversizedPresenter_PRDV")] {
            let text = try code(file)
            XCTAssertTrue(text.contains("consentState.isPresented && !consentState.requiresChoice"), file)
            XCTAssertGreaterThanOrEqual(text.components(separatedBy: presenter).count - 1, 1, file)
        }
    }

    // MARK: Sending to a person

    func testSendingToAPersonMeasuresTheFileThatIsSentBeforeAnyoneIsPicked() throws {
        let flow = try code("ConnectedAttachmentShareUI.swift")
        let route = try body(of: "private func choose(_ destination: AttachmentShareDestination) {", in: flow)
        let measure = try XCTUnwrap(route.range(of: "guard measureForSend() else { return }"))
        let people = try XCTUnwrap(route.range(of: "route = destination == .ensemble ? .ensemble : .person"))
        XCTAssertLessThan(measure.lowerBound, people.lowerBound)

        let measured = try body(of: "private func measureForSend() -> Bool {", in: flow)
        XCTAssertTrue(measured.contains("let payload = try preparedPayload()"), "the file that will be sent, selected pages included")
        XCTAssertTrue(measured.contains("payload.localURL.resourceValues(forKeys: [.fileSizeKey])"))
        XCTAssertTrue(measured.contains("> ConnectedUploadLimit.bytes"))
        XCTAssertTrue(flow.contains("let payload = try preparedForSend ?? preparedPayload()"), "what was measured is what is sent")
    }

    /// A score sent with only some pages chosen: Share Outside Études on the too-large
    /// card hands over those pages, never the whole score.
    func testShareViaFromTheCardSendsOnlyTheChosenPages() throws {
        let fm = FileManager.default
        let whole = fm.temporaryDirectory.appendingPathComponent("C241-\(UUID().uuidString).pdf")
        defer { try? fm.removeItem(at: whole) }
        var box = CGRect(x: 0, y: 0, width: 200, height: 200)
        let context = try XCTUnwrap(CGContext(whole as CFURL, mediaBox: &box, nil))
        for _ in 0..<5 { context.beginPDFPage(nil); context.fill(CGRect(x: 10, y: 10, width: 50, height: 50)); context.endPDFPage() }
        context.closePDF()
        XCTAssertEqual(PDFDocument(url: whole)?.pageCount, 5)

        let chosen = try PDFSubsetExporter.export(from: whole, selectedPages: [2, 4])
        defer { try? fm.removeItem(at: chosen) }
        let leaving = try OversizedShareVia.fileForOutsideShare(original: whole, measured: chosen)
        XCTAssertEqual(PDFDocument(url: leaving)?.pageCount, 2, "only the two chosen pages leave")
        XCTAssertNotEqual(leaving, whole)

        // With nothing measured (the ordinary Outside Études row) the whole file goes.
        XCTAssertEqual(PDFDocument(url: try OversizedShareVia.fileForOutsideShare(original: whole, measured: nil))?.pageCount, 5)

        let flow = try code("ConnectedAttachmentShareUI.swift")
        XCTAssertTrue(flow.contains("let measured = preparedForSend?.localURL"))
        XCTAssertTrue(flow.contains("shareOutside(measured: measured)"))
        XCTAssertTrue(flow.contains("fileURL: kind == .pdf ? payload.localURL : request.url"))
    }

    /// Trimming from there keeps the original (no Replace) and changes no
    /// sharing choice on the entry.
    func testTrimmingToSendKeepsTheOriginalAndTheEntrysChoices() throws {
        let viewer = try code("AttachmentViewerView.swift")
        XCTAssertTrue(viewer.contains("copyOnly: trimForShare"))
        let trim = try body(of: "private var trimInsteadOfSharing: (() -> Void)? {", in: viewer)
        XCTAssertFalse(trim.contains("setPrivate"))
        XCTAssertFalse(try body(of: "private func measureForSend() -> Bool {", in: try code("ConnectedAttachmentShareUI.swift")).contains("setPrivate"))
    }

    // MARK: Source

    private func source(_ name: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent("MOTIVO/\(name)"), encoding: .utf8)
    }

    /// The source without its comment lines.
    private func code(_ name: String) throws -> String {
        try source(name).components(separatedBy: .newlines)
            .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }
            .joined(separator: "\n")
    }

    // MARK: - The file is opened as it is when the button is tapped (C-324)

    /// On Device B (Études Dev 2261) Trim opened "Unable to load media" and
    /// Share Outside Études attached nothing: the sheet kept the address of
    /// a temporary copy that the timer had cleared in the meantime.
    func testTrimAndShareOutsideOpenTheFileAsItIsNow() throws {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("oversized-current-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appendingPathComponent("clip.mov")
        let bytes = Data("video".utf8)
        try bytes.write(to: file)

        let listed = OversizedShareItem(id: UUID(), kind: .video, name: "",
                                        refusal: .tooLong(seconds: 99), fileURL: file)
        // Cleared after the sheet listed it.
        try FileManager.default.removeItem(at: file)
        XCTAssertFalse(FileManager.default.fileExists(atPath: OversizedShareVia(item: listed)!.url.path),
                       "this is the failure: the listed address no longer has a file")

        var asked = 0
        let current = listed.withCurrentFile { item in
            asked += 1
            XCTAssertEqual(item.id, listed.id)
            try? bytes.write(to: file)          // the editor makes the copy again
            return file
        }
        XCTAssertEqual(asked, 1)
        XCTAssertEqual(current.id, listed.id)
        XCTAssertEqual(current.refusal, listed.refusal)
        XCTAssertTrue(current.canTrim)
        let shared = try XCTUnwrap(OversizedShareVia(item: current)).url
        XCTAssertEqual(try Data(contentsOf: shared), bytes, "the share sheet is handed a real file")
        XCTAssertEqual(shared.lastPathComponent, "Video.mov")

        // An editor with nothing to offer leaves the item as listed.
        XCTAssertEqual(listed.withCurrentFile(nil), listed)
        XCTAssertEqual(listed.withCurrentFile { _ in nil }, listed)
    }

    func testBothEditorsHandTheSheetTheCurrentFileAndTheTimerKeepsItWhileTheyAreOpen() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("MOTIVO")
        func source(_ name: String) throws -> String {
            try String(contentsOf: root.appendingPathComponent(name), encoding: .utf8)
        }
        XCTAssertTrue(try source("AddEditSessionView+Oversized.swift").contains("currentFile: { item in"))
        XCTAssertTrue(try source("PostRecordDetailsView.swift").contains("currentFile: { item in"))
        let sheet = try source("OversizedShare.swift")
        XCTAssertTrue(sheet.contains("onTrim: { trimming = $0.withCurrentFile(currentFile) }"))
        // Share Outside Études: the current file, for a video's copy (C-75
        // step 6) and for every other kind.
        XCTAssertTrue(sheet.contains("let item = chosen.withCurrentFile(currentFile)"))
        XCTAssertTrue(sheet.contains("sharingVia = OversizedShareVia(item: item)"))
        XCTAssertTrue(try source("PracticeTimerView.swift")
            .contains("if !showReviewSheet && thoughtHandoff == nil { purgeStagedTempFiles() }"))
    }
}
