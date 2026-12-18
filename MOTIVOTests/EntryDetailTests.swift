import AVFoundation
import SwiftUI
import XCTest
@testable import Etudes

@MainActor
final class EntryDetailTests: XCTestCase {
    func testThreadLabelsStandOutAgainstEveryPillTint() throws {
        let owner = UUID().uuidString.lowercased()
        let key = "theme.threadTint.slotMap.v1.\(owner)"
        let slots = Theme.ThreadTint.Slot.allCases
        let labels = Dictionary(uniqueKeysWithValues: slots.map { ("test\($0.rawValue)", $0.rawValue) })
        UserDefaults.standard.set(labels, forKey: key)
        defer { UserDefaults.standard.removeObject(forKey: key) }

        for scheme in [ColorScheme.light, .dark] {
            var environment = EnvironmentValues()
            environment.colorScheme = scheme
            func luminance(_ color: Color) -> Float {
                let rgb = color.resolve(in: environment)
                return 0.2126 * rgb.linearRed + 0.7152 * rgb.linearGreen + 0.0722 * rgb.linearBlue
            }
            for label in labels.keys {
                let tint = Theme.ResolvedTint(source: .thread, instrumentLabel: nil, activityLabel: nil, threadLabel: label)
                let accent = try XCTUnwrap(tint.accent(ownerID: owner, scheme: scheme, shouldAssignIfNeeded: false))
                let text = luminance(DetailWriting.threadForeground(for: accent))
                let fill = luminance(tint.fill(ownerID: owner, scheme: scheme, strength: .pickerStrong, shouldAssignIfNeeded: false))
                let contrast = (max(text, fill) + 0.05) / (min(text, fill) + 0.05)
                XCTAssertGreaterThanOrEqual(contrast, 4.5, "\(label), \(scheme)")
            }
        }
    }

    func testCustomAndAutomaticTitles() {
        func info(_ title: String, seconds: Int = 2340) -> DetailSessionInfo {
            DetailSessionInfo(title: title, instrument: "Cello", activity: "Practice", seconds: seconds, focus: 8)
        }
        let custom = info("Back at it!")
        XCTAssertEqual([custom.title, custom.instrument, custom.activity, custom.duration],
                       ["Back at it!", "Cello", "Practice", "39 min"])
        XCTAssertEqual(info("Practice with Maya").activity, "Practice")
        XCTAssertEqual(info("Morning Practice").activity, "")
        XCTAssertEqual(info("Late Night Practice").activity, "")
        XCTAssertEqual(info("").title, "Practice")
        XCTAssertEqual(info("", seconds: 9).duration, StatsHelper.underOneMinute(9))
        XCTAssertEqual(info("", seconds: 4080).duration, "1 h 8 min")
    }

    func testFocusAndParagraphs() {
        let (value, text) = DetailSessionInfo.readNotes("FocusDotIndex: 8\nFirst take.\n\nSecond take.")
        XCTAssertEqual(value, 8)
        XCTAssertEqual(text, "First take.\n\nSecond take.")
        XCTAssertEqual(DetailSessionInfo.readNotes("Notes\nStateIndex: 2").focus, 7)
        XCTAssertNil(DetailSessionInfo(title: nil, instrument: nil, activity: "Practice", seconds: 12, focus: 5).focus)
        for level in 1...10 {
            let stored = FocusCircleView.storedFocusValue(forVisualFocusValue: level)
            XCTAssertEqual(FocusCircleView.visualFocusValue(forStoredFocusValue: stored), level)
        }
    }

    func testPreviewGrid() {
        for pages in [true, false] {
            XCTAssertEqual(DetailMediaLayout.columns(count: 1, pages: pages), 1)
            XCTAssertEqual(DetailMediaLayout.columns(count: 2, pages: pages), 2)
        }
        XCTAssertEqual(DetailMediaLayout.columns(count: 6, pages: false), 3)
        XCTAssertEqual(DetailMediaLayout.columns(count: 4, pages: true), 2)
    }

    func testStaleResolutionCannotStartAnotherTake() async {
        let playback = DetailAudioPlayback()
        var complete: CheckedContinuation<URL?, Never>?
        let started = expectation(description: "First resolution started")
        playback.toggle("old") {
            await withCheckedContinuation { complete = $0; started.fulfill() }
        }
        await fulfillment(of: [started], timeout: 2)
        playback.toggle("new") { nil }
        complete?.resume(returning: nil)
        for _ in 0..<30 where playback.pending != nil { try? await Task.sleep(for: .milliseconds(10)) }
        XCTAssertNil(playback.selected)
        XCTAssertNil(playback.pending)
        XCTAssertEqual(playback.failed, "new")
    }

