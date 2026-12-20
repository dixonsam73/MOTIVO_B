import AVFoundation
import XCTest
@testable import Etudes

final class VideoReviewRotationTests: XCTestCase {
    func testAllTurnsMatchThePreviewAndKeepTheMovieSelfContained() async throws {
        let original = try await makeMovie()
        defer { try? FileManager.default.removeItem(at: original) }
        let originalBytes = try Data(contentsOf: original)
        let video = try await samples(original, type: .video)
        let audio = try await samples(original, type: .audio)
        XCTAssertFalse(video.isEmpty)
        XCTAssertFalse(audio.isEmpty)
        var rotation = VideoReviewRotation()
        let unchanged = try await rotation.fileForSaving(original)
        XCTAssertEqual(unchanged, original)
        let size = CGSize(width: 160, height: 96)
        let expected = [
            CGAffineTransform(a: 0, b: 1, c: -1, d: 0, tx: 96, ty: 0),
            CGAffineTransform(a: -1, b: 0, c: 0, d: -1, tx: 160, ty: 96),
            CGAffineTransform(a: 0, b: -1, c: 1, d: 0, tx: 0, ty: 160),
            .identity
        ]
        for (index, transform) in expected.enumerated() {
            rotation.turnClockwise()
            XCTAssertEqual(rotation.degrees, (index + 1) * 90 % 360)
            let result = try await rotation.fileForSaving(original)
            XCTAssertEqual(result == original, index == 3)
            defer { if result != original { try? FileManager.default.removeItem(at: result) } }
            XCTAssertEqual(try Data(contentsOf: original), originalBytes)
            // A staged take must still play after the recorder's scratch file is gone.
            if result != original { try FileManager.default.removeItem(at: original) }
            let asset = AVURLAsset(url: result)
            let tracks = try await asset.loadTracks(withMediaType: .video)
            let track = try XCTUnwrap(tracks.first)
            let saved = try await track.load(.preferredTransform)
            XCTAssertEqual(saved, transform)
            let generator = AVAssetImageGenerator(asset: asset)
            generator.appliesPreferredTrackTransform = true
            let frame = try await generator.image(at: .zero).image
            XCTAssertEqual(CGSize(width: frame.width, height: frame.height), rotation.previewSize(in: size))
            let savedVideo = try await samples(result, type: .video)
            let savedAudio = try await samples(result, type: .audio)
            XCTAssertEqual(savedVideo, video)
            XCTAssertEqual(savedAudio, audio)
            if result != original { try originalBytes.write(to: original) }
        }
    }

    @MainActor
    func testFailedSaveKeepsReviewAndRetryUsesTheSameTurn() async throws {
        let original = try await makeMovie()
        defer { try? FileManager.default.removeItem(at: original) }
        let bytes = try Data(contentsOf: original)
        var attempts = [URL]()
        let recorder = VideoRecorderController { url in
            attempts.append(url)
            XCTAssertNotEqual(url, original)
            if attempts.count == 1 { throw CocoaError(.fileWriteOutOfSpace) }
            let tracks = try await AVURLAsset(url: url).loadTracks(withMediaType: .video)
            let transform = try await XCTUnwrap(tracks.first).load(.preferredTransform)
            XCTAssertEqual(transform.b, 1)
        }
        defer { recorder.onDisappear() }
        recorder.rotateVideoClockwise()
        XCTAssertEqual(recorder.reviewRotation.degrees, 0)
        recorder.handleRecordingFinishedSuccessfully(url: original)
        XCTAssertTrue(recorder.isReviewingTake)
        XCTAssertEqual(recorder.title, "Review")
        recorder.rotateVideoClockwise()
        await recorder.saveTapped()
        XCTAssertNotNil(recorder.recordingError)
        XCTAssertFalse(recorder.isSaving)
        XCTAssertTrue(recorder.isReviewingTake)
        XCTAssertEqual(recorder.reviewRotation.degrees, 90)
        XCTAssertEqual(try Data(contentsOf: original), bytes)
        recorder.recordingError = nil
        await recorder.saveTapped()
        XCTAssertEqual(attempts.count, 2)
        XCTAssertNil(recorder.recordingError)
        XCTAssertFalse(recorder.isReadyToSave)
        XCTAssertFalse(attempts.contains { FileManager.default.fileExists(atPath: $0.path) })
        recorder.handleRecordingFinishedSuccessfully(url: original)
        XCTAssertEqual(recorder.reviewRotation.degrees, 0)
    }

