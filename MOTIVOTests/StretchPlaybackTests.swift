import AVFoundation
import XCTest
@testable import Etudes

@MainActor
final class StretchPlaybackTests: XCTestCase {
    private func fixture(_ name: String = "tone60", _ ext: String = "wav") throws -> URL {
        try XCTUnwrap(Bundle(for: Self.self).url(forResource: name, withExtension: ext))
    }

    private func waitUntil(_ condition: () -> Bool, file: StaticString = #filePath, line: UInt = #line) async throws {
        for _ in 0..<150 {
            if condition() { return }
            try await Task.sleep(for: .milliseconds(20))
        }
        XCTFail("Playback did not reach the expected state", file: file, line: line)
    }

    func testNativeCueNeverStartsEarlyAndReleasesOnLoopReturn() async throws {
        let player = AudioPlayerController()
        defer { player.stop() }
        player.passage = 4..<6.25
        player.play(url: try fixture(), rate: .normal, from: 6, muted: true)
        XCTAssertGreaterThanOrEqual(player.currentTime, 6)
        try await waitUntil { (4..<5).contains(player.currentTime) }
        player.passage = nil
        player.setCurrentTime(2)
        XCTAssertEqual(player.currentTime, 2, accuracy: 0.08)
        player.stop()
        XCTAssertEqual(player.currentTime, 0)
    }

    func testSpeedChangesSeekMutePauseAndReturnToNativePlayback() async throws {
        let player = AudioPlayerController()
        defer { player.stop() }
        player.play(url: try fixture(), rate: .normal, from: 7, muted: true)
        XCTAssertFalse(player.usesSignalsmith)
        try await waitUntil { player.currentTime > 7.05 }
        let initial = player.currentTime
        player.rate = .half
        XCTAssertEqual(player.currentTime, initial, accuracy: 0.08)
        try await waitUntil { player.currentTime > initial + 0.12 }
        XCTAssertTrue(player.usesSignalsmith)
        player.setCurrentTime(24)
        player.rate = .threeQuarters
        try await waitUntil { player.currentTime > 24.12 }
        XCTAssertTrue(player.usesSignalsmith)
        XCTAssertEqual(player.volume, 0)
        player.pause()
        let paused = player.currentTime
        XCTAssertEqual(paused, 24.12, accuracy: 0.2)
        XCTAssertFalse(player.isPlaying)
        player.rate = .oneAndAHalf
        try await Task.sleep(for: .milliseconds(100))
        XCTAssertEqual(player.currentTime, paused, accuracy: 0.01)
        player.resume()
        try await waitUntil { player.currentTime > paused + 0.12 }
        XCTAssertTrue(player.usesSignalsmith)
        let position = player.currentTime
        player.rate = .normal
        XCTAssertFalse(player.usesSignalsmith)
        XCTAssertEqual(player.currentTime, position, accuracy: 0.08)
        XCTAssertTrue(player.isPlaying)
        XCTAssertEqual(player.volume, 0)
    }

    func testFineChangesDuringACachedLoopCrossNativeSpeedInBothDirections() async throws {
        let player = AudioPlayerController()
        defer { player.stop() }
        let loop = 17.1..<17.67
        player.passage = loop
        player.play(url: try fixture(), rate: PlaybackRate(tick: 17), from: loop.lowerBound, muted: true)
        try await waitUntil { player.currentTime > 17.4 }
        for tick in [19, 20, 21, 20, 19, 13] {
            let before = player.currentTime
            player.rate = PlaybackRate(tick: tick)
            XCTAssertEqual(player.currentTime, before, accuracy: 0.06)
            XCTAssertEqual(player.usesSignalsmith, tick != 20)
            try await waitUntil { abs(player.currentTime - before) > 0.1 }
            XCTAssertTrue(loop.contains(player.currentTime))
            XCTAssertTrue(player.isPlaying)
            XCTAssertEqual(player.volume, 0)
        }
        player.pause()
        player.rate = .normal
        XCTAssertFalse(player.isPlaying)
        XCTAssertEqual(player.passage, loop)
    }

