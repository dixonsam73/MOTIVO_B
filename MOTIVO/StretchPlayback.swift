import AVFoundation
import Accelerate

extension AudioNotificationObservers {
    func observePlaybackPauses(_ pause: @escaping @MainActor () -> Void) {
        observe(AVAudioSession.interruptionNotification) { note in
            if note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt == AVAudioSession.InterruptionType.began.rawValue {
                pause()
            }
        }
        observe(AVAudioSession.routeChangeNotification) { note in
            if note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue {
                pause()
            }
        }
    }
}

/// A single play request. Seeking, moving a boundary or changing speed
/// replaces it, so late completions can never advance a different request.
@MainActor
final class StretchPlayback {
    enum Event { case ended, interrupted, failed }
    nonisolated private static let worker = DispatchQueue(label: "Etudes.stretch", qos: .userInitiated)
    private let source: Source
    private let engine = AVAudioEngine()
    private let node = AVAudioPlayerNode()
    private let observers = AudioNotificationObservers()
    private let event: (Event) -> Void
    private var stopped = false
    private var queuedEnd = false
    private var lastPosition: Double
    private(set) var power: Float = -60

    init(url: URL, rate: PlaybackRate, start: Double, end: Double, loop: Range<Double>?, fadeIn: Bool,
         event: @escaping (Event) -> Void) {
        source = Source(url: url, rate: rate, start: start, end: end, loop: loop, fadeIn: fadeIn)
        lastPosition = start
        self.event = event
    }

    var volume: Float {
        get { node.volume }
        set { node.volume = newValue }
    }

    var usesSignalsmith: Bool { source.rate != .normal }

    // The mixer ramps its output over a render buffer. A stream still
    // preparing its first buffers can be replaced immediately.
    func fadeOut() -> Bool {
        guard node.isPlaying else { return false }
        engine.mainMixerNode.outputVolume = 0
        return true
    }

    var position: Double {
        if !stopped, node.isPlaying, let now = node.lastRenderTime,
           let time = node.playerTime(forNodeTime: now), time.sampleTime >= 0 {
            lastPosition = source.position(at: time.sampleTime, sampleRate: time.sampleRate)
        }
        return lastPosition
    }

    func play() {
        observers.observePlaybackPauses { [weak self] in self?.event(.interrupted) }
        request(4)
    }

    func stop() {
        stopped = true
        observers.removeAll()
        if node.engine != nil { node.stop() }
        engine.stop()
    }

    /// Floating-point stretch output can exceed full scale on loud masters.
    /// Apple's peak limiter can overshoot very slightly. Leave 0.09 dB
    /// of headroom after it, only on the processed output.
    static func connect(_ node: AVAudioPlayerNode, to engine: AVAudioEngine, format: AVAudioFormat,
                        processed: Bool = true) {
        engine.attach(node)
        guard processed else {
            engine.connect(node, to: engine.mainMixerNode, format: format)
            return
        }
        let limiter = AVAudioUnitEffect(audioComponentDescription: AudioComponentDescription(
            componentType: kAudioUnitType_Effect, componentSubType: kAudioUnitSubType_PeakLimiter,
            componentManufacturer: kAudioUnitManufacturer_Apple, componentFlags: 0, componentFlagsMask: 0))
        engine.attach(limiter)
        engine.connect(node, to: limiter, format: format)
        engine.connect(limiter, to: engine.mainMixerNode, format: format)
        engine.mainMixerNode.outputVolume = 0.99
    }

    // Keep a small, fixed queue ahead of the speaker. The render callback
    // only posts a completion. No file reads or DSP run on the audio thread.
    private func request(_ count: Int) {
        guard !stopped, !queuedEnd else { return }
        Self.worker.async { [weak self, source] in
            guard self != nil else { return }
            let result = Result { try source.take(count) }
            DispatchQueue.main.async { [weak self] in
                guard let self, !self.stopped else { return }
                do { try self.schedule(result.get()) }
                catch { self.event(.failed) }
            }
        }
    }

