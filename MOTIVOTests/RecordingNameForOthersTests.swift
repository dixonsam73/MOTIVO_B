//
//  RecordingNameForOthersTests.swift
//  MOTIVOTests
//
//  C-326. A Timer recording the member never renamed is saved under the
//  date and time it was made, and its file is named after it. Nobody else
//  is told that: it leaves Études as "Recording", by every route, and the
//  owner's own titles and chosen names are left as they are.
//

import XCTest
@testable import Etudes

final class RecordingNameForOthersTests: XCTestCase {

    /// The Timer's own titles, made the way the Timer makes them.
    private func timerTitles() -> [String] {
        let format = DateFormatter()
        format.locale = Locale(identifier: "en_US_POSIX")
        format.dateFormat = "yyyyLLLdd_HH:mm"
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = format.timeZone
        return (1...12).map { month in
            let date = calendar.date(from: DateComponents(year: 2027, month: month, day: 3 + month, hour: month, minute: 59 - month))!
            return format.string(from: date).lowercased()
        }
    }

    @MainActor
    func testEveryFormOfAnAutomaticTitleIsRecognised() {
        let titles = timerTitles()
        XCTAssertEqual(titles.first, "2027jan04_01:58", "the Timer's format, which the source pin below holds to")
        for title in titles {
            XCTAssertTrue(RecordingAutoTitles.isAutomatic(title), title)
            XCTAssertTrue(ThoughtMediaSummaryBuilder.isGeneratedName(title), "the journal's own check agrees on the plain form: \(title)")
            // As a saved file's name, and as the name of a file for another app.
            let onDisk = AttachmentStore.safeFilenameStem(title)
            XCTAssertNotEqual(onDisk, title, "a colon cannot be in a file's name")
            for form in [onDisk, onDisk + "-1", onDisk + "-12", OversizedShareVia.safe(title),
                         title + "_1", title + "_2_1", AttachmentStore.safeFilenameStem(title + "_1"), onDisk + "_1-1",
                         onDisk + ".m4a", onDisk + "_1.wav", title.uppercased(), "  " + title + "\n"] {
                XCTAssertTrue(RecordingAutoTitles.isAutomatic(form), form)
            }
        }
    }

    func testANameTheMemberChoseIsNotAnAutomaticTitle() {
        for name in ["Bass exercise_1", "Bass exercise", "Bass exercise_1.m4a", "Again", "Recording", "Take 3", "",
                     "2027", "2027jan01", "jan01_18:52", "2027jan01_18:5", "2027jan01_8:52", "2027foo01_18:52",
                     "2027jan01_18:52 take 2", "Scales 2027jan01_18:52", "2027jan01_18:52_slow", "2027jan01_18:52_1b",
                     "2027-01-01 18:52", "1 Jan 2027, 18:52", UUID().uuidString, UUID().uuidString + ".m4a"] {
            XCTAssertFalse(RecordingAutoTitles.isAutomatic(name), name)
        }
    }

    func testTheNameOtherPeopleAreGiven() {
        XCTAssertEqual(RecordingAutoTitles.nameForOthers("2027jan01_18:52", kind: "audio"), "Recording")
        XCTAssertEqual(RecordingAutoTitles.nameForOthers("2027jan01_18:52_1", kind: " Audio "), "Recording")
        XCTAssertEqual(RecordingAutoTitles.nameForOthers("2027jan01_18:52", kind: "video"), "Video")
        XCTAssertEqual(RecordingAutoTitles.nameForOthers("Bass exercise_1", kind: "audio"), "Bass exercise_1")
        XCTAssertEqual(RecordingAutoTitles.nameForOthers("  Scale study ", kind: "video"), "Scale study")
        XCTAssertEqual(RecordingAutoTitles.nameForOthers("", kind: "audio"), "Recording")
        // Only recordings and videos: a score or a photo keeps its name.
        XCTAssertEqual(RecordingAutoTitles.nameForOthers("Étude 3.pdf", kind: "pdf"), "Étude 3.pdf")
        XCTAssertEqual(RecordingAutoTitles.nameForOthers("2027jan01_18:52", kind: "image"), "2027jan01_18:52")
    }

    // MARK: - A Person or an Ensemble

