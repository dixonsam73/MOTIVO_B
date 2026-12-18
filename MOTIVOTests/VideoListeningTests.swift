import AVFoundation
import SwiftUI
import XCTest
@testable import Etudes

final class VideoListeningTests: XCTestCase {
    func testFirstPlayReusesAValidPostLinkAndRenewsItAfterSixMinutes() async throws {
        let cache = BackendDetailSignedURLCache()
        let opened = Date()
        let original = try XCTUnwrap(URL(string: "https://example.invalid/take.mov?token=preview"))
        let fresh = try XCTUnwrap(URL(string: "https://example.invalid/take.mov?token=play"))
        _ = await cache.get(bucket: "media", path: "take.mov", expiresInSeconds: 300, now: opened) { original }
        let early = await cache.get(bucket: "media", path: "take.mov", expiresInSeconds: 120,
                                    now: opened.addingTimeInterval(30)) {
            XCTFail("A valid preview link must not be signed again")
            return nil
        }
        XCTAssertEqual(early, original)
        let later = await cache.get(bucket: "media", path: "take.mov", expiresInSeconds: 120,
                                    now: opened.addingTimeInterval(360)) { fresh }
        XCTAssertEqual(later, fresh)
    }

    func testPostVideoRetryRejectsOnlyTheFailedLinkAndCanRecoverAfterSigningFails() async throws {
        let cache = BackendDetailSignedURLCache()
        let rejected = try XCTUnwrap(URL(string: "https://example.invalid/take.mov?token=bad"))
        let fresh = try XCTUnwrap(URL(string: "https://example.invalid/take.mov?token=good"))
        _ = await cache.get(bucket: "media", path: "take.mov", expiresInSeconds: 120) { rejected }
        let offline = await cache.get(bucket: "media", path: "take.mov", expiresInSeconds: 120,
                                      rejecting: rejected) { nil }
        XCTAssertNil(offline)
        let retried = await cache.get(bucket: "media", path: "take.mov", expiresInSeconds: 120,
                                      rejecting: rejected) { fresh }
        XCTAssertEqual(retried, fresh)
        let reused = await cache.get(bucket: "media", path: "take.mov", expiresInSeconds: 120,
                                     rejecting: rejected) {
            XCTFail("A late retry must not invalidate the new link")
            return nil
        }
        XCTAssertEqual(reused, fresh)
    }

    func testFeedSharesTheVideoLayoutWithoutLocalTools() throws {
        let stream = try XCTUnwrap(URL(string: "https://example.invalid/take.mov?token=test"))
        let local = URL(fileURLWithPath: "/take.mov")
        let feed = AudioListeningMode.feed([:])
        for url in [stream, local] {
            XCTAssertTrue(feed.usesVideoLayout(for: url))
            XCTAssertFalse(feed.usesLocalPlayer(for: url))
            XCTAssertFalse(feed.allowsLoop(for: url))
        }
        for mode: AudioListeningMode in [.journal, .attachment(.timer), .attachment(.editor)] {
            XCTAssertTrue(mode.usesVideoLayout(for: local))
            XCTAssertFalse(mode.usesVideoLayout(for: stream))
        }
    }

