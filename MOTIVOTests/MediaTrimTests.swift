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
}
