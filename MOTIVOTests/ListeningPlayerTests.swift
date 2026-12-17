import XCTest
import AVFoundation
@testable import Etudes

final class ListeningPlayerTests: XCTestCase {
    func testTimerAndJournalOfferLoopsWhileEditorsKeepNavigationAndEditing() {
        let timer = AudioListeningMode.attachment(.timer)
        let editor = AudioListeningMode.attachment(.editor)
        XCTAssertTrue(timer.hasEditingTools)
        XCTAssertTrue(editor.hasEditingTools)
        XCTAssertFalse(AudioListeningMode.journal.hasEditingTools)
        for ext in ["m4a", "mov"] {
            let clip = URL(fileURLWithPath: "/take.\(ext)")
            XCTAssertTrue(timer.usesLocalPlayer(for: clip))
            XCTAssertTrue(timer.allowsLoop(for: clip))
            XCTAssertTrue(editor.usesLocalPlayer(for: clip))
            XCTAssertFalse(editor.allowsLoop(for: clip))
            XCTAssertTrue(AudioListeningMode.journal.usesLocalPlayer(for: clip))
            XCTAssertTrue(AudioListeningMode.journal.allowsLoop(for: clip))
            XCTAssertFalse(AudioListeningMode.feed([:]).usesLocalPlayer(for: clip))
            XCTAssertFalse(AudioListeningMode.feed([:]).allowsLoop(for: clip))
        }
    }

    func testRemoteClipsNeverOfferLocalNavigationOrLoops() throws {
        let stream = try XCTUnwrap(URL(string: "https://example.invalid/recording"))
        for mode: AudioListeningMode in [.journal, .attachment(.timer), .attachment(.editor), .feed([:])] {
            XCTAssertFalse(mode.usesLocalPlayer(for: stream))
            XCTAssertFalse(mode.allowsLoop(for: stream))
        }
    }

    func testPassageCannotCrossOrEscapeAndClearRestoresNormalPlayback() {
        var p = AudioPassage(isOpen: true)
        p.move(.b, to: 34, duration: 78)
        XCTAssertNil(p.b)
        p.move(.a, to: 17, duration: 78)
        XCTAssertFalse(p.canMark(.b, at: 17, duration: 78))
        XCTAssertTrue(p.canMark(.b, at: 34, duration: 78))
        p.move(.b, to: 34, duration: 78)
        XCTAssertEqual(p.range, 17..<34)
        XCTAssertEqual(p.playbackPosition(24), 24)
        XCTAssertEqual(p.playbackPosition(34), 17)
        XCTAssertEqual(p.playbackPosition(78), 17)
        p.move(.a, to: 50, duration: 78)
        XCTAssertEqual(p.a, 34 - AudioPassage.minimum)
        p.move(.b, to: 100, duration: 78)
        XCTAssertEqual(p.b, 78)
        p = AudioPassage()
        XCTAssertNil(p.range)
        XCTAssertEqual(p.playbackPosition(34), 34)
    }

    func testSuspendingAllowsFreePlaybackUntilResumedOrCleared() {
        var p = AudioPassage()
        p.toggleLoop()
        p.move(.a, to: 17, duration: 78)
        p.move(.b, to: 34, duration: 78)
        XCTAssertEqual(p.repeatingRange, 17..<34)

        p.toggleLoop()
        XCTAssertTrue(p.isOpen)
        XCTAssertEqual(p.range, 17..<34)
        XCTAssertNil(p.repeatingRange)
        for time in [4.0, 27, 34, 61] {
            XCTAssertEqual(p.playbackPosition(time), time)
        }

        p.toggleLoop()
        XCTAssertEqual(p.repeatingRange, 17..<34)
        XCTAssertEqual(p.playbackPosition(61), 17)
        p.toggleLoop()
        p.move(.b, to: 38, duration: 78)
        XCTAssertNil(p.repeatingRange)
        p.toggleLoop()
        XCTAssertEqual(p.repeatingRange, 17..<38)

        p.toggleLoop()
        p = AudioPassage(isOpen: true)
        XCTAssertNil(p.range)
        XCTAssertFalse(p.isSuspended)
        p.move(.a, to: 2, duration: 78)
        p.move(.b, to: 5, duration: 78)
        XCTAssertEqual(p.repeatingRange, 2..<5)
    }

