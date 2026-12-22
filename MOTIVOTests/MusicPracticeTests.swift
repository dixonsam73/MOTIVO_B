#if DEBUG && !SYNCTEST
import MusicKit
import SwiftUI
import XCTest
@testable import Etudes

@MainActor
final class MusicPracticeTests: XCTestCase {
    private final class Player: MusicPracticeOutput {
        var status: MusicPlayer.PlaybackStatus = .stopped
        var speed: Float = 1
        var clock = 0.0
        var seeks: [Double] = []
        var time: Double {
            get { clock }
            set { clock = newValue; seeks.append(newValue) }
        }
        var repeats = false
        func repeatSong(_ enabled: Bool) { repeats = enabled }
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

    func testOpenZoomMenuUsesThePlayheadAtSelectionWithoutSeeking() async {
        let output = Player()
        let practice = MusicPractice(output: output, duration: 180)
        practice.toggle()
        await practice.startTask?.value
        defer { practice.stop() }

        var timeline = MusicTimeline()
        timeline.open(at: 0, duration: practice.duration)
        let menu = MusicZoomMenu(timeline: Binding(get: { timeline }, set: { timeline = $0 }),
                                 playback: practice, loop: nil)
        // Keep the same menu open across clock refreshes.
        for second in [3.0, 6.0, 9.0] {
            output.clock = second
            practice.refresh()
        }
        menu.select(.seconds(5))
        XCTAssertEqual(timeline.window.detail, 6.5...11.5)
        output.clock = 10
        practice.refresh()
        timeline.follow(from: 9, to: practice.position, duration: practice.duration)
        XCTAssertEqual(timeline.window.detail, 6.5...11.5)
        menu.select(.song)
        XCTAssertNil(timeline.window.detail)
        XCTAssertTrue(output.seeks.isEmpty)
        XCTAssertEqual(output.plays, 1)
        XCTAssertTrue(practice.playing)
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

    func testTapOutsideTheLoopKeepsBothPointsAndSeeksOnceInEitherSource() async {
        for mode in [MusicPractice.LoopMode.timedEntry, .seekInPlace] {
            let output = Player()
            let practice = MusicPractice(output: output, duration: 120, loopMode: mode)
            var passage = AudioPassage(isOpen: true)
            passage.move(.a, to: 14, duration: 120)
            passage.move(.b, to: 32, duration: 120)
            practice.select(passage, activate: true)
            await practice.startTask?.value
            practice.seekOnTimeline(to: 19, passage: &passage)
            XCTAssertFalse(passage.isSuspended)
            XCTAssertEqual(output.time, 19)
            let seeks = output.seeks.count
            practice.seekOnTimeline(to: 40, passage: &passage)
            practice.select(passage) // The view also observes the suspension.
            await practice.startTask?.value
            XCTAssertTrue(passage.isSuspended)
            XCTAssertEqual(passage.range, 14..<32)
            XCTAssertEqual(output.seeks.count, seeks + 1)
            XCTAssertEqual(output.time, 40)
            XCTAssertTrue(practice.playing)
            XCTAssertEqual(output.queues.count, mode == .timedEntry ? 2 : 1)
            practice.pause()
            practice.seekOnTimeline(to: 2, passage: &passage)
            XCTAssertFalse(practice.playing)
            XCTAssertEqual(output.time, 2)
        }
    }

    func testCatalogueMarksAndRepeatsWithoutReopeningTheSong() async {
        let output = Player()
        let practice = MusicPractice(output: output, duration: 562, loopMode: .seekInPlace)
        practice.rate = PlaybackRate(tick: 12)
        practice.toggle()
        await practice.startTask?.value
        var passage = AudioPassage(isOpen: true)
        passage.move(.a, to: 98, duration: 562)
        output.clock = 102
        practice.refresh()
        passage.move(.b, to: 102, duration: 562)
        practice.select(passage, activate: true)
        practice.select(passage)
        XCTAssertEqual(output.seeks, [98])
        XCTAssertTrue(output.repeats)
        for _ in 0..<4 {
            output.clock = 101.99
            practice.refresh()
            XCTAssertLessThan(practice.refreshDelay, .milliseconds(20))
            output.clock = 102
            practice.refresh()
            XCTAssertEqual(practice.position, 98)
        }
        passage.movingMarker = true
        passage.move(.a, to: 99, duration: 562)
        practice.select(passage)
        XCTAssertEqual(output.seeks.count, 5)
        passage.movingMarker = false
        practice.select(passage)
        practice.scrub(to: 100, finished: true)
        passage.move(.b, to: 101, duration: 562)
        practice.select(passage)
        XCTAssertEqual(output.seeks.suffix(2), [99, 100])
        passage.toggleLoop()
        practice.select(passage)
        XCTAssertFalse(output.repeats)
        output.clock = 104
        practice.refresh()
        XCTAssertEqual(practice.position, 104)
        passage.toggleLoop()
        practice.select(passage, activate: true)
        XCTAssertEqual(output.time, 99)
        practice.refresh()
        practice.scrub(to: 100.5, finished: false)
        output.clock = 101
        practice.refresh()
        XCTAssertEqual(output.time, 99)
        XCTAssertEqual(practice.position, 100.5)
        practice.scrub(to: 100.5, finished: true)
        XCTAssertEqual(output.time, 100.5)
        practice.select(AudioPassage())
        await practice.startTask?.value
        XCTAssertFalse(output.repeats)
        XCTAssertEqual(output.speed, 0.6)
        XCTAssertEqual(output.queues, [nil])
        XCTAssertEqual(output.plays, 1)
    }

    func testCatalogueIgnoresAStaleClockAndHandlesEndOfSongAndInterruption() async {
        let output = Player()
        let practice = MusicPractice(output: output, duration: 30, loopMode: .seekInPlace)
        var passage = AudioPassage(isOpen: true)
        passage.move(.a, to: 25, duration: 30)
        passage.move(.b, to: 30, duration: 30)
        output.onPrepare = { [weak practice] in practice?.select(passage, activate: true) }
        practice.toggle()
        await practice.startTask?.value
        XCTAssertTrue(output.repeats)
        XCTAssertEqual(output.queues, [nil])
        for old in [0, .nan, 30, 30.1] {
            output.clock = old
            practice.refresh()
        }
        XCTAssertEqual(output.seeks, [25])
        output.clock = 29.8
        practice.refresh()
        output.clock = 0.02
        practice.refresh()
        XCTAssertEqual(output.seeks, [25, 25])
        output.status = .interrupted
        practice.refresh()
        passage.move(.a, to: 26, duration: 30)
        practice.select(passage)
        XCTAssertFalse(practice.playing)
        XCTAssertEqual(output.plays, 1)
        XCTAssertEqual(practice.position, 26)
        XCTAssertEqual(practice.refreshDelay, .milliseconds(50))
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