    func testRapidRateChangesCancelOnSeekPauseAndStop() async throws {
        // Leave volume up to exercise the real fades without playing sound.
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let player = AudioPlayerController()
        defer { player.stop() }
        player.play(url: try OpenAudioTests.silentMP3(in: dir), rate: .normal)
        player.volume = 0.65
        try await waitUntil { player.currentTime > 0.04 }
        for tick in [19, 18, 17, 16, 15] { player.rate = .init(tick: tick) }
        try await waitUntil { player.usesSignalsmith && player.currentTime > 0.15 }
        XCTAssertEqual(player.rate, .threeQuarters)
        XCTAssertEqual(player.volume, 0.65)
        for tick in [16, 17, 18, 19, 20] { player.rate = .init(tick: tick) }
        try await waitUntil { !player.usesSignalsmith && player.currentTime > 0.25 }
        XCTAssertTrue(player.isPlaying)
        XCTAssertEqual(player.volume, 0.65)
        player.rate = .init(tick: 21)
        player.setCurrentTime(0.6)
        try await waitUntil { player.usesSignalsmith && player.currentTime > 0.64 }
        player.rate = .normal
        player.pause()
        let paused = player.currentTime
        try await Task.sleep(for: .milliseconds(150))
        XCTAssertFalse(player.isPlaying)
        XCTAssertEqual(player.currentTime, paused, accuracy: 0.005)
        player.resume()
        try await waitUntil { player.currentTime > paused + 0.04 }
        XCTAssertFalse(player.usesSignalsmith)
        player.rate = .half
        player.stop()
        try await Task.sleep(for: .milliseconds(150))
        XCTAssertFalse(player.canResume)
        XCTAssertFalse(player.isPlaying)
    }

