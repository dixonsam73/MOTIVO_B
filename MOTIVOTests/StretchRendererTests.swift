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
            for rate: PlaybackRate in [.half, .threeQuarters, .double] {
                let render = try StretchRenderer(url: url, rate: rate)
                let hz = render.format.sampleRate
                for span in [0..<duration, 0.2..<0.3, 0.2..<0.3] {
                    try render.seek(from: span.lowerBound, to: span.upperBound)
                    var frames = 0
                    var peak: Float = 0
                    while let buffer = try render.next() {
                        let samples = UnsafeBufferPointer(start: buffer.floatChannelData![0], count: Int(buffer.frameLength))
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
        for speed in PlaybackRate.allCases where speed != .normal {
            let render = try StretchRenderer(url: url, rate: speed)
            try render.seek(from: 4, to: 4 + AudioPassage.minimum)
            var peak: Float = 0
            while let buffer = try render.next() {
                let samples = UnsafeBufferPointer(start: buffer.floatChannelData![0], count: Int(buffer.frameLength))
                for value in samples { peak = max(peak, abs(value)) }
            }
            XCTAssertGreaterThan(peak, 0.1, speed.displayLabel)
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
