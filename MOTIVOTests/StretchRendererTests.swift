import AVFoundation
import XCTest
@testable import Etudes

final class StretchRendererTests: XCTestCase {
    private func fixture(_ name: String, _ ext: String) throws -> URL {
        try XCTUnwrap(Bundle(for: Self.self).url(forResource: name, withExtension: ext))
    }

    func testNativeSpeedSkipsProcessing() throws {
        XCTAssertThrowsError(try StretchRenderer(url: fixture("tone60", "wav"), rate: .normal))
    }

    func testLoopAndRestartOnlyTaperTheirOwnEdgesWithoutMovingAnyFrames() throws {
        let url = try fixture("tone60", "wav")
        let source = try AVAudioFile(forReading: url)
        let hz = source.processingFormat.sampleRate
        let width = Int((hz * 0.004).rounded())
        let first = Int(4.431 * hz)
        func samples(_ rate: PlaybackRate, _ edges: StretchRenderer.Edges, _ count: Int) throws -> [[Float]] {
            var channels = [[Float](), [Float]()]
            let renderer = try StretchRenderer(url: url, rate: rate, edges: edges)
            try renderer.seek(from: Double(first) / hz, to: Double(first + count) / hz)
            while let output = try renderer.next() {
                for c in channels.indices {
                    channels[c] += UnsafeBufferPointer(start: output.floatChannelData![c], count: Int(output.frameLength))
                }
            }
            return channels
        }

        // The short selection can fit inside the flush. The long one is streamed.
        for count in [Int(hz * 0.1), Int(hz * 3.3)] {
            let original = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: source.processingFormat,
                                                         frameCapacity: AVAudioFrameCount(count)))
            source.framePosition = AVAudioFramePosition(first)
            try source.read(into: original)
            for rate in [PlaybackRate.half, .threeQuarters, .init(tick: 19), .normal, .init(tick: 21), .double] {
                let loop = try samples(rate, .loop, count)
                let reference = try rate == .normal
                    ? (0..<2).map { Array(UnsafeBufferPointer(start: original.floatChannelData![$0], count: count)) }
                    : samples(rate, .none, count)
                let restart = rate == .normal ? nil : try samples(rate, .restart, count)
                let n = Int((Double(count) / rate.rawValue).rounded())
                for c in loop.indices {
                    let data = loop[c]
                    XCTAssertEqual(data.count, n)
                    XCTAssertEqual(data.first, 0)
                    XCTAssertEqual(data.last, 0)
                    XCTAssertTrue(data[width..<(n-width)].elementsEqual(reference[c][width..<(n-width)]))
                    for i in 0..<width {
                        let gain = Float((1 - cos(Double.pi * Double(i) / Double(width - 1))) / 2)
                        XCTAssertEqual(data[i], reference[c][i] * gain, accuracy: 0.000001)
                        XCTAssertEqual(data[n-1-i], reference[c][n-1-i] * gain, accuracy: 0.000001)
                    }
                    if let restart {
                        XCTAssertTrue(restart[c].prefix(width).elementsEqual(data.prefix(width)))
                        XCTAssertTrue(restart[c].dropFirst(width).elementsEqual(reference[c].dropFirst(width)))
                    }
                }
            }
        }
    }

    func testHighSampleRatesKeepTheRefillTimeOfFourFull48kHzBlocks() throws {
        for hz in [48_000.0, 96_000.0, 192_000.0] {
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID()).wav")
            defer { try? FileManager.default.removeItem(at: url) }
            do {
                let format = try XCTUnwrap(AVAudioFormat(standardFormatWithSampleRate: hz, channels: 1))
                let silence = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(hz)))
                silence.frameLength = silence.frameCapacity
                silence.floatChannelData?[0].update(repeating: 0, count: Int(hz))
                let file = try AVAudioFile(forWriting: url, settings: format.settings)
                try file.write(from: silence)
                file.close()
            }
            XCTAssertEqual(try AVAudioFile(forReading: url).length, AVAudioFramePosition(hz))
            for speed in [PlaybackRate(tick: 13), .double] {
                let renderer = try StretchRenderer(url: url, rate: speed)
                try renderer.seek(from: 0, to: 1)
                var frames = 0
                for _ in 0..<4 {
                    frames += Int(try XCTUnwrap(renderer.next()).frameLength)
                }
                XCTAssertEqual(Double(frames) / hz, 4 * 4096.0 / 48_000, accuracy: 1 / hz)
                while let buffer = try renderer.next() { frames += Int(buffer.frameLength) }
                XCTAssertEqual(frames, Int((hz / speed.rawValue).rounded()))
            }
        }
    }

    func testStereoReferenceKeepsConcertPitchAtEverySpeed() throws {
        let url = try fixture("tone60", "wav")
        for rate in PlaybackRate.allCases where rate != .normal {
            let render = try StretchRenderer(url: url, rate: rate)
            let hz = render.format.sampleRate
            XCTAssertEqual(render.format.channelCount, 2)
            try render.seek(from: 23.5, to: 29.5)
            var total = 0
            var crossings = 0
            var last: Float = 0
            var peak: Float = 0
            while let buffer = try render.next() {
                let channels = try XCTUnwrap(buffer.floatChannelData)
                for i in 0..<Int(buffer.frameLength) {
                    // Discard the attack and release. Count rising zero
                    // crossings over two complete seconds of steady tone.
                    if total >= Int(hz / 2), total < Int(2.5 * hz) {
                        if last < 0, channels[0][i] >= 0 { crossings += 1 }
                        peak = max(peak, abs(channels[1][i]))
                    }
                    last = channels[0][i]
                    total += 1
                }
            }
            XCTAssertEqual(Double(crossings) / 2, 440, accuracy: 1.0, rate.displayLabel)
            XCTAssertGreaterThan(peak, 0.1)
            XCTAssertEqual(total, Int((hz * 6 / rate.rawValue).rounded()))
            XCTAssertTrue(render.finished)
        }
    }

    func testAllFiveFormatsRenderTheWholeClipAndTheMinimumLoopAfterASeek() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let mp3 = try OpenAudioTests.silentMP3(in: dir)
        for ext in MediaFormat.audioExtensions {
            let url = try ext == "mp3" ? mp3 : fixture("probe", ext)
            let duration = try AVAudioPlayer(contentsOf: url).duration
            for rate: PlaybackRate in [.half, PlaybackRate(tick: 13), .threeQuarters, PlaybackRate(tick: 19),
                                       .normal, PlaybackRate(tick: 21), .double] {
                let render = try StretchRenderer(url: url, rate: rate, edges: .loop)
                let hz = render.format.sampleRate
                for span in [0..<duration, 0.2..<0.3, 0.2..<0.3] {
                    try render.seek(from: span.lowerBound, to: span.upperBound)
                    var frames = 0
                    var peak: Float = 0
                    while let buffer = try render.next() {
                        let samples = UnsafeBufferPointer(start: buffer.floatChannelData![0], count: Int(buffer.frameLength))
                        if frames == 0 { XCTAssertEqual(samples.first, 0) }
                        if render.finished { XCTAssertEqual(samples.last, 0) }
                        XCTAssertTrue(samples.allSatisfy(\.isFinite))
                        peak = max(peak, samples.max() ?? 0)
                        frames += samples.count
                    }
                    let source = (span.upperBound * hz).rounded() - (span.lowerBound * hz).rounded()
                    XCTAssertEqual(frames, Int((source / rate.rawValue).rounded()), ext)
                    if ext != "mp3", span.lowerBound == 0 { XCTAssertGreaterThan(peak, 0.001, ext) }
                }
            }
        }
    }

    func testMinimumLoopWithSoundIsAudibleEvenWhenShorterThanLookAhead() throws {
        let url = try fixture("tone60", "wav")
        let file = try AVAudioFile(forReading: url)
        let count = AVAudioFrameCount((file.processingFormat.sampleRate * AudioPassage.minimum).rounded())
        let original = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: count))
        func energy(_ buffer: AVAudioPCMBuffer) -> Double {
            let samples = UnsafeBufferPointer(start: buffer.floatChannelData![0], count: Int(buffer.frameLength))
            return samples.reduce(0.0) { $0 + Double($1 * $1) }
        }
        // The fixture fades in at each whole second. Check the level of that
        // quiet attack against its actual source as well as a sustained note.
        for start in [4.0, 4.45] {
            file.framePosition = AVAudioFramePosition((start * file.processingFormat.sampleRate).rounded())
            try file.read(into: original, frameCount: count)
            let reference = sqrt(energy(original) / Double(count))
            XCTAssertGreaterThan(reference, 0.04)
            for speed in PlaybackRate.allCases where speed != .normal {
                let render = try StretchRenderer(url: url, rate: speed)
                try render.seek(from: start, to: start + AudioPassage.minimum)
                var peak: Float = 0
                var sum = 0.0
                var frames = 0
                while let buffer = try render.next() {
                    sum += energy(buffer)
                    frames += Int(buffer.frameLength)
                    let samples = UnsafeBufferPointer(start: buffer.floatChannelData![0], count: Int(buffer.frameLength))
                    for value in samples { peak = max(peak, abs(value)) }
                }
                XCTAssertEqual(frames, Int((Double(count) / speed.rawValue).rounded()))
                let ratio = sqrt(sum / Double(frames)) / reference
                XCTAssertTrue((0.63...1.59).contains(ratio), "\(speed.displayLabel) changed level by \(20*log10(ratio)) dB")
                if start == 4.45 { XCTAssertGreaterThan(peak, 0.1, speed.displayLabel) }
            }
        }
    }

    func testShortLoopIsSilentWhenOnlyTheFollowingAudioHasSound() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID()).wav")
        defer { try? FileManager.default.removeItem(at: url) }
        do {
            let file = try AVAudioFile(forReading: fixture("tone60", "wav"))
            let data = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: 44100))
            try file.read(into: data)
            for c in 0..<2 { data.floatChannelData![c].update(repeating: 0, count: 4410) }
            let target = try AVAudioFile(forWriting: url, settings: file.fileFormat.settings)
            try target.write(from: data)
        }
        for speed: PlaybackRate in [.half, .double] {
            let render = try StretchRenderer(url: url, rate: speed)
            try render.seek(from: 0.4, to: 0.9)
            _ = try render.next()
            try render.seek(from: 0, to: 0.1)
            var peak: Float = 0
            while let buffer = try render.next() {
                let samples = UnsafeBufferPointer(start: buffer.floatChannelData![0], count: Int(buffer.frameLength))
                for value in samples { peak = max(peak, abs(value)) }
            }
            XCTAssertLessThan(peak, 0.00001)
        }
    }
}