    private struct Sample: Equatable {
        let time: CMTime
        let data: Data
    }

    private func samples(_ url: URL, type: AVMediaType) async throws -> [Sample] {
        let asset = AVURLAsset(url: url)
        let tracks = try await asset.loadTracks(withMediaType: type)
        let reader = try AVAssetReader(asset: asset)
        let output = AVAssetReaderTrackOutput(track: try XCTUnwrap(tracks.first), outputSettings: nil)
        reader.add(output)
        XCTAssertTrue(reader.startReading())
        var result = [Sample]()
        while let sample = output.copyNextSampleBuffer() {
            // The first audio buffer starts 50 ms in. The empty edit before it has no payload.
            if sample.numSamples == 0 { continue }
            let block = try XCTUnwrap(sample.dataBuffer)
            let count = CMBlockBufferGetDataLength(block)
            var data = Data(count: count)
            let status = data.withUnsafeMutableBytes {
                CMBlockBufferCopyDataBytes(block, atOffset: 0, dataLength: count, destination: $0.baseAddress!)
            }
            XCTAssertEqual(status, noErr)
            result.append(Sample(time: sample.presentationTimeStamp, data: data))
        }
        XCTAssertEqual(reader.status, .completed)
        return result
    }

    private func makeMovie() async throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".mov")
        let writer = try AVAssetWriter(outputURL: url, fileType: .mov)
        let video = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.hevc, AVVideoWidthKey: 160, AVVideoHeightKey: 96
        ])
        let audio = AVAssetWriterInput(mediaType: .audio, outputSettings: [
            AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 44_100, AVNumberOfChannelsKey: 1
        ])
        let frames = writer.inputReceiver(for: video)
        let sound = writer.inputReceiver(for: audio)
        guard writer.startWriting() else { throw writer.error ?? AVError(.unknown) }
        writer.startSession(atSourceTime: .zero)
        var pixel: CVPixelBuffer?
        XCTAssertEqual(CVPixelBufferCreate(nil, 160, 96, kCVPixelFormatType_32BGRA, nil, &pixel), kCVReturnSuccess)
        let image = try XCTUnwrap(pixel)
        var format: CMVideoFormatDescription?
        XCTAssertEqual(CMVideoFormatDescriptionCreateForImageBuffer(allocator: nil, imageBuffer: image,
                                                                      formatDescriptionOut: &format), noErr)
        for i in 0..<2 {
            let half = CMTime(value: 1, timescale: 2)
            var timing = CMSampleTimingInfo(duration: half, presentationTimeStamp: i == 0 ? .zero : half,
                                            decodeTimeStamp: .invalid)
            var buffer: CMSampleBuffer?
            XCTAssertEqual(CMSampleBufferCreateReadyWithImageBuffer(allocator: nil, imageBuffer: image,
                formatDescription: try XCTUnwrap(format), sampleTiming: &timing, sampleBufferOut: &buffer), noErr)
            try await frames.append(CMReadySampleBuffer(unsafeBuffer: XCTUnwrap(buffer)))
            let chunk = try RecordingAudioWriterIntegrationTests.makeAudioBuffer(index: i)
            try await sound.append(CMReadySampleBuffer(unsafeBuffer: chunk))
        }
        frames.finish()
        sound.finish()
        await writer.finishWriting()
        guard writer.status == .completed else { throw writer.error ?? AVError(.unknown) }
        return url
    }
}