    private func silentTake() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID()).wav")
        let format = try XCTUnwrap(AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1))
        let file = try AVAudioFile(forWriting: url, settings: format.settings)
        let buffer = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 44100))
        buffer.frameLength = buffer.frameCapacity
        try XCTUnwrap(buffer.floatChannelData)[0].update(repeating: 0, count: Int(buffer.frameLength))
        for _ in 0..<12 { try file.write(from: buffer) }
        return url
    }

    func testFeedHandsThePlayingAndPausedClipBackToTheSamePost() async throws {
        let url = try silentTake()
        defer { try? FileManager.default.removeItem(at: url) }
        let feed = FeedPlayback()
        defer { feed.stop() }
        let post = UUID(), other = UUID()
        let audio = feed.audio
        let ref = BackendSessionViewModel.BackendAttachmentRef(kind: .audio, path: "shared/second.m4a")
        feed.select(post)
        audio.playFeedRecording(ref.playbackKey, from: 2) { url }
        for _ in 0..<60 where !audio.isPlaying { try await Task.sleep(for: .milliseconds(20)) }
        XCTAssertTrue(audio.isPlaying)
        feed.openDetail(post, hasStrip: true)
        feed.leaveRow(post)
        XCTAssertEqual(feed.detailID, post)
        XCTAssertEqual(audio.selected, ref.playbackKey)
        XCTAssertGreaterThanOrEqual(audio.position, 2)
        audio.toggle(ref.playbackKey) { XCTFail("Pause reloaded the recording"); return nil }
        let position = audio.position
        feed.returnToFeed()
        feed.leaveRow(other)
        XCTAssertFalse(audio.isPlaying)
        XCTAssertEqual(audio.position, position, accuracy: 0.02)
        audio.toggle(ref.playbackKey) { XCTFail("Resume reloaded the recording"); return nil }
        XCTAssertTrue(audio.isPlaying)
        feed.select(other)
        XCTAssertNil(audio.selected)
        XCTAssertFalse(audio.isPlaying)
        feed.openDetail(other, hasStrip: false)
        XCTAssertNil(feed.detailID)
        XCTAssertNil(feed.postID)
    }

    func testFeedScrubbingUsesTheLastCueDuringOneRequestAndCancelsOnExit() async throws {
        let url = try silentTake()
        defer { try? FileManager.default.removeItem(at: url) }
        let feed = FeedPlayback()
        defer { feed.stop() }
        let post = UUID()
        feed.select(post)
        let audio = feed.audio
        var requests = 0
        audio.playFeedRecording("a", from: 1) { requests += 1; return url }
        audio.playFeedRecording("a", from: 6) { requests += 1; return url }
        for _ in 0..<60 where !audio.isPlaying { try await Task.sleep(for: .milliseconds(20)) }
        XCTAssertEqual(requests, 1)
        XCTAssertGreaterThanOrEqual(audio.position, 6)
        feed.leaveRow(post)
        XCTAssertNil(audio.selected)
        feed.select(post)
        audio.toggle("b") { url }
        feed.leaveRow(post)
        await Task.yield()
        XCTAssertNil(audio.pending)
        XCTAssertNil(audio.selected)
        XCTAssertFalse(audio.isPlaying)
    }

    func testPlayingTakeMovesIntoTheRealPlayerAndBackWithoutRestarting() async throws {
        let url = try silentTake()
        defer { try? FileManager.default.removeItem(at: url) }
        let playback = DetailAudioPlayback()
        defer { playback.stop() }
        let key = url.absoluteString
        playback.toggle(key) { url }
        for _ in 0..<80 where playback.position < 0.25 { try await Task.sleep(for: .milliseconds(25)) }
        XCTAssertTrue(playback.isPlaying)
        let before = playback.position
        XCTAssertGreaterThan(before, 0.2)
        playback.openViewer(key)
        playback.stop() // detail onDisappear
        let viewer = AttachmentViewerView(imageURLs: [], startIndex: 0, audioURLs: [url],
                                          isReadOnly: true, listeningMode: .journal)
            .environment(\.entryAudio, playback)
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        let host = UIHostingController(rootView: AnyView(viewer))
        window.rootViewController = host
        window.isHidden = false
        defer { window.isHidden = true }
        try await Task.sleep(for: .milliseconds(420))
        let during = playback.position
        XCTAssertGreaterThan(during, before + 0.15)
        playback.returnFromViewer(key)
        host.rootView = AnyView(Color.clear)
        try await Task.sleep(for: .milliseconds(280))
        XCTAssertEqual(playback.selected, key)
        XCTAssertTrue(playback.isPlaying)
        XCTAssertGreaterThan(playback.position, during + 0.08)
        playback.toggle(key) { XCTFail("Pause reloaded the file"); return nil }
        let paused = playback.position
        try await Task.sleep(for: .milliseconds(120))
        XCTAssertEqual(playback.position, paused, accuracy: 0.02)
        playback.toggle(key) { XCTFail("Resume reloaded the file"); return nil }
        XCTAssertTrue(playback.isPlaying)
        playback.openViewer("another")
        XCTAssertFalse(playback.isPlaying)
        XCTAssertNil(playback.selected)
    }
}