    func testADateTitledRecordingIsSentAsRecordingAndTheSenderStillSeesItsDate() {
        let file = URL(fileURLWithPath: "/tmp/2027jan01_18-52.m4a")
        func request(_ title: String) -> ConnectedSessionAttachmentShareRequest {
            .init(title: title, url: file, mimeType: "audio/mp4", pageCount: 0)
        }
        for title in ["2027jan01_18:52", "2027jan01_18:52_1", "2027jan01_18-52.m4a"] {
            XCTAssertEqual(request(title).memberName, "", "nothing of it is sent: \(title)")
            XCTAssertEqual(request(title).senderName, title, "the sender's own screens keep it")
        }
        for name in ["Bass exercise_1", "Bass exercise"] {
            XCTAssertEqual(request(name).memberName, name)
            XCTAssertEqual(request(name).senderName, name)
        }
    }

    // MARK: - Another app

    func testAFileCalledByItsDateOrItsIdDoesNotLeaveUnderThatName() {
        func file(_ name: String) -> URL { URL(fileURLWithPath: "/tmp/" + name) }
        XCTAssertTrue(RecordingAutoTitles.fileNameMustNotLeave(file("2027jan01_18-52.m4a")))
        XCTAssertTrue(RecordingAutoTitles.fileNameMustNotLeave(file("2027jan01_18-52_1-1.m4a")))
        XCTAssertTrue(RecordingAutoTitles.fileNameMustNotLeave(file(UUID().uuidString + ".jpg")))
        XCTAssertFalse(RecordingAutoTitles.fileNameMustNotLeave(file("Bass exercise_1.m4a")))
        XCTAssertFalse(RecordingAutoTitles.fileNameMustNotLeave(file("Again.wav")))
    }

    func testTheTooLargeSheetShowsTheDateAndSharesTheFileAsRecording() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("c326-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appendingPathComponent("2027jan01_18-52.m4a")
        try Data("sound".utf8).write(to: file)

        func item(_ kind: AttachmentKind, _ name: String) -> OversizedShareItem {
            .init(id: UUID(), kind: kind, name: name, refusal: .tooLarge(bytes: 60_000_000), fileURL: file)
        }
        let recording = item(.audio, "2027jan01_18:52")
        XCTAssertEqual(OversizedShareCopy.displayName(recording), "2027jan01_18:52", "the owner's own row is unchanged")
        XCTAssertEqual(OversizedShareCopy.nameForOthers(recording), "Recording")
        XCTAssertEqual(OversizedShareCopy.nameForOthers(item(.audio, "")), "Recording")
        XCTAssertEqual(OversizedShareCopy.nameForOthers(item(.audio, "Bass exercise_1")), "Bass exercise_1")
        XCTAssertEqual(OversizedShareCopy.nameForOthers(item(.video, "2027jan01_18:52")), "Video")
        XCTAssertEqual(OversizedShareCopy.nameForOthers(item(.pdf, "Étude 3")), "Étude 3")

        let leaving = try XCTUnwrap(OversizedShareVia(item: recording)).url
        addTeardownBlock { try? FileManager.default.removeItem(at: leaving.deletingLastPathComponent()) }
        XCTAssertEqual(leaving.lastPathComponent, "Recording.m4a")
        XCTAssertEqual(try Data(contentsOf: leaving), Data("sound".utf8))
        XCTAssertTrue(FileManager.default.fileExists(atPath: file.path), "the journal's file keeps its name")

        let named = try XCTUnwrap(OversizedShareVia(item: item(.audio, "Bass exercise_1"))).url
        addTeardownBlock { try? FileManager.default.removeItem(at: named.deletingLastPathComponent()) }
        XCTAssertEqual(named.lastPathComponent, "Bass exercise_1.m4a")
    }

