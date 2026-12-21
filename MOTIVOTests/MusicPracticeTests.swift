#if DEBUG && !SYNCTEST
import MusicKit
import XCTest
@testable import Etudes

@MainActor
final class MusicPracticeTests: XCTestCase {
    private final class Player: MusicPracticeOutput {
        var status: MusicPlayer.PlaybackStatus = .stopped
        var speed: Float = 1
        var time = 0.0
        var queues: [Range<Double>?] = []
        var plays = 0
        var onPrepare: (() -> Void)?
        var cannotPlay = false

        func prepare(_ range: Range<Double>?) async throws {
            queues.append(range)
            onPrepare?()
        }
        func play() async throws {
            if cannotPlay { throw CocoaError(.fileReadNoPermission) }
            plays += 1
            status = .playing
            speed = 1
        }
        func pause() { status = .paused }
        func stop() { status = .stopped }
    }

    func testRateAndScrubbingDoNotChangeTheQueueOrStartAPausedTrack() async {
        let output = Player()
        let practice = MusicPractice(output: output, duration: 120)
        XCTAssertEqual(practice.rate, .normal)
        practice.rate = PlaybackRate(tick: 13)
        practice.scrub(to: 33, finished: true)
        XCTAssertEqual(output.plays, 0)
        XCTAssertEqual(output.speed, 1)
        practice.toggle()
        await practice.startTask?.value
        XCTAssertEqual(output.time, 33)
        XCTAssertEqual(output.speed, 0.65)
        practice.scrub(to: 50, finished: false)
        practice.refresh()
        XCTAssertEqual(practice.position, 50)
        XCTAssertEqual(output.time, 33)
        practice.scrub(to: 53, finished: true)
        XCTAssertEqual(output.time, 53)
        practice.rate = .half
        XCTAssertEqual(output.speed, 0.5)
        output.speed = 1
        practice.refresh()
        XCTAssertEqual(practice.reportedSpeed, 1)
        output.status = .interrupted
        practice.refresh()
        XCTAssertFalse(practice.playing)
        XCTAssertNil(practice.reportedSpeed)
        practice.toggle()
        await practice.startTask?.value
        XCTAssertEqual(output.speed, 0.5)
        XCTAssertEqual(output.queues, [nil])
    }

    func testBoundariesUseOriginalSecondsAndRebuildOnlyAfterMarkerRelease() async {
        let output = Player()
        let practice = MusicPractice(output: output, duration: 120)
        var passage = AudioPassage(isOpen: true)
        passage.move(.a, to: 14, duration: 120)
        passage.move(.b, to: 32, duration: 120)
        practice.rate = .threeQuarters
        practice.select(passage, activate: true)
        practice.select(passage)
        await practice.startTask?.value
        XCTAssertEqual(output.queues, [14..<32])
        XCTAssertEqual(output.time, 14)
        practice.scrub(to: 40, finished: true)
        XCTAssertEqual(output.time, 14)
        passage.movingMarker = true
        passage.move(.a, to: 18, duration: 120)
        practice.select(passage)
        XCTAssertEqual(output.queues.count, 1)
        passage.movingMarker = false
        practice.select(passage)
        await practice.startTask?.value
        XCTAssertEqual(output.time, 18)
        practice.scrub(to: 20, finished: true)
        passage.toggleLoop()
        practice.select(passage)
        await practice.startTask?.value
        XCTAssertEqual(output.time, 20)
        XCTAssertEqual(output.queues, [14..<32, 18..<32, nil])
        XCTAssertEqual(output.speed, 0.75)
        practice.stop()
        XCTAssertEqual(output.status, .stopped)
    }

    func testPausedEditsAndNaturalEndDoNotRestartPlayback() async {
        let output = Player()
        let practice = MusicPractice(output: output, duration: 30)
        practice.toggle()
        await practice.startTask?.value
        practice.pause()
        var passage = AudioPassage(isOpen: true)
        passage.move(.a, to: 9, duration: 30)
        passage.move(.b, to: 11, duration: 30)
        practice.select(passage)
        XCTAssertFalse(practice.playing)
        XCTAssertEqual(output.plays, 1)
        XCTAssertEqual(practice.position, 9)
        practice.select(AudioPassage())
        practice.scrub(to: 30, finished: true)
        practice.toggle()
        await practice.startTask?.value
        XCTAssertEqual(output.time, 0)
        output.status = .stopped
        practice.refresh()
        XCTAssertFalse(practice.playing)
        XCTAssertEqual(practice.position, 0)
        XCTAssertEqual(output.plays, 2)
    }

    func testDismissalDuringPreparationAndFailedPlaybackStaySilent() async {
        let output = Player()
        let practice = MusicPractice(output: output, duration: 60)
        output.onPrepare = { [weak practice] in practice?.stop() }
        practice.toggle()
        await practice.startTask?.value
        XCTAssertEqual(output.plays, 0)
        XCTAssertFalse(practice.preparing)
        XCTAssertNil(practice.failure)
        output.onPrepare = nil
        output.cannotPlay = true
        practice.toggle()
        await practice.startTask?.value
        XCTAssertNotNil(practice.failure)
        XCTAssertFalse(practice.playing)
        XCTAssertFalse(practice.preparing)
        XCTAssertEqual(output.status, .stopped)
    }
}
#endif
