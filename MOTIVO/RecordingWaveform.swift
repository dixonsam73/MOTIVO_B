import AVFoundation
import Accelerate

/// One amplitude per 10 ms for a local take. A Feed post only carries an overview.
struct RecordingWaveform: Sendable, Equatable {
    let levels: [UInt8]
    let duration: Double

    /// Keep narrow attacks when reducing a longer interval to the available pixels.
    func bars(count: Int, in fraction: ClosedRange<Double> = 0...1) -> [UInt8] {
        guard count > 0, !levels.isEmpty else { return [] }
        let scale = Double(levels.count)
        let start = max(0, min(levels.count - 1, Int(fraction.lowerBound * scale)))
        let end = max(start + 1, min(levels.count, Int(ceil(fraction.upperBound * scale))))
        return (0..<count).map { i in
            let lo = start + i * (end - start) / count
            let hi = start + (i + 1) * (end - start) / count
            return levels[lo..<max(lo + 1, hi)].max() ?? 0
        }
    }

    // Existing post references are string dictionaries. The four-byte duration
    // lets the listener seek before Play without downloading any audio.
    static let feedKey = "waveform_v1"
    private static let overviewCount = 512

    var feedValue: String? {
        guard !levels.isEmpty, duration.isFinite, duration > 0,
              let ms = UInt32(exactly: (duration * 1000).rounded()), ms > 0 else { return nil }
        var bytes = withUnsafeBytes(of: ms.bigEndian) { Data($0) }
        bytes.append(contentsOf: bars(count: Self.overviewCount))
        return bytes.base64EncodedString()
    }

    static func fromFeed(_ value: String?) -> Self? {
        guard let value, value.utf8.count == 688, let data = Data(base64Encoded: value),
              data.count == overviewCount + 4 else { return nil }
        let ms = data.prefix(4).reduce(UInt32(0)) { ($0 << 8) | UInt32($1) }
        guard ms > 0 else { return nil }
        return Self(levels: Array(data.dropFirst(4)), duration: Double(ms) / 1000)
    }

    /// The local reader and the existing AAC conversion both deliver interleaved
    /// 16-bit PCM. Reduce across channels by magnitude so opposite phases don't
    /// hide an entrance. A sample buffer can end partway through a window.
    struct Analysis {
        private var peaks: [Float] = []
        private var pending: Float = 0
        private var filled = 0
        private var samples = [Int16]()
        private var floats = [Float]()
        private var frames = 0
        private var rate = 0.0
        private var failed = false

        mutating func consume(_ buffer: CMSampleBuffer) {
            guard !failed, buffer.numSamples > 0 else { return }
            guard let format = buffer.formatDescription?.audioStreamBasicDescription,
                  format.mFormatID == kAudioFormatLinearPCM, format.mBitsPerChannel == 16,
                  format.mSampleRate.isFinite, (1...768_000).contains(format.mSampleRate),
                  rate == 0 || rate == format.mSampleRate, format.mChannelsPerFrame > 0,
                  let block = buffer.dataBuffer else { failed = true; return }
            let channels = Int(format.mChannelsPerFrame)
            let count = buffer.numSamples * channels
            guard CMBlockBufferGetDataLength(block) == count * 2 else { failed = true; return }
            if samples.count < count {
                samples = Array(repeating: 0, count: count)
                floats = Array(repeating: 0, count: count)
            }
            let status = samples.withUnsafeMutableBytes {
                CMBlockBufferCopyDataBytes(block, atOffset: 0, dataLength: count * 2, destination: $0.baseAddress!)
            }
            guard status == noErr else { failed = true; return }
            vDSP_vflt16(samples, 1, &floats, 1, vDSP_Length(count))
            rate = format.mSampleRate
            frames += buffer.numSamples
            let window = max(1, Int((rate / 100).rounded())) * channels
            floats.withUnsafeBufferPointer { values in
                var i = 0
                while i < count {
                    let n = min(count - i, window - filled)
                    var peak: Float = 0
                    vDSP_maxmgv(values.baseAddress! + i, 1, &peak, vDSP_Length(n))
                    pending = max(pending, peak)
                    filled += n
                    i += n
                    if filled == window {
                        peaks.append(pending)
                        pending = 0
                        filled = 0
                    }
                }
            }
        }