    func testResumingRevealsThePassageWithoutLosingZoomUnnecessarily() {
        var w = AudioWindow()
        w.reveal(17..<34, duration: 240)
        XCTAssertNil(w.detail)
        w.zoom(around: 200, duration: 240)
        w.reveal(17..<34, duration: 240)
        XCTAssertEqual(w.detail, 0...60)
        w.reveal(40..<55, duration: 240)
        XCTAssertEqual(w.detail, 0...60)
        w.reveal(90..<180, duration: 240)
        XCTAssertEqual(w.detail, 90...180)
    }

    func testDoubleTapIncludesShortTakesAndKeepsTheMinuteShortcut() {
        var w = AudioWindow()
        w.zoom(around: 4, duration: 10)
        XCTAssertNil(w.detail)
        w.zoom(around: 4, duration: 12)
        XCTAssertEqual(w.detail, 0...10)
        w.zoom(around: 42, duration: 60)
        XCTAssertEqual(w.detail, 27...57)
        w.zoom(around: 0, duration: 1200)
        XCTAssertEqual(w.detail, 0...60)
        w.zoom(around: 510, duration: 1200)
        w.follow(504, duration: 1200)
        XCTAssertEqual(w.detail, 480...540)
        XCTAssertEqual(AudioWindow.timestamp(504), "08:24")
        w.follow(1190, duration: 1200)
        XCTAssertEqual(w.detail, 1140...1200)
        XCTAssertEqual(AudioWindow().visible(1200), 0...1200)
    }

    func testPinchingIsContinuousAndKeepsTheAudioUnderTheMovingMidpoint() {
        var w = AudioWindow()
        let pinch = AudioWindow.Pinch(visible: w.visible(240), midpoint: 0.25, distance: 50)
        w.magnify(pinch, midpoint: 0.25, distance: 75, duration: 240)
        XCTAssertEqual(w.detail, 20...180)
        w.magnify(pinch, midpoint: 0.4, distance: 100, duration: 240)
        XCTAssertEqual(w.detail, 12...132) // 12 + 40% of 120 is still 60 seconds
        let second = AudioWindow.Pinch(visible: w.visible(240), midpoint: 0.4, distance: 40)
        w.magnify(second, midpoint: 0.4, distance: 160, duration: 240)
        XCTAssertEqual(w.detail, 48...78)
        w.magnify(second, midpoint: 0.4, distance: 20, duration: 240)
        XCTAssertNil(w.detail)
    }

    func testPinchLimitAndOverviewTravelPreserveTheSelectedScale() {
        var w = AudioWindow()
        let pinch = AudioWindow.Pinch(visible: w.visible(35), midpoint: 0.5, distance: 50)
        w.magnify(pinch, midpoint: 0.5, distance: 250, duration: 35)
        XCTAssertEqual(w.detail, 12.5...22.5)
        w.centre(on: 1, duration: 35)
        XCTAssertEqual(w.detail, 0...10)
        w.follow(33, duration: 35)
        XCTAssertEqual(w.detail, 25...35)
        w.magnify(pinch, midpoint: 0.5, distance: 100, duration: 35)
        w.centre(on: 15, duration: 35)
        XCTAssertEqual(w.detail, 6.25...23.75)
        w.magnify(pinch, midpoint: 0.5, distance: 1, duration: 35)
        XCTAssertNil(w.detail)
    }

