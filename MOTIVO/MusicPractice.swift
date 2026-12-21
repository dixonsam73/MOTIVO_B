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
        // Let the system own both boundaries. UI refresh timing must not
        // decide where a short loop ends, even when changing speed.
        let item = MusicPlayer.Queue.Entry(song, startTime: range?.lowerBound, endTime: range?.upperBound)
        Self.owner = self
        player.queue = ApplicationMusicPlayer.Queue([item])
        player.state.shuffleMode = .off
        player.state.repeatMode = range == nil ? MusicPlayer.RepeatMode.none : .one
        try await player.prepareToPlay()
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
    private let output: any MusicPracticeOutput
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

    init(output: any MusicPracticeOutput, duration: Double) {
        self.output = output
        self.duration = duration
    }

    func toggle() {
        if playing || preparing { pause() } else { start() }
    }

    func scrub(to time: Double, finished: Bool) {
        guard time.isFinite else { return }
        scrubbing = !finished
        position = min(duration, max(0, time))
        guard finished else { return }
        if let range, !range.contains(position) { position = range.lowerBound }
        if prepared { output.time = position }
    }

    func select(_ selection: AudioPassage, activate: Bool = false) {
        guard !selection.movingMarker else { return }
        let next = selection.repeatingRange
        guard range != next else { return }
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
                    try await output.prepare(range)
                    try Task.checkCancellation()
                    prepared = true
                }
                // A freshly bounded entry is already cued at A. Avoid a
                // second seek, especially when changing a short loop.
                if !output.time.isFinite || abs(output.time - position) > 0.001 {
                    output.time = position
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
        playing = false
        reportedSpeed = nil
    }

    func stop() {
        startTask?.cancel()
        if preparing || prepared { output.stop() }
        preparing = false
        prepared = false
        playing = false
        scrubbing = false
        reportedSpeed = nil
    }

    /// Observe the player's clock, including pauses made outside Études.
    func refresh() {
        guard prepared && !preparing else { return }
        switch output.status {
        case .playing:
            playing = true
            if !scrubbing {
                let time = output.time
                if time.isFinite { position = min(duration, max(0, time)) }
            }
            let actual = output.speed
            reportedSpeed = actual.isFinite && actual > 0 && abs(actual - rate.playerRate) > 0.001 ? actual : nil
        case .paused, .interrupted:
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