    /// A file called by its date or its id never leaves under that name:
    /// not when the member's name for it holds nothing a file name can (a
    /// recording renamed "?"), and not when no other file can be made.
    func testTheOriginalFileNameIsNeverTheFallback() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("c326-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appendingPathComponent("2027jan01_18-52.m4a")
        try Data("sound".utf8).write(to: file)
        func item(_ name: String, at url: URL) -> OversizedShareItem {
            .init(id: UUID(), kind: .audio, name: name, refusal: .tooLarge(bytes: 60_000_000), fileURL: url)
        }
        func leaving(_ url: URL) -> String {
            addTeardownBlock { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
            return url.lastPathComponent
        }

        // A name with nothing usable in it: "Recording", not the date.
        XCTAssertEqual(OversizedShareVia.safe("?"), "")
        for name in ["?", " / ", "", "2027jan01_18:52"] {
            XCTAssertEqual(leaving(try OversizedShareVia.renamed(file, as: name, generic: "Recording")), "Recording.m4a", name)
            let fromSheet = try XCTUnwrap(OversizedShareVia(item: item(name, at: file)), name).url
            XCTAssertEqual(leaving(fromSheet), "Recording.m4a", name)
        }
        XCTAssertEqual(leaving(try OversizedShareVia.renamed(file, as: "Bass exercise_1", generic: "Recording")), "Bass exercise_1.m4a")

        // Neither a link nor a copy can be made: nothing leaves.
        let missing = folder.appendingPathComponent("2027feb02_09-15.m4a")
        XCTAssertThrowsError(try OversizedShareVia.renamed(missing, as: "?", generic: "Recording")) {
            XCTAssertTrue($0 is OversizedShareVia.CouldNotRename)
        }
        XCTAssertThrowsError(try OversizedShareVia.renamed(missing, as: "Bass exercise", generic: "Recording"))
        XCTAssertNil(OversizedShareVia(item: item("?", at: missing)), "the sheet then says it could not be prepared")
        XCTAssertNil(OversizedShareVia(item: item("Bass exercise", at: missing)))
        XCTAssertEqual(OversizedShareCopy.couldNotPrepare(.audio), "This couldn’t be prepared for sharing.")

        // A file with a name of its own may still leave under it.
        let own = folder.appendingPathComponent("Bass exercise.m4a")
        try Data("sound".utf8).write(to: own)
        XCTAssertFalse(RecordingAutoTitles.fileNameMustNotLeave(own))
        XCTAssertEqual(OversizedShareVia.named(own, as: "?"), own)
    }

    // MARK: - Every route applies it

    func testEveryRouteOutAppliesTheRule() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("MOTIVO")
        func source(_ name: String) throws -> String {
            try String(contentsOf: root.appendingPathComponent(name), encoding: .utf8)
        }
        // The Timer still makes its titles in the form the rule recognises.
        XCTAssertTrue(try source("PracticeTimerView.swift").contains("df.dateFormat = \"yyyyLLLdd_HH:mm\""))

        // The Feed: the one place a post's attachment is given a name.
        let feed = try source("BackendShim.swift")
        XCTAssertEqual(feed.components(separatedBy: "ref[\"display_name\"] = ").count - 1, 1)
        XCTAssertTrue(feed.contains("ref[\"display_name\"] = RecordingAutoTitles.nameForOthers(displayName, kind: item.kind)"))

        // A Person or an Ensemble: both names come from the member's own.
        let flow = try source("ConnectedAttachmentShareUI.swift")
        XCTAssertTrue(flow.contains("return RecordingAutoTitles.isAutomatic(trimmed) ? \"\" : trimmed"))
        XCTAssertTrue(flow.contains("filename: item.memberName.isEmpty ? sessionAttachmentName(for: item) : item.title,"))
        XCTAssertTrue(flow.contains("attachmentName: sessionAttachmentName(for: item),"))
        XCTAssertTrue(flow.contains("!title.isEmpty && !item.memberName.isEmpty"))

        // Another app, from the share screen and from the too-large sheet.
        XCTAssertTrue(flow.contains("RecordingAutoTitles.fileNameMustNotLeave(file) {"))
        XCTAssertTrue(flow.contains("return .file(try OversizedShareVia.renamed("))
        XCTAssertTrue(flow.contains("if error is OversizedShareVia.CouldNotRename, case .sessionAttachment(let item) = request {"))
        XCTAssertTrue(flow.contains("shareVideoOutside(url, name: item.memberName)"))
        let sheet = try source("OversizedShare.swift")
        XCTAssertTrue(sheet.contains("if RecordingAutoTitles.fileNameMustNotLeave(source) {"))
        XCTAssertTrue(sheet.contains("guard let renamed = try? Self.renamed("))
        XCTAssertTrue(sheet.contains("for: source, name: OversizedShareCopy.nameForOthers(item)))"))
    }
}
