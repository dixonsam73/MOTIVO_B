import AVFoundation
import XCTest
@testable import Etudes

final class MediaTrimTests: XCTestCase {
    @MainActor
    func testSaveAsNewPlaysTheEditorsFileAfterItConsumesTheExport() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        for (kind, ext) in [(AttachmentKind.audio, "m4a"), (.video, "mp4")] {
            let original = folder.appendingPathComponent("original." + ext)
            let export = folder.appendingPathComponent("export." + ext)
            let staged = folder.appendingPathComponent(UUID().uuidString + "." + ext)
            try Data([1, 2, 3]).write(to: original)
            try Data([2]).write(to: export)
            let viewer = AttachmentViewerView(imageURLs: [], startIndex: 0,
                stageTrimmedCopy: { source, incoming, type in
                    XCTAssertEqual(source, original)
                    XCTAssertEqual(type, kind)
                    do { try FileManager.default.moveItem(at: incoming, to: staged) }
                    catch { XCTFail(error.localizedDescription); return nil }
                    return staged
                }, listeningMode: .attachment(.editor))
            let played = try XCTUnwrap(viewer.playbackURLForTrimmedCopy(source: original, export: export, kind: kind))
            XCTAssertEqual(played, staged)
            XCTAssertFalse(FileManager.default.fileExists(atPath: export.path))
            XCTAssertEqual(try Data(contentsOf: played), Data([2]))
            XCTAssertEqual(try Data(contentsOf: original), Data([1, 2, 3]))
        }
    }

    @MainActor
    func testSaveAsNewDoesNotSelectAMissingStagedFile() {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let viewer = AttachmentViewerView(imageURLs: [], startIndex: 0,
            stageTrimmedCopy: { _, _, _ in file }, listeningMode: .attachment(.editor))
        XCTAssertNil(viewer.playbackURLForTrimmedCopy(source: file, export: file, kind: .audio))
    }

    func testLayoutFollowsTheWindowAndTheRotatedMovie() {
        let pad = CGSize(width: 1210, height: 790)
        let portrait = CGSize(width: 834, height: 1166)
        let phone = CGSize(width: 750, height: 380)
        XCTAssertEqual(TrimLayout(size: pad, videoAspect: 16.0 / 9).arrangement, .wideVideo)
        XCTAssertEqual(TrimLayout(size: pad, videoAspect: 9.0 / 16).arrangement, .sideVideo)
        XCTAssertEqual(TrimLayout(size: pad, videoAspect: nil).arrangement, .audio)
        XCTAssertEqual(TrimLayout(size: portrait, videoAspect: 16.0 / 9).arrangement, .video)
        XCTAssertEqual(TrimLayout(size: phone, videoAspect: 16.0 / 9).arrangement, .sideVideo)
        XCTAssertEqual(TrimLayout(size: phone, videoAspect: nil).arrangement, .sideAudio)
        XCTAssertEqual(TrimLayout(size: CGSize(width: 402, height: 770), videoAspect: 0.5).arrangement, .video)
    }

    // MARK: - Trimming a video to share through Connected (C-75, step 4)

    func testATrimmerOpenedToShareAVideoStartsOnOneMinute() {
        let rule = TrimShareLength.connectedVideo
        XCTAssertEqual(rule.opening, 60)
        XCTAssertEqual(rule.maximum, 75)

        // The 1:34 video from the device check opens on its first minute.
        var long = TrimSelection(duration: 94, opening: rule.opening)
        XCTAssertEqual(long.start, 0)
        XCTAssertEqual(long.end, 60)
        XCTAssertEqual(long.duration, 94, "the whole recording is still there to choose from")
        XCTAssertEqual(long.adjust(.end, to: 80), 80, "and the selection can be made longer")

        // One shorter than a minute opens whole, as does any ordinary trim.
        XCTAssertEqual(TrimSelection(duration: 40, opening: rule.opening).end, 40)
        XCTAssertEqual(TrimSelection(duration: 94).end, 94)
        XCTAssertEqual(TrimSelection(duration: 94, opening: 0).end, 0.1, accuracy: 0.0001)
    }

    func testASelectionOverTheMaximumIsNotSavedAndSaysWhy() {
        let rule = TrimShareLength.connectedVideo
        XCTAssertTrue(rule.fits(60))
        XCTAssertTrue(rule.fits(75))
        // Judged as the readout shows it: 01:15.0 fits, 01:15.1 does not.
        XCTAssertTrue(rule.fits(75.04))
        XCTAssertEqual(TrimSelection.clock(75.04, tenths: true), "01:15.0")
        XCTAssertFalse(rule.fits(75.06))
        XCTAssertEqual(TrimSelection.clock(75.06, tenths: true), "01:15.1")
        XCTAssertFalse(rule.fits(94))
        // Whatever the trimmer saves, the share copy accepts.
        XCTAssertTrue(VideoShareCopy.fitsConnected(seconds: 75.04 + 0.1))

        XCTAssertEqual(rule.note(length: 60), "Connected videos can be up to 1:15. Only the trimmed copy will be shared.")
        XCTAssertEqual(rule.note(length: 94), "Shorten this to 1:15 or less to share it.")
    }

    func testOnlyAVideoTrimmedForSharingWorksToTheLength() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("MOTIVO")
        let trimmer = try String(contentsOf: root.appendingPathComponent("MediaTrimView.swift"), encoding: .utf8)
        // A recording, and any trim made in the journal, is left as it was.
        XCTAssertTrue(trimmer.contains("copyOnly && mediaType == .video ? .connectedVideo : nil"))
        XCTAssertTrue(trimmer.contains("opening: shareLength?.opening"))
        XCTAssertTrue(trimmer.contains("selection = TrimSelection(duration: seconds, opening: opening)"))
        XCTAssertTrue(trimmer.contains(".disabled(!fitsShare)"))
        // Both routes that trim in order to share open it that way.
        let viewer = try String(contentsOf: root.appendingPathComponent("AttachmentViewerView.swift"), encoding: .utf8)
        XCTAssertTrue(viewer.contains("copyOnly: trimForShare"))
        let sheet = try String(contentsOf: root.appendingPathComponent("OversizedShare.swift"), encoding: .utf8)
        XCTAssertTrue(sheet.contains("copyOnly: true,"))
        let timer = try String(contentsOf: root.appendingPathComponent("PracticeTimerView+Sheets.swift"), encoding: .utf8)
        XCTAssertFalse(timer.contains("copyOnly"))
    }

    func testClockCarriesAcrossMinutesWithoutRoundingTheCut() {
        var trim = TrimSelection(duration: 78)
        let cut = trim.adjust(.start, to: 59.979)
        XCTAssertEqual(TrimSelection.clock(cut, tenths: true), "01:00.0")
        XCTAssertEqual(TrimSelection.clock(60.2, tenths: true), "01:00.2")
        XCTAssertEqual(trim.start, 59.979)
        XCTAssertEqual(trim.length, 18.021, accuracy: 0.0001)
    }

    func testHandlesStayOrderedAndInsideEvenAVeryShortClip() {
        var trim = TrimSelection(duration: 3)
        XCTAssertEqual(trim.adjust(.start, to: 8), 2.9, accuracy: 0.0001)
        XCTAssertEqual(trim.adjust(.start, to: -2), 0)
        XCTAssertEqual(trim.adjust(.end, to: -1), 0.1)
        XCTAssertEqual(trim.adjust(.end, to: 10), 3)
        var short = TrimSelection(duration: 0.04)
        XCTAssertEqual(short.adjust(.start, to: 0.01), 0)
        XCTAssertEqual(short.adjust(.end, to: 0.02), 0.04)
    }

    func testBothGripsCanBePickedOnASubpixelSelection() {
        var trim = TrimSelection(duration: 3600)
        _ = trim.adjust(.start, to: 12)
        _ = trim.adjust(.end, to: 12.1)
        let track = TrimTrack(width: 320, selection: trim, grip: 15)
        XCTAssertGreaterThan(track.handles.upperBound - track.handles.lowerBound, track.grip)
        XCTAssertEqual(track.target(at: track.handles.lowerBound), .start)
        XCTAssertEqual(track.target(at: track.handles.upperBound), .end)
        XCTAssertEqual(track.target(at: 160), .playhead)
    }

    @MainActor
    func testAudioWaveformAndPausedNavigationStayInsideTheSelectedRange() async throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID()).wav")
        defer { try? FileManager.default.removeItem(at: url) }
        let format = try XCTUnwrap(AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1))
        let buffer = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 44_100))
        buffer.frameLength = 44_100
        let channel = try XCTUnwrap(buffer.floatChannelData)[0]
        channel.update(repeating: 0, count: 44_100)
        channel[22_050] = 0.5
        let file = try AVAudioFile(forWriting: url, settings: format.settings)
        try file.write(from: buffer)
        file.close()

        let model = MediaTrimView.Model()
        defer { model.teardown() }
        await model.load(url: url, mediaType: .audio)
        XCTAssertNil(model.alert)
        XCTAssertEqual(model.waveform?.levels.max(), 255)
        model.adjust(.start, to: 0.2)
        model.adjust(.end, to: 0.8)
        XCTAssertEqual(model.scrubPosition, 0.8)
        model.skip(-10)
        XCTAssertEqual(model.scrubPosition, 0.2)
        model.adjust(.playhead, to: 0.57)
        XCTAssertEqual(model.scrubPosition, 0.57)
        model.skip(10)
        XCTAssertEqual(model.scrubPosition, 0.8)
        XCTAssertFalse(model.isPlaying)
        model.play()
        XCTAssertEqual(model.scrubPosition, 0.2)
        XCTAssertEqual(model.player?.currentItem?.forwardPlaybackEndTime.seconds, 0.8)
    }

    // MARK: - C-321: a lossless recording is never replaced by its trim

    /// One second of a quiet tone in the given format.
    private func recording(_ ext: String, _ settings: [String: Any]) throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID()).\(ext)")
        addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        let format = try XCTUnwrap(AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1))
        let buffer = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 44_100))
        buffer.frameLength = 44_100
        let channel = try XCTUnwrap(buffer.floatChannelData)[0]
        for n in 0..<44_100 { channel[n] = 0.2 * Float(sin(2 * Double.pi * 440 * Double(n) / 44_100)) }
        let file = try AVAudioFile(forWriting: url, settings: settings, commonFormat: .pcmFormatFloat32, interleaved: false)
        try file.write(from: buffer)
        file.close()
        return url
    }

    private static let wav: [String: Any] = [AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: 44_100,
        AVNumberOfChannelsKey: 1, AVLinearPCMBitDepthKey: 24, AVLinearPCMIsFloatKey: false, AVLinearPCMIsBigEndianKey: false]
    private static let alac: [String: Any] = [AVFormatIDKey: kAudioFormatAppleLossless, AVSampleRateKey: 44_100,
        AVNumberOfChannelsKey: 1, AVEncoderBitDepthHintKey: 16]
    private static let aac: [String: Any] = [AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 44_100, AVNumberOfChannelsKey: 1]

    func testWhichSoundIsLossless() async throws {
        XCTAssertTrue(TrimLossless.isLossless(kAudioFormatLinearPCM))
        XCTAssertTrue(TrimLossless.isLossless(kAudioFormatAppleLossless))
        XCTAssertTrue(TrimLossless.isLossless(kAudioFormatFLAC))
        XCTAssertFalse(TrimLossless.isLossless(kAudioFormatMPEG4AAC))
        XCTAssertFalse(TrimLossless.isLossless(kAudioFormatMPEGLayer3))

        for (ext, settings, lossless) in [("wav", Self.wav, true), ("m4a", Self.alac, true), ("m4a", Self.aac, false)] {
            let found = await TrimLossless.holdsLosslessSound(AVURLAsset(url: try recording(ext, settings)))
            XCTAssertEqual(found, lossless, "\(ext) \(settings[AVFormatIDKey] ?? "")")
        }
        let unreadable = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID()).m4a")
        try Data("not sound".utf8).write(to: unreadable)
        addTeardownBlock { try? FileManager.default.removeItem(at: unreadable) }
        let unknown = await TrimLossless.holdsLosslessSound(AVURLAsset(url: unreadable))
        XCTAssertNil(unknown)

        // Replace waits for the answer, and an unknown is not a yes.
        XCTAssertTrue(TrimLossless.canReplace(audioIsLossless: false))
        XCTAssertFalse(TrimLossless.canReplace(audioIsLossless: true))
        XCTAssertFalse(TrimLossless.canReplace(audioIsLossless: nil))
    }

    @MainActor
    func testALosslessRecordingIsNotReplacedAndCanStillBeSavedAsNew() async throws {
        let url = try recording("wav", Self.wav)
        let original = try Data(contentsOf: url)
        let model = MediaTrimView.Model()
        defer { model.teardown() }
        XCTAssertNil(model.losslessSound, "not known before the file is read")
        await model.load(url: url, mediaType: .audio)
        XCTAssertEqual(model.losslessSound, true)
        model.adjust(.start, to: 0.2)
        model.adjust(.end, to: 0.8)

        model.export(mode: .replaceOriginal) { _ in XCTFail("a lossless original was offered for replacement") }
        XCTAssertFalse(model.isExporting, "Replace does not start")

        let saved = expectation(description: "saved as new")
        var copy: URL?
        model.export(mode: .saveAsNew) { copy = $0; saved.fulfill() }
        await fulfillment(of: [saved], timeout: 20)
        let made = try XCTUnwrap(copy)
        addTeardownBlock { try? FileManager.default.removeItem(at: made) }
        XCTAssertNotEqual(made, url)
        let length = try await AVURLAsset(url: made).load(.duration).seconds
        XCTAssertEqual(length, 0.6, accuracy: 0.1)
        XCTAssertEqual(try Data(contentsOf: url), original, "the original is untouched")
    }

    @MainActor
    func testACompressedRecordingCanStillBeReplaced() async throws {
        let url = try recording("m4a", Self.aac)
        let model = MediaTrimView.Model()
        defer { model.teardown() }
        await model.load(url: url, mediaType: .audio)
        XCTAssertEqual(model.losslessSound, false)
        model.adjust(.start, to: 0.2)
        model.adjust(.end, to: 0.8)
        let replaced = expectation(description: "replaced")
        model.export(mode: .replaceOriginal) { made in
            try? FileManager.default.removeItem(at: made)
            replaced.fulfill()
        }
        await fulfillment(of: [replaced], timeout: 20)
    }

    func testTheTrimmerHidesReplaceForALosslessRecordingAndSaysWhy() throws {
        let path = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("MOTIVO/MediaTrimView.swift")
        let text = try String(contentsOf: path, encoding: .utf8)
        XCTAssertTrue(text.contains("if !copyOnly && !losslessOriginal {"))
        XCTAssertTrue(text.contains(".disabled(!canReplace)"))
        XCTAssertTrue(text.contains("?? (losslessOriginal && !copyOnly ? TrimLossless.note : nil)"))
        XCTAssertEqual(TrimLossless.note, "Trimming may reduce audio quality. Your lossless original will be kept.")
    }
}
