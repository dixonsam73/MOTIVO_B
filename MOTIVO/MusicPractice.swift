#if DEBUG && !SYNCTEST
import Foundation
import MusicKit
import Observation

@MainActor
protocol MusicPracticeOutput: AnyObject {
    var status: MusicPlayer.PlaybackStatus { get }
    var time: TimeInterval { get set }
    var speed: Float { get set }
    func prepare(_ range: Range<Double>?) async throws
    func repeatSong(_ enabled: Bool)
    func play() async throws
    func pause()
    func stop()
}

/// Only MusicKit renders the subscription track. No file, preview or DSP fallback.
@MainActor
final class MusicKitOutput: MusicPracticeOutput {
    // A cancelled play() can finish after the user has opened another
    // result. Both screens use the same application player.
    private static weak var owner: MusicKitOutput?
    private let song: Song
    private let player = ApplicationMusicPlayer.shared

    init(song: Song) { self.song = song }

    var status: MusicPlayer.PlaybackStatus { player.state.playbackStatus }
    var time: TimeInterval {
        get { player.playbackTime }
        set { player.playbackTime = newValue }
    }
    var speed: Float {
        get { player.state.playbackRate }
        set { player.state.playbackRate = newValue }
    }

    func prepare(_ range: Range<Double>?) async throws {
        // My Library uses a bounded entry. Catalogue keeps the full song queued.
        let item = MusicPlayer.Queue.Entry(song, startTime: range?.lowerBound, endTime: range?.upperBound)
        Self.owner = self
        player.queue = ApplicationMusicPlayer.Queue([item])
        player.state.shuffleMode = .off
        repeatSong(range != nil)
        try await player.prepareToPlay()
    }

    func repeatSong(_ enabled: Bool) {
        guard Self.owner === self else { return }
        player.state.repeatMode = enabled ? .one : MusicPlayer.RepeatMode.none
    }

    func play() async throws { try await player.play() }
    func pause() { if Self.owner === self { player.pause() } }
    func stop() {
        guard Self.owner === self else { return }
        player.stop()
        player.queue = []
    }
}

@MainActor @Observable
final class MusicPractice {
    enum LoopMode { case timedEntry, seekInPlace }

    private let output: any MusicPracticeOutput
    private let loopMode: LoopMode
    @ObservationIgnored private var seekDeadline: ContinuousClock.Instant?
    let duration: Double
    private(set) var position = 0.0
    private(set) var playing = false
    private(set) var preparing = false
    private(set) var reportedSpeed: Float?
    var failure: String?
    var rate = PlaybackRate.normal {
        didSet {
            reportedSpeed = nil
            if playing && output.status == .playing { output.speed = rate.playerRate }
        }
    }
    private var range: Range<Double>?
    private var prepared = false
    private var scrubbing = false
    @ObservationIgnored private(set) var startTask: Task<Void, Never>?

    init(output: any MusicPracticeOutput, duration: Double, loopMode: LoopMode = .timedEntry) {
        self.output = output
        self.loopMode = loopMode
        self.duration = duration
    }

    func toggle() {
        if playing || preparing { pause() } else { start() }
    }

    /// A deliberate tap outside A–B lets the listener explore the song.
    /// Keep the points and release the repeat before seeking. Transport
    /// buttons still obey the active loop, including Return to A.
    func seekOnTimeline(to time: Double, passage: inout AudioPassage) {
        guard time.isFinite else { return }
        if let loop = passage.repeatingRange, !loop.contains(time) {
            passage.toggleLoop()
            select(passage)
        }
        scrub(to: time, finished: true)
    }

    func scrub(to time: Double, finished: Bool) {
        guard time.isFinite else { return }
        scrubbing = !finished
        position = min(duration, max(0, time))
        guard finished else { return }
        if let range, !range.contains(position) { position = range.lowerBound }
        if prepared { seek(to: position) }
    }

