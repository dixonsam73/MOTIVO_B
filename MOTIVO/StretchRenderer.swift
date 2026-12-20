import AVFoundation

/// A decoder and one Signalsmith processor, confined to the playback worker.
/// Positions always refer to the original file. Only the output frame count
/// changes with speed. No complete track or slowed copy is held in memory.
final class StretchRenderer {
    enum Failure: Error { case unsupportedFormat, invalidRange, decode, processor }

    let format: AVAudioFormat
    private let file: ExtAudioFileRef
    private let processor: OpaquePointer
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

    init(url: URL, rate: PlaybackRate) throws {
        // AVAudioFile.framePosition can raise an Objective-C exception if a
        // decoder rejects a seek. ExtAudioFile reports errors we can recover from.
        guard rate != .normal else { throw Failure.unsupportedFormat }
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
        guard let processor = ETStretchCreate(Int32(format.channelCount), format.sampleRate) else {
            throw Failure.processor
        }
        let lead = Int(ETStretchLookAhead(processor, rate.playerRate))
        // At high sample rates 4,096 frames can be as little as 21 ms.
        // Give the queue the same refill margin as a 48 kHz recording.
        block = max(4096, Int(ceil(4096 * format.sampleRate / 48_000)))
        let capacity = max(lead, Int(ceil(Double(block) * rate.rawValue)))
        guard let input = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(capacity)) else {
            ETStretchDestroy(processor)
            throw Failure.processor
        }
        self.processor = processor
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
        ETStretchDestroy(processor)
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
        inputFrames = PlaybackRate.InputFrames()
        let output = max(1, Int((Double(frames) / rate.rawValue).rounded()))
        tail = min(output, Int(ceil(Double(lookAhead) / rate.rawValue)))
        remaining = output - tail
        try read(lookAhead)
        guard ETStretchSeek(processor, input.floatChannelData!, Int32(lookAhead)) else {
            throw Failure.processor
        }
    }

    private func read(_ count: Int) throws {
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
        if remaining > 0 {
            let frames = max(1, inputFrames.consume(output: count, rate: rate))
            try read(frames)
            guard ETStretchProcess(processor, input.floatChannelData!, Int32(frames),
                                   output.floatChannelData!, Int32(count)) else { throw Failure.processor }
            remaining -= count
        } else {
            guard ETStretchFlush(processor, output.floatChannelData!, Int32(count), rate.playerRate) else {
                throw Failure.processor
            }
            tail = 0
        }
        return output
    }
}