    func testInterruptionAndUnplugDuringFadesCannotRestartPlayback() async throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let player = AudioPlayerController()
        defer { player.stop() }
        player.play(url: try OpenAudioTests.silentMP3(in: dir), rate: .normal)
        try await waitUntil { player.currentTime > 0.05 }
        player.rate = .threeQuarters
        NotificationCenter.default.post(name: AVAudioSession.interruptionNotification, object: nil,
            userInfo: [AVAudioSessionInterruptionTypeKey: AVAudioSession.InterruptionType.began.rawValue])
        XCTAssertFalse(player.isPlaying)
        try await Task.sleep(for: .milliseconds(150))
        XCTAssertFalse(player.isPlaying)
        player.passage = 0.2..<0.55
        player.rate = .normal
        player.resume()
        try await waitUntil { (0.26..<0.46).contains(player.currentTime) }
        XCTAssertFalse(player.usesSignalsmith, "A 1× loop must bypass time stretch")
        player.rate = .half
        NotificationCenter.default.post(name: AVAudioSession.routeChangeNotification, object: nil,
            userInfo: [AVAudioSessionRouteChangeReasonKey: AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue])
        XCTAssertFalse(player.isPlaying)
        try await Task.sleep(for: .milliseconds(150))
        XCTAssertFalse(player.isPlaying)
        XCTAssertEqual(player.volume, 1)
        player.resume()
        try await waitUntil { player.usesSignalsmith && player.currentTime > 0.35 }
    }

    func testLivePlayerUsesSignalsmithAcrossAllFiveFormats() async throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let mp3 = try OpenAudioTests.silentMP3(in: dir)
        let player = AudioPlayerController()
        defer { player.stop() }
        for ext in MediaFormat.audioExtensions {
            let url = try ext == "mp3" ? mp3 : fixture("probe", ext)
            player.play(url: url, rate: .half, from: 0.25, muted: true)
            try await waitUntil { player.currentTime > 0.32 }
            XCTAssertTrue(player.usesSignalsmith, ext)
            player.pause()
            XCTAssertGreaterThan(player.currentTime, 0.31, ext)
        }
    }

    func testLoopWrapsAtTheSourceBoundaryAndClearingContinues() async throws {
        let player = AudioPlayerController()
        defer { player.stop() }
        let range = 5.0..<5.18
        player.passage = range
        player.play(url: try fixture(), rate: .threeQuarters, from: 5.10, muted: true)
        try await waitUntil { player.currentTime < 5.09 }
        try await waitUntil { player.currentTime > 5.11 }
        try await waitUntil { player.currentTime < 5.09 }
        XCTAssertTrue(range.contains(player.currentTime))
        XCTAssertTrue(player.usesSignalsmith)
        player.passage = 8..<8.5
        try await waitUntil { player.currentTime > 8.05 }
        // A longer loop streams from disk again when it wraps.
        player.passage = 8..<16
        player.setCurrentTime(15.85)
        try await waitUntil { (8..<8.3).contains(player.currentTime) }
        player.passage = nil
        try await waitUntil { player.currentTime > 8.5 }
        XCTAssertTrue(player.usesSignalsmith)
        XCTAssertTrue(player.isPlaying)
    }

    func testInterruptionAndUnplugPauseAndOldCompletionsCannotRestart() async throws {
        let player = AudioPlayerController()
        defer { player.stop() }
        player.play(url: try fixture(), rate: .half, from: 1, muted: true)
        try await waitUntil { player.currentTime > 1.08 }
        XCTAssertTrue(player.usesSignalsmith)
        NotificationCenter.default.post(name: AVAudioSession.interruptionNotification, object: nil,
            userInfo: [AVAudioSessionInterruptionTypeKey: AVAudioSession.InterruptionType.began.rawValue])
        XCTAssertFalse(player.isPlaying)
        let position = player.currentTime
        player.resume()
        try await waitUntil { player.currentTime > position + 0.08 }
        NotificationCenter.default.post(name: AVAudioSession.routeChangeNotification, object: nil,
            userInfo: [AVAudioSessionRouteChangeReasonKey: AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue])
        XCTAssertFalse(player.isPlaying)
        player.resume()
        player.setCurrentTime(30)
        player.stop()
        try await Task.sleep(for: .milliseconds(150))
        XCTAssertFalse(player.canResume)
        XCTAssertFalse(player.isPlaying)
        XCTAssertFalse(player.usesSignalsmith)
    }

    func testNaturalEndFiresOnceAndRewindsAfterFastPlayback() async throws {
        let player = AudioPlayerController()
        defer { player.stop() }
        var endings = 0
        player.onNaturalEnd = { endings += 1 }
        player.play(url: try fixture("probe", "flac"), rate: .double, muted: true)
        try await waitUntil { player.currentTime > 0.08 }
        XCTAssertTrue(player.usesSignalsmith)
        try await waitUntil { endings > 0 }
        XCTAssertEqual(endings, 1)
        XCTAssertEqual(player.currentTime, 0, accuracy: 0.01)
        XCTAssertFalse(player.isPlaying)
        XCTAssertTrue(player.canResume)
    }

    func testPeakProtectionOnThePlaybackGraph() throws {
        let file = try AVAudioFile(forReading: fixture())
        let format = file.processingFormat
        let input = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 16384))
        try file.read(into: input)
        for c in 0..<Int(format.channelCount) {
            for i in 0..<Int(input.frameLength) { input.floatChannelData![c][i] *= 5 }
        }
        let engine = AVAudioEngine()
        let node = AVAudioPlayerNode()
        StretchPlayback.connect(node, to: engine, format: format)
        try engine.enableManualRenderingMode(.offline, format: format, maximumFrameCount: 4096)
        try engine.start()
        defer { engine.stop() }
        node.scheduleBuffer(input)
        node.play()
        let output = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 4096))
        var peak: Float = 0
        for _ in 0..<4 {
            XCTAssertEqual(try engine.renderOffline(4096, to: output), .success)
            for i in 0..<Int(output.frameLength) { peak = max(peak, abs(output.floatChannelData![0][i])) }
        }
        XCTAssertGreaterThan(peak, 0.5)
        XCTAssertLessThan(peak, 1)
    }
}