    private func seek(to time: Double, now: ContinuousClock.Instant = .now) {
        if !scrubbing { position = time }
        // MusicKit may report the old clock for several refreshes after a seek.
        // Wait for the playhead to enter the passage before requesting another.
        if loopMode == .seekInPlace, range != nil { seekDeadline = now + .seconds(3) }
        output.time = time
    }

    func select(_ selection: AudioPassage, activate: Bool = false) {
        guard !selection.movingMarker else { return }
        let next = selection.repeatingRange
        guard range != next else { return }
        if loopMode == .seekInPlace {
            // Keep the stream warm. Native repeat covers B at the end of the
            // track if the song wraps before the next clock observation.
            if prepared, (range == nil) != (next == nil) { output.repeatSong(next != nil) }
            range = next
            if next == nil { seekDeadline = nil }
            if let next, activate || !next.contains(position) {
                scrub(to: next.lowerBound, finished: true)
            }
            if activate && !playing && !preparing { start() }
            return
        }
        let resume = playing || preparing || activate
        stop()
        range = next
        if let next, activate || !next.contains(position) { position = next.lowerBound }
        if resume { start() }
    }

    private func start() {
        if position >= duration { position = range?.lowerBound ?? 0 }
        failure = nil
        preparing = true
        let previous = startTask
        startTask = Task { [weak self] in
            await previous?.value
            guard let self, !Task.isCancelled else { return }
            do {
                if !prepared {
                    try await output.prepare(loopMode == .timedEntry ? range : nil)
                    try Task.checkCancellation()
                    prepared = true
                    if loopMode == .seekInPlace, range != nil { output.repeatSong(true) }
                }
                // A freshly bounded entry is already cued at A. Avoid a
                // second seek, especially when changing a short loop.
                if seekDeadline == nil, !output.time.isFinite || abs(output.time - position) > 0.001 {
                    seek(to: position)
                }
                try await output.play()
                guard !Task.isCancelled else { output.pause(); return }
                preparing = false
                playing = true
                output.speed = rate.playerRate
            } catch {
                guard !Task.isCancelled else { return }
                stop()
                failure = "Apple Music couldn’t play this song. Check your connection and music access, or choose another song."
            }
        }
    }

    func pause() {
        if preparing { stop(); return }
        guard playing else { return }
        output.pause()
        seekDeadline = nil
        playing = false
        reportedSpeed = nil
    }

    func stop() {
        startTask?.cancel()
        if preparing || prepared { output.stop() }
        preparing = false
        prepared = false
        seekDeadline = nil
        playing = false
        scrubbing = false
        reportedSpeed = nil
    }

    // Wake close to B in wall time, keeping the normal cadence elsewhere.
    var refreshDelay: Duration {
        guard loopMode == .seekInPlace, playing, let range else { return .milliseconds(50) }
        // Observe even a 100 ms passage at 2× before its first return.
        if scrubbing || seekDeadline != nil { return .milliseconds(16) }
        let remaining = (range.upperBound - position) / Double(reportedSpeed ?? rate.playerRate)
        return .seconds(min(0.05, max(0.006, remaining - 0.004)))
    }

    /// Observe the player's clock, including pauses made outside Études.
    func refresh(now: ContinuousClock.Instant = .now) {
        guard prepared && !preparing else { return }
        switch output.status {
        case .playing:
            playing = true
            let actual = output.speed
            reportedSpeed = actual.isFinite && actual > 0 && abs(actual - rate.playerRate) > 0.001 ? actual : nil
            let time = output.time
            guard time.isFinite else { return }
            if loopMode == .seekInPlace, let range, !range.contains(time) {
                if let seekDeadline, now < seekDeadline { return }
                seek(to: range.lowerBound, now: now)
            } else {
                seekDeadline = nil
                if !scrubbing { position = min(duration, max(0, time)) }
            }
        case .paused, .interrupted:
            seekDeadline = nil
            playing = false
            reportedSpeed = nil
        case .stopped:
            stop()
            position = range?.lowerBound ?? 0
        default: break
        }
    }
}
#endif