    @MainActor
    func testFeedDetailLaysOutAVideoWithoutStartingAStream() async throws {
        let url = try XCTUnwrap(URL(string: "https://127.0.0.1:1/\(UUID()).mov?token=test"))
        let laidOut = expectation(description: "The Feed page reports its video controls")
        laidOut.assertForOverFulfill = false
        let viewer = AttachmentViewerView(
            imageURLs: [], videoURLs: [url], audioURLs: [], startIndex: 0,
            isReadOnly: true, canShare: false, listeningMode: .feed([:])
        )
        .environment(\.postVideoLinks, [url: { _ in
            XCTFail("Opening a paused post video must not refresh its link")
            return nil
        }])
        .onPreferenceChange(VideoPlacementKey.self) { placements in
            if placements[url] != nil { laidOut.fulfill() }
        }
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: viewer)
        window.isHidden = false
        defer { window.isHidden = true }
        await fulfillment(of: [laidOut], timeout: 3)
        func hasPlayer(_ view: UIView) -> Bool {
            if let layer = view.layer as? AVPlayerLayer, layer.player != nil { return true }
            return view.subviews.contains { hasPlayer($0) }
        }
        XCTAssertFalse(hasPlayer(window))
    }

    func testSoundtrackStartsAndStopsAtItsMovieTimes() async throws {
        let folder = FileManager.default.temporaryDirectory
        let source = folder.appendingPathComponent("\(UUID()).wav")
        defer { try? FileManager.default.removeItem(at: source) }
        let format = try XCTUnwrap(AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1))
        let buffer = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 44_100))
        buffer.frameLength = 44_100
        let channel = try XCTUnwrap(buffer.floatChannelData)[0]
        channel.update(repeating: 0, count: 44_100)
        channel[22_050] = 0.5
        let file = try AVAudioFile(forWriting: source, settings: format.settings)
        try file.write(from: buffer)
        file.close()

        let asset = AVURLAsset(url: source)
        let tracks = try await asset.loadTracks(withMediaType: .audio)
        let track = try XCTUnwrap(tracks.first)
        let composition = AVMutableComposition()
        let part = try XCTUnwrap(composition.addMutableTrack(withMediaType: .audio,
                                                             preferredTrackID: kCMPersistentTrackID_Invalid))
        let second = CMTime(value: 1, timescale: 1)
        for start in [1, 3] {
            try part.insertTimeRange(CMTimeRange(start: .zero, duration: second), of: track,
                                     at: CMTime(value: Int64(start), timescale: 1))
        }
        let result = try await RecordingWaveform.read(composition, movieDuration: 5)
        let wave = try XCTUnwrap(result)
        XCTAssertEqual(wave.duration, 5)
        XCTAssertEqual(wave.levels.count, 500)
        XCTAssertEqual(wave.bars(count: 5), [0, 255, 0, 255, 0])
        XCTAssertEqual(wave.levels[150], 255)
        XCTAssertEqual(wave.levels[350], 255)
    }

    func testMovieWithoutSoundtrackHasNoWaveform() async throws {
        let silent = try await RecordingWaveform.read(AVMutableComposition(), movieDuration: 42)
        XCTAssertNil(silent)
    }

    func testFullPictureInEachOrientationOnPhoneAndPad() {
        for upright in [CGSize(width: 402, height: 874), CGSize(width: 834, height: 1194)] {
            let sideways = CGSize(width: upright.height, height: upright.width)
            for (size, ratio, placement) in [
                (upright, 9.0 / 16, VideoListeningLayout.Placement.overPicture),
                (upright, 16.0 / 9, .belowPicture),
                (sideways, 9.0 / 16, .sides),
                (sideways, 16.0 / 9, .floating)
            ] {
                let layout = VideoListeningLayout(size: size, aspect: ratio)
                let frame = layout.picture
                XCTAssertEqual(layout.placement, placement)
                XCTAssertEqual(frame.midX, size.width / 2, accuracy: 0.01)
                XCTAssertEqual(frame.midY, size.height / 2, accuracy: 0.01)
                XCTAssertEqual(frame.width / frame.height, ratio, accuracy: 0.001)
                XCTAssertEqual(min(frame.minX, frame.minY), 0, accuracy: 0.01)
                XCTAssertLessThanOrEqual(frame.maxX, size.width + 0.01)
                XCTAssertLessThanOrEqual(frame.maxY, size.height + 0.01)
            }
        }
    }

    @MainActor
    func testFirstLandscapeFrameWhileTheViewerIsOpening() async throws {
        let size = CGSize(width: 1210, height: 834)
        let opened = expectation(description: "First video layout")
        // Hold the cover partway through presentation, with the pager inset at the top.
        let viewer = GeometryReader { viewport in
            let centreY = viewport.frame(in: .global).midY
            GeometryReader { page in
                let frame = page.frame(in: .named("viewer"))
                Color.clear.onAppear {
                    XCTAssertEqual(frame.size, size)
                    XCTAssertEqual(frame.midY, size.height / 2, accuracy: 0.5)
                    opened.fulfill()
                }
            }
            .frame(width: size.width, height: size.height)
            .modifier(VideoPageAlignment(enabled: true, centreY: centreY))
            .padding(.top, 32)
        }
        .coordinateSpace(.named("viewer"))
        .frame(width: size.width, height: size.height)
        .scaleEffect(0.8)

        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: viewer)
        window.isHidden = false
        defer { window.isHidden = true }
        await fulfillment(of: [opened], timeout: 2)
    }

    func testOnlyALandscapeMovieInALandscapeViewerGetsTheMovablePanel() {
        let size = CGSize(width: 874, height: 402)
        for ratio in [0.6, 1, 1.25, 1.78, 2.35] {
            XCTAssertEqual(VideoListeningLayout(size: size, aspect: ratio).placement == .floating, ratio > 1)
        }
        XCTAssertFalse(VideoListeningLayout.snapToTop(fromTop: false, translation: -8))
        XCTAssertTrue(VideoListeningLayout.snapToTop(fromTop: false, translation: -90))
        XCTAssertTrue(VideoListeningLayout.snapToTop(fromTop: true, translation: 6))
        XCTAssertFalse(VideoListeningLayout.snapToTop(fromTop: true, translation: 90))
    }
}
