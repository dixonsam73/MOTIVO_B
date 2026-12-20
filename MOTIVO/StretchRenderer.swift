import AVFoundation

/// A decoder and, at altered speeds, one Signalsmith processor on the playback worker.
/// Positions always refer to the original file. Only the output frame count
/// changes with speed. No complete track or slowed copy is held in memory.
final class StretchRenderer {
    enum Failure: Error { case unsupportedFormat, invalidRange, decode, processor }
    enum Edges { case none, restart, loop }
    static let fadeDuration = 0.004

    let format: AVAudioFormat
    private let file: ExtAudioFileRef
    private let processor: OpaquePointer?
    private let edges: Edges
    private var rendered = 0
    private let rate: PlaybackRate
    private let input: AVAudioPCMBuffer
    private let readBuffers: UnsafeMutableAudioBufferListPointer
    private let lookAhead: Int
    private let block: Int
    private var unread = 0
    private var remaining = 0
    private var tail = 0
    private var inputFrames = PlaybackRate.InputFrames()

    var finished: Bool { remaining == 0 && tail == 0 }

    init(url: URL, rate: PlaybackRate, edges: Edges = .none) throws {
        // AVAudioFile.framePosition can raise an Objective-C exception if a
        // decoder rejects a seek. ExtAudioFile reports errors we can recover from.
        guard rate != .normal || edges == .loop else { throw Failure.unsupportedFormat }
        var reference: ExtAudioFileRef?
        guard ExtAudioFileOpenURL(url as CFURL, &reference) == noErr, let file = reference else {
            throw Failure.decode
        }
        var opened = false
        defer { if !opened { ExtAudioFileDispose(file) } }
        var source = AudioStreamBasicDescription()
        var size = UInt32(MemoryLayout.size(ofValue: source))
        guard ExtAudioFileGetProperty(file, kExtAudioFileProperty_FileDataFormat, &size, &source) == noErr,
              (1...2).contains(source.mChannelsPerFrame), (8000...192000).contains(source.mSampleRate),
              let format = AVAudioFormat(standardFormatWithSampleRate: source.mSampleRate,
                                         channels: source.mChannelsPerFrame),
              ExtAudioFileSetProperty(file, kExtAudioFileProperty_ClientDataFormat,
                                      size, format.streamDescription) == noErr else { throw Failure.unsupportedFormat }
        // At 1× only a loop needs the sample clock. Decode straight to the output.
        let processor = rate == .normal ? nil : ETStretchCreate(Int32(format.channelCount), format.sampleRate)
        guard rate == .normal || processor != nil else { throw Failure.processor }
        let lead = processor.map { Int(ETStretchLookAhead($0, rate.playerRate)) } ?? 0
        // At high sample rates 4,096 frames can be as little as 21 ms.
        // Give the queue the same refill margin as a 48 kHz recording.
        block = max(4096, Int(ceil(4096 * format.sampleRate / 48_000)))
        let capacity = max(lead, Int(ceil(Double(block) * rate.rawValue)))
        guard let input = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(capacity)) else {
            if let processor { ETStretchDestroy(processor) }
            throw Failure.processor
        }
        self.processor = processor
        self.edges = edges
        self.file = file
        self.format = format
        self.input = input
        self.readBuffers = AudioBufferList.allocate(maximumBuffers: Int(format.channelCount))
        self.lookAhead = lead
        self.rate = rate
        opened = true
    }

    deinit {
        free(readBuffers.unsafeMutablePointer)
        if let processor { ETStretchDestroy(processor) }
        ExtAudioFileDispose(file)
    }

    /// Use the same seek/process/flush sequence as Signalsmith's offline
    /// exact() preset. Pad the look-ahead for selections shorter than a
    /// window. Never read beyond B, even for the shortest 100 ms passage.
    func seek(from start: Double, to end: Double) throws {
        let first = (start * format.sampleRate).rounded()
        let last = (end * format.sampleRate).rounded()
        guard first >= 0, last > first, last < Double(Int.max / 4) else { throw Failure.invalidRange }
        let frames = Int(last - first)
        guard ExtAudioFileSeek(file, Int64(first)) == noErr else { throw Failure.decode }
        unread = frames
        rendered = 0
        inputFrames = PlaybackRate.InputFrames()
        let output = max(1, Int((Double(frames) / rate.rawValue).rounded()))
        tail = min(output, Int(ceil(Double(lookAhead) / rate.rawValue)))
        remaining = output - tail
        guard let processor else { return }
        try read(lookAhead, into: input)
        guard ETStretchSeek(processor, input.floatChannelData!, Int32(lookAhead)) else {
            throw Failure.processor
        }
    }

    private func read(_ count: Int, into input: AVAudioPCMBuffer) throws {
        let requested = min(count, unread)
        input.frameLength = AVAudioFrameCount(count)
        // A successful read can return fewer frames than requested, notably
        // for high-rate WAVs. Point each channel at the still-empty suffix.
        var actual = 0
        while actual < requested {
            let needed = requested - actual
            for channel in 0..<Int(format.channelCount) {
                let data = input.floatChannelData![channel] + actual
                readBuffers[channel] = AudioBuffer(UnsafeMutableBufferPointer(start: data, count: needed),
                                                   numberOfChannels: 1)
            }
            var decoded = UInt32(needed)
            guard ExtAudioFileRead(file, &decoded, readBuffers.unsafeMutablePointer) == noErr else {
                throw Failure.decode
            }
            if decoded == 0 { break }
            actual += Int(decoded)
        }
        unread -= requested
        guard actual == requested || unread == 0 else { throw Failure.decode }
        if actual < count {
            for channel in 0..<Int(format.channelCount) {
                (input.floatChannelData![channel] + actual).update(repeating: 0, count: count - actual)
            }
        }
    }

    func next() throws -> AVAudioPCMBuffer? {
        guard !finished else { return nil }
        let count = remaining > 0 ? min(block, remaining) : tail
        guard let output = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(count)) else {
            throw Failure.processor
        }
        output.frameLength = output.frameCapacity
        if let processor, remaining > 0 {
            let frames = max(1, inputFrames.consume(output: count, rate: rate))
            try read(frames, into: input)
            guard ETStretchProcess(processor, input.floatChannelData!, Int32(frames),
                                   output.floatChannelData!, Int32(count)) else { throw Failure.processor }
            remaining -= count
        } else if let processor {
            guard ETStretchFlush(processor, output.floatChannelData!, Int32(count), rate.playerRate) else {
                throw Failure.processor
            }
            tail = 0
        } else {
            try read(count, into: output)
            remaining -= count
        }
        if edges != .none { smooth(output) }
        rendered += count
        return output
    }

    // Apply one raised-cosine taper per edge before short loops are cached.
    // Count across buffer and flush boundaries. No overlap or extra frames
    // means the first sample of the next repetition still lands exactly on A.
    private func smooth(_ buffer: AVAudioPCMBuffer) {
        let count = Int(buffer.frameLength)
        let after = remaining + tail
        let total = rendered + count + after
        let width = max(2, min(Int((format.sampleRate * Self.fadeDuration).rounded()), total / 2))
        func taper(skipping offset: Int, reverse: Bool) {
            guard offset < width else { return }
            for i in 0..<min(count, width - offset) {
                let gain = Float(0.5 - 0.5 * cos(.pi * Double(offset + i) / Double(width - 1)))
                let index = reverse ? count - 1 - i : i
                for channel in 0..<Int(format.channelCount) {
                    buffer.floatChannelData![channel][index] *= gain
                }
            }
        }
        taper(skipping: rendered, reverse: false)
        if edges == .loop { taper(skipping: after, reverse: true) }
    }
}