    func testNarrowAttacksSurviveZoomAndReduction() {
        let take = RecordingWaveform(levels: [0, 0, 0, 245, 0, 1, 0, 29], duration: 4)
        XCTAssertEqual(take.bars(count: 2), [245, 29])
        XCTAssertEqual(take.bars(count: 4, in: 0.5...1), [0, 1, 0, 29])
        XCTAssertEqual(take.bars(count: 2, in: 0.25...0.5), [0, 245])
        XCTAssertEqual(take.bars(count: 16).count, 16)
    }

    func testSilentAndOppositePhaseAudioAndReplacedFile() async throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID()).wav")
        defer { try? FileManager.default.removeItem(at: url) }
        let format = try XCTUnwrap(AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 2))
        func write(_ frames: AVAudioFrameCount, withPeak: Bool) throws {
            let file = try AVAudioFile(forWriting: url, settings: format.settings)
            let buffer = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames))
            buffer.frameLength = frames
            let channels = try XCTUnwrap(buffer.floatChannelData)
            for channel in 0..<2 {
                channels[channel].update(repeating: 0, count: Int(frames))
                if withPeak { channels[channel][Int(frames)-1] = channel == 0 ? 0.25 : -0.25 }
            }
            try file.write(from: buffer)
        }
        try write(44100, withPeak: false)
        let first = try await RecordingWaveform.local(url: url, duration: 1)
        XCTAssertEqual(first?.levels, [UInt8](repeating: 0, count: 100))
        try write(44200, withPeak: true)
        let second = try await RecordingWaveform.local(url: url, duration: 1.002)
        XCTAssertEqual(second?.levels.count, 101)
        XCTAssertEqual(second?.levels.last, 255)
    }

    func testActualAACConversionThroughPostAndBackToViewer() async throws {
        let source = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "noise60.wav", withExtension: nil))
        let destination = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID()).m4a")
        defer { try? FileManager.default.removeItem(at: destination) }
        let output = try await ConnectedAudioDerivative.make(from: source, to: destination)
        let value = try XCTUnwrap(output.waveform)
        XCTAssertEqual(value.utf8.count, 688)
        let ref = ["kind": "audio", "path": "take.m4a", "thumbnail": "true", RecordingWaveform.feedKey: value]
        var patch = HTTPBackendPublishService.attachmentsPatchPayload(refs: [ref])
        patch["id"] = UUID().uuidString
        let post = try JSONDecoder().decode(BackendPost.self, from: JSONSerialization.data(withJSONObject: patch))
        let refRead = try XCTUnwrap(BackendSessionViewModel(post: post, currentUserID: nil).attachmentRefs.first)
        XCTAssertTrue(refRead.isThumbnail)
        let preview = try XCTUnwrap(RecordingWaveform.fromFeed(refRead.waveform))
        XCTAssertEqual(preview.levels.count, 512)
        XCTAssertEqual(preview.duration, output.seconds, accuracy: 0.01)
        let local = try await RecordingWaveform.local(url: source, duration: output.seconds)
        XCTAssertEqual(local?.feedValue, value)
        let uploaded = try await RecordingWaveform.local(url: destination, duration: output.seconds)
        XCTAssertFalse(try XCTUnwrap(uploaded).levels.isEmpty)
    }

    func testAbsentOrInvalidPreviewsFallBackAndDoNotCrossAttachments() throws {
        for bad: String? in [nil, "", "not a waveform", String(repeating: "A", count: 688)] {
            XCTAssertNil(RecordingWaveform.fromFeed(bad))
        }
        let a = try XCTUnwrap(URL(string: "https://example.invalid/1"))
        let b = try XCTUnwrap(URL(string: "https://example.invalid/2"))
        let preview = try XCTUnwrap(RecordingWaveform(levels: [0, 255], duration: 15).feedValue)
        let mode = AudioListeningMode.feed([a: preview])
        XCTAssertNotNil(mode.preview(for: a))
        XCTAssertNil(mode.preview(for: b))
        let image = BackendSessionViewModel.parseAttachmentDictArray([
            ["kind": "image", "path": "photo", RecordingWaveform.feedKey: preview]])
        XCTAssertNil(image.first?.waveform)
    }
}