    private func schedule(_ blocks: [Block]) throws {
        guard let first = blocks.first else { return }
        let starting = node.engine == nil
        if starting {
            Self.connect(node, to: engine, format: first.buffer.format, processed: usesSignalsmith)
            try engine.start()
            observers.observe(.AVAudioEngineConfigurationChange, object: engine) { [weak self] _ in
                self?.event(.interrupted)
            }
        }
        for block in blocks {
            let final = block.final
            queuedEnd = final
            node.scheduleBuffer(block.buffer, completionCallbackType: final ? .dataPlayedBack : .dataRendered) {
                [weak self, db = block.power] _ in
                DispatchQueue.main.async {
                    guard let self, !self.stopped else { return }
                    self.power = db
                    if final { self.event(.ended) } else { self.request(1) }
                }
            }
        }
        if starting {
            guard engine.isRunning else { event(.interrupted); return }
            node.play()
        }
    }

    private struct Block {
        let buffer: AVAudioPCMBuffer
        let power: Float
        let final: Bool

        init(_ buffer: AVAudioPCMBuffer, final: Bool) {
            self.buffer = buffer
            self.final = final
            var rms: Float = 0
            vDSP_rmsqv(buffer.floatChannelData![0], 1, &rms, vDSP_Length(buffer.frameLength))
            power = 20 * log10(max(rms, 0.000001))
        }
    }

    /// Immutable timing is shared with the UI. Only the serial worker reads
    /// or mutates the decoder and the short-loop cache.
    private final class Source: @unchecked Sendable {
        let url: URL
        let rate: PlaybackRate
        let start: Double
        let end: Double
        let loop: Range<Double>?
        let edges: StretchRenderer.Edges
        private var renderer: StretchRenderer?
        private var started = false
        private var cache: [Block] = []
        private var caching = false
        private var replayIndex = 0

        init(url: URL, rate: PlaybackRate, start: Double, end: Double, loop: Range<Double>?, fadeIn: Bool) {
            self.url = url
            self.rate = rate
            self.start = start
            self.end = loop?.upperBound ?? end
            self.loop = loop
            edges = loop != nil ? .loop : fadeIn ? .restart : .none
        }

        func position(at frame: Int64, sampleRate: Double) -> Double {
            // Round exactly as the renderer does. A fractional frame per
            // repetition would otherwise add up on a short practice loop.
            func length(from a: Double) -> Int64 {
                let count = (end * sampleRate).rounded() - (a * sampleRate).rounded()
                return max(1, Int64((count / rate.rawValue).rounded()))
            }
            if let loop, frame >= length(from: start) {
                let offset = (frame - length(from: start)) % length(from: loop.lowerBound)
                return min(end, loop.lowerBound + Double(offset) * rate.rawValue / sampleRate)
            }
            return min(end, start + Double(frame) * rate.rawValue / sampleRate)
        }

        func take(_ count: Int) throws -> [Block] {
            dispatchPrecondition(condition: .onQueue(StretchPlayback.worker))
            if renderer == nil { renderer = try StretchRenderer(url: url, rate: rate, edges: edges) }
            guard let renderer else { throw StretchRenderer.Failure.processor }
            var result: [Block] = []
            for _ in 0..<count {
                if renderer.finished {
                    if !cache.isEmpty {
                        result.append(cache[replayIndex])
                        replayIndex = (replayIndex + 1) % cache.count
                        continue
                    }
                    let from: Double
                    if !started { from = start }
                    else if let loop { from = loop.lowerBound }
                    else { break }
                    try renderer.seek(from: from, to: end)
                    started = true
                    caching = from == loop?.lowerBound && (end - from) / rate.rawValue <= 2
                }
                guard let buffer = try renderer.next() else { throw StretchRenderer.Failure.decode }
                let block = Block(buffer, final: renderer.finished && loop == nil)
                if caching { cache.append(block) }
                result.append(block)
                if block.final { break }
            }
            return result
        }
    }
}