        // A movie can have a late audio entrance or a gap in its edit list.
        // Empty 10 ms columns keep each attack under its corresponding frame.
        mutating func align(to seconds: Double, inMovieOfLength duration: Double) {
            guard seconds.isFinite, seconds > 0, seconds <= duration else { return }
            let column = Int((seconds * 100).rounded(.down))
            guard column > peaks.count else { return }
            if filled > 0 {
                peaks.append(pending)
                pending = 0
                filled = 0
            }
            peaks.append(contentsOf: repeatElement(0, count: column - peaks.count))
        }

        mutating func finish(movieDuration: Double? = nil) -> RecordingWaveform? {
            guard !failed, frames > 0 else { return nil }
            if filled > 0 { peaks.append(pending) }
            if let movieDuration {
                let count = Int(ceil(movieDuration * 100))
                if peaks.count < count {
                    peaks.append(contentsOf: repeatElement(0, count: count - peaks.count))
                } else {
                    peaks.removeLast(peaks.count - count)
                }
            }
            let maximum = max(peaks.max() ?? 0, 1)
            // Gentle compression leaves pianissimo visible without raising silence.
            let levels = peaks.map { UInt8((sqrt($0 / maximum) * 255).rounded()) }
            return RecordingWaveform(levels: levels, duration: movieDuration ?? Double(frames) / rate)
        }
    }

    // Memory only. An edited or replaced recording at the same URL gets a new key.
    private static let cache: NSCache<NSString, NSData> = {
        let cache = NSCache<NSString, NSData>()
        cache.totalCostLimit = 8 * 1024 * 1024
        cache.countLimit = 32
        return cache
    }()

    static func local(url: URL, duration: Double, movieTimeline: Bool = false) async throws -> Self? {
        guard url.isFileURL else { return nil }
        // URL can retain its first set of resource values across a trim.
        let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
        let modified = (attributes[.modificationDate] as? Date)?.timeIntervalSince1970 ?? 0
        let inode = (attributes[.systemFileNumber] as? NSNumber)?.uint64Value ?? 0
        let size = (attributes[.size] as? NSNumber)?.intValue ?? 0
        let key = "\(url.path)|\(inode)|\(size)|\(modified)|\(movieTimeline)" as NSString
        if duration > 0, let cached = cache.object(forKey: key) {
            return Self(levels: Array(cached as Data), duration: duration)
        }
        guard let waveform = try await read(AVURLAsset(url: url), movieDuration: movieTimeline ? duration : nil) else { return nil }
        cache.setObject(Data(waveform.levels) as NSData, forKey: key, cost: waveform.levels.count)
        return waveform
    }

    static func read(_ asset: AVAsset, movieDuration: Double?) async throws -> Self? {
        // Bound padding even if a damaged movie reports an absurd duration.
        if let movieDuration, !(0.001...86_400).contains(movieDuration) { return nil }
        guard let track = try await asset.loadTracks(withMediaType: .audio).first else { return nil }
        let reader = try AVAssetReader(asset: asset)
        let output = AVAssetReaderTrackOutput(track: track, outputSettings: [
            AVFormatIDKey: kAudioFormatLinearPCM, AVLinearPCMBitDepthKey: 16,
            AVLinearPCMIsFloatKey: false, AVLinearPCMIsBigEndianKey: false,
            AVLinearPCMIsNonInterleaved: false
        ])
        guard reader.canAdd(output) else { return nil }
        reader.add(output)
        guard reader.startReading() else { return nil }
        var analysis = Analysis()
        while let buffer = output.copyNextSampleBuffer() {
            if Task.isCancelled { reader.cancelReading(); return nil }
            if let movieDuration {
                analysis.align(to: buffer.presentationTimeStamp.seconds, inMovieOfLength: movieDuration)
            }
            analysis.consume(buffer)
        }
        guard reader.status == .completed else { return nil }
        return analysis.finish(movieDuration: movieDuration)
    }
}
