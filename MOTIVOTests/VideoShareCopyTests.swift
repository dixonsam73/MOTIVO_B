//
//  VideoShareCopyTests.swift
//  MOTIVOTests
//
//  C-75. Every clip here is generated, so no real recording, and no real
//  location, is in the repository.
//
//  The sound-boundary tests put a LOUD 3 kHz tone outside the part a trim
//  keeps and a quiet 440 Hz tone inside it, cut the clip the way a copying
//  trim does, and then decode every stored sound packet of the result,
//  ignoring where the file says play starts and ends. Each test first
//  shows that the trimmed input does give the loud tone back, so a pass
//  on the share copy means something.
//
//  The sound of a share copy is always encoded again from exactly what
//  plays, so it must also keep its full length: nothing is clipped off the
//  end to stay clear of a cut.
//

import XCTest
import AVFoundation
@testable import Etudes

final class VideoShareCopyTests: XCTestCase {

    private var scratch: [URL] = []

    override func tearDown() {
        for url in scratch { try? FileManager.default.removeItem(at: url) }
        scratch = []
        super.tearDown()
    }

    private func file(_ ext: String) -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("vsc-\(UUID().uuidString).\(ext)")
        scratch.append(url)
        return url
    }

    // MARK: - Generated clips

    private enum SoundKind { case none, aac, pcm }

    private struct Clip {
        var seconds = 3.0
        var width = 160
        var height = 96
        var fps = 30
        var transform = CGAffineTransform.identity
        var sound = SoundKind.aac
        var soundOn = true
        var soundStarts = 0.0
        /// The sound at a time in seconds.
        var tone: (Double) -> Float = { 0.1 * Float(sin(2 * Double.pi * 440 * $0)) }
        var metadata: [AVMetadataItem] = []
        var pictureMetadata: [AVMetadataItem] = []
        /// The unit the file counts its own length in. A recording made on
        /// an iPhone counts in 600ths of a second.
        var movieTimeScale: CMTimeScale?
    }

    private static let rate = 44_100

    private func waitUntilReady(_ input: AVAssetWriterInput) throws {
        var waited = 0
        while !input.isReadyForMoreMediaData {
            usleep(2_000)
            waited += 1
            if waited > 5_000 { throw AVError(.unknown) }
        }
    }

    private func make(_ clip: Clip) throws -> URL {
        let url = file("mov")
        let writer = try AVAssetWriter(outputURL: url, fileType: .mov)
        writer.metadata = clip.metadata
        if let scale = clip.movieTimeScale { writer.movieTimeScale = scale }
        let video = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.hevc, AVVideoWidthKey: clip.width, AVVideoHeightKey: clip.height,
            AVVideoCompressionPropertiesKey: [AVVideoMaxKeyFrameIntervalKey: clip.fps]])
        video.transform = clip.transform
        video.metadata = clip.pictureMetadata
        video.expectsMediaDataInRealTime = false
        let frames = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: video, sourcePixelBufferAttributes: nil)
        writer.add(video)

        var audio: AVAssetWriterInput?
        if clip.sound != .none {
            let settings: [String: Any] = clip.sound == .aac
                ? [AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: Self.rate, AVNumberOfChannelsKey: 1, AVEncoderBitRateKey: 128_000]
                : [AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: Self.rate, AVNumberOfChannelsKey: 1,
                   AVLinearPCMBitDepthKey: 16, AVLinearPCMIsFloatKey: false, AVLinearPCMIsBigEndianKey: false,
                   AVLinearPCMIsNonInterleaved: false]
            let input = AVAssetWriterInput(mediaType: .audio, outputSettings: settings)
            input.expectsMediaDataInRealTime = false
            input.marksOutputTrackAsEnabled = clip.soundOn
            writer.add(input)
            audio = input
        }
        guard writer.startWriting() else { throw writer.error ?? AVError(.unknown) }
        writer.startSession(atSourceTime: .zero)

        // Feed whichever track the writer is ready for: waiting on one
        // while it wants the other stalls for good.
        let frameCount = Int((clip.seconds * Double(clip.fps)).rounded())
        let lastSound = frameCount * Self.rate / clip.fps
        var frame = 0, soundAt = Int((clip.soundStarts * Double(Self.rate)).rounded()), idle = 0
        if audio == nil { soundAt = lastSound }
        while frame < frameCount || soundAt < lastSound {
            var moved = false
            if frame < frameCount, video.isReadyForMoreMediaData {
                var made: CVPixelBuffer?
                XCTAssertEqual(CVPixelBufferCreate(nil, clip.width, clip.height, kCVPixelFormatType_32BGRA,
                                                   [kCVPixelBufferIOSurfacePropertiesKey: [:]] as CFDictionary, &made), kCVReturnSuccess)
                let picture = try XCTUnwrap(made)
                CVPixelBufferLockBaseAddress(picture, [])
                if let base = CVPixelBufferGetBaseAddress(picture) {
                    memset(base, Int32(20 + (frame * 7) % 200), CVPixelBufferGetBytesPerRow(picture) * clip.height)
                }
                CVPixelBufferUnlockBaseAddress(picture, [])
                XCTAssertTrue(frames.append(picture, withPresentationTime: CMTime(value: CMTimeValue(frame), timescale: CMTimeScale(clip.fps))))
                frame += 1
                if frame == frameCount { video.markAsFinished() }
                moved = true
            }
            if let audio, soundAt < lastSound, audio.isReadyForMoreMediaData {
                let to = min(soundAt + 4_410, lastSound)
                XCTAssertTrue(audio.append(try pcm(from: soundAt, to: to, tone: clip.tone)))
                soundAt = to
                if soundAt == lastSound { audio.markAsFinished() }
                moved = true
            }
            if moved { idle = 0 } else {
                usleep(2_000)
                idle += 1
                if idle > 10_000 { throw writer.error ?? AVError(.unknown) }
            }
        }
        writer.endSession(atSourceTime: CMTime(value: CMTimeValue(frameCount), timescale: CMTimeScale(clip.fps)))
        let done = DispatchSemaphore(value: 0)
        writer.finishWriting { done.signal() }
        done.wait()
        guard writer.status == .completed else { throw writer.error ?? AVError(.unknown) }
        return url
    }

    private func pcm(from: Int, to: Int, tone: (Double) -> Float) throws -> CMSampleBuffer {
        var samples = (from..<to).map { Int16(max(-1, min(1, tone(Double($0) / Double(Self.rate)))) * 32_000) }
        var description = AudioStreamBasicDescription(
            mSampleRate: Double(Self.rate), mFormatID: kAudioFormatLinearPCM,
            mFormatFlags: kLinearPCMFormatFlagIsSignedInteger | kLinearPCMFormatFlagIsPacked,
            mBytesPerPacket: 2, mFramesPerPacket: 1, mBytesPerFrame: 2, mChannelsPerFrame: 1, mBitsPerChannel: 16, mReserved: 0)
        var format: CMAudioFormatDescription?
        XCTAssertEqual(CMAudioFormatDescriptionCreate(allocator: nil, asbd: &description, layoutSize: 0, layout: nil,
                                                      magicCookieSize: 0, magicCookie: nil, extensions: nil,
                                                      formatDescriptionOut: &format), noErr)
        let bytes = samples.count * 2
        var block: CMBlockBuffer?
        XCTAssertEqual(CMBlockBufferCreateWithMemoryBlock(allocator: nil, memoryBlock: nil, blockLength: bytes, blockAllocator: nil,
                                                          customBlockSource: nil, offsetToData: 0, dataLength: bytes, flags: 0,
                                                          blockBufferOut: &block), noErr)
        let storage = try XCTUnwrap(block)
        XCTAssertEqual(CMBlockBufferReplaceDataBytes(with: &samples, blockBuffer: storage, offsetIntoDestination: 0, dataLength: bytes), noErr)
        var buffer: CMSampleBuffer?
        XCTAssertEqual(CMAudioSampleBufferCreateReadyWithPacketDescriptions(
            allocator: nil, dataBuffer: storage, formatDescription: try XCTUnwrap(format), sampleCount: samples.count,
            presentationTimeStamp: CMTime(value: CMTimeValue(from), timescale: CMTimeScale(Self.rate)),
            packetDescriptions: nil, sampleBufferOut: &buffer), noErr)
        return try XCTUnwrap(buffer)
    }

    /// Cuts a clip the way a copying trim does: the stored packets are kept
    /// and the file is told where to start and stop playing.
    private func trimByCopying(_ source: URL, from: Double, to: Double) async throws -> URL {
        let url = file("mp4")
        let session = try XCTUnwrap(AVAssetExportSession(asset: AVURLAsset(url: source), presetName: AVAssetExportPresetPassthrough))
        session.timeRange = CMTimeRange(start: CMTime(seconds: from, preferredTimescale: 44_100),
                                        end: CMTime(seconds: to, preferredTimescale: 44_100))
        try await session.export(to: url, as: .mp4)
        return url
    }

    private func share(_ source: URL) async throws -> VideoShareCopy.Copy {
        try await VideoShareCopy.makeConnectedCopy(of: source, to: file("mp4"))
    }

    // MARK: - Reading a result back

    private func tracks(_ url: URL) async throws -> (picture: [AVAssetTrack], sound: [AVAssetTrack], all: [AVAssetTrack]) {
        let all = try await AVURLAsset(url: url).load(.tracks)
        return (all.filter { $0.mediaType == .video }, all.filter { $0.mediaType == .audio }, all)
    }

    private func picture(_ url: URL) async throws -> AVAssetTrack {
        let found = try await tracks(url).picture
        return try XCTUnwrap(found.first)
    }

    private func sound(_ url: URL) async throws -> AVAssetTrack {
        let found = try await tracks(url).sound
        return try XCTUnwrap(found.first)
    }

    /// Where the soundtrack starts and stops sounding, in the file's time.
    private func sounding(_ url: URL) async throws -> CMTimeRange {
        let track = try await sound(url)
        let parts = try await track.load(.segments).filter { !$0.isEmpty }.map(\.timeMapping.target)
        return CMTimeRange(start: try XCTUnwrap(parts.first).start, end: try XCTUnwrap(parts.last).end)
    }

    /// The level of one pitch in each stored packet's worth of sound, over
    /// EVERYTHING the file stores, whether or not it plays.
    private func stored(_ hz: Double, in url: URL) async throws -> [Float] {
        let track = try await sound(url)
        let revealed = try await decodeStored(track)
        let decoded = try XCTUnwrap(revealed)
        let samples = try XCTUnwrap(decoded.first)
        return stride(from: 0, to: samples.count - 1023, by: 1024).map { start in
            var re = 0.0, im = 0.0
            for n in 0..<1024 {
                let angle = 2 * Double.pi * hz * Double(n) / Double(Self.rate)
                re += Double(samples[start + n]) * cos(angle)
                im += Double(samples[start + n]) * sin(angle)
            }
            return Float(2 * (re * re + im * im).squareRoot() / 1024)
        }
    }

    /// Decodes stored AAC packets directly, from the first one, ignoring
    /// where the file says play starts and ends: what anyone holding the
    /// file could recover. One array per channel, 1024 samples a packet.
    /// The last packet is fed twice, which brings out the packet's worth of
    /// sound it describes after itself. nil if the packets cannot be read.
    private func decodeStored(_ track: AVAssetTrack) async throws -> [[Float]]? {
        guard let cursor = track.makeSampleCursorAtFirstSampleInDecodeOrder(),
              let description = try await track.load(.formatDescriptions).first else { return nil }
        let stored = AVAudioFormat(cmAudioFormatDescription: description)
        guard let plain = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: stored.sampleRate,
                                        channels: stored.channelCount, interleaved: false),
              let converter = AVAudioConverter(from: stored, to: plain) else { return nil }
        var packets: [Data] = []
        repeat {
            guard let file = cursor.currentChunkStorageURL else { return nil }
            let place = cursor.currentSampleStorageRange
            guard place.offset >= 0, place.length > 0 else { return nil }
            let handle = try FileHandle(forReadingFrom: file)
            defer { try? handle.close() }
            try handle.seek(toOffset: UInt64(place.offset))
            guard let data = try handle.read(upToCount: Int(place.length)), data.count == Int(place.length) else { return nil }
            packets.append(data)
        } while cursor.stepInDecodeOrder(byCount: 1) == 1
        if let last = packets.last { packets.append(last) }
        guard !packets.isEmpty else { return nil }

        let input = AVAudioCompressedBuffer(format: stored, packetCapacity: AVAudioPacketCount(packets.count),
                                            maximumPacketSize: packets.map(\.count).max() ?? 0)
        guard let table = input.packetDescriptions else { return nil }
        var offset = 0
        for (index, packet) in packets.enumerated() {
            packet.withUnsafeBytes { bytes in
                if let base = bytes.baseAddress { input.data.advanced(by: offset).copyMemory(from: base, byteCount: packet.count) }
            }
            table[index] = AudioStreamPacketDescription(mStartOffset: Int64(offset), mVariableFramesInPacket: 0, mDataByteSize: UInt32(packet.count))
            offset += packet.count
        }
        input.packetCount = AVAudioPacketCount(packets.count)
        input.byteLength = UInt32(offset)
        guard let output = AVAudioPCMBuffer(pcmFormat: plain, frameCapacity: AVAudioFrameCount(1024 * (packets.count + 4))) else { return nil }
        var given = false
        var failure: NSError?
        converter.convert(to: output, error: &failure) { _, status in
            if given { status.pointee = .endOfStream; return nil }
            given = true
            status.pointee = .haveData
            return input
        }
        guard failure == nil, let channels = output.floatChannelData, output.frameLength > 0 else { return nil }
        return (0..<Int(plain.channelCount)).map { Array(UnsafeBufferPointer(start: channels[$0], count: Int(output.frameLength))) }
    }

    private static let marker = 3_000.0
    private static let inside = 440.0
    /// The loud tone is at 0.8; a share copy may hold none of it.
    private static let silentEnough: Float = 0.02

    /// Loud marker wherever `loud` says, the quiet tone elsewhere.
    private func markedClip(seconds: Double, loud: @escaping (Double) -> Bool) throws -> URL {
        var clip = Clip()
        clip.seconds = seconds
        clip.tone = { t in
            loud(t) ? 0.8 * Float(sin(2 * Double.pi * Self.marker * t)) : 0.1 * Float(sin(2 * Double.pi * Self.inside * t))
        }
        return try make(clip)
    }

    // MARK: - The picture

    func testLandscapeClipBecomesAnUprightHEVCCopyWithItsSound() async throws {
        let source = try make(Clip())
        let copy = try await share(source)

        XCTAssertTrue(copy.hasSound)
        XCTAssertEqual(copy.seconds, 3.0, accuracy: 0.05)
        XCTAssertEqual(copy.bytes, try XCTUnwrap(FileManager.default.attributesOfItem(atPath: copy.url.path)[.size] as? Int))
        let made = try await tracks(copy.url)
        XCTAssertEqual(made.picture.count, 1)
        XCTAssertEqual(made.sound.count, 1)
        XCTAssertEqual(made.all.count, 2)
        let shown = try XCTUnwrap(made.picture.first)
        let (size, transform, fps, formats) = try await shown.load(.naturalSize, .preferredTransform, .nominalFrameRate, .formatDescriptions)
        XCTAssertEqual(size, CGSize(width: 160, height: 96))
        XCTAssertTrue(transform.isIdentity)
        XCTAssertLessThanOrEqual(fps, 30.5)
        XCTAssertEqual(CMFormatDescriptionGetMediaSubType(try XCTUnwrap(formats.first)), kCMVideoCodecType_HEVC)
    }

    func testPortraitClipIsStoredUpright() async throws {
        // A phone held upright stores a landscape picture and a turn.
        var clip = Clip()
        clip.transform = CGAffineTransform(a: 0, b: 1, c: -1, d: 0, tx: 96, ty: 0)
        let copy = try await share(try make(clip))

        let (size, transform) = try await picture(copy.url).load(.naturalSize, .preferredTransform)
        XCTAssertEqual(size, CGSize(width: 96, height: 160), "taller than wide, with no turn left to apply")
        XCTAssertTrue(transform.isIdentity)
    }

    func testSixtyFramesASecondBecomeThirty() async throws {
        var clip = Clip()
        clip.fps = 60
        clip.seconds = 2
        let source = try make(clip)
        let before = try await picture(source).load(.nominalFrameRate)
        XCTAssertGreaterThan(before, 50, "the generated clip must really be 60 fps")

        let copy = try await share(source)
        let after = try await picture(copy.url).load(.nominalFrameRate)
        XCTAssertEqual(after, 30, accuracy: 1)
        XCTAssertEqual(copy.seconds, 2.0, accuracy: 0.05, "fewer frames, the same length")
    }

    // MARK: - The sound

    func testSilentClipStaysSilent() async throws {
        var clip = Clip()
        clip.sound = .none
        let copy = try await share(try make(clip))
        XCTAssertFalse(copy.hasSound)
        let made = try await tracks(copy.url)
        XCTAssertEqual(made.sound.count, 0)
        XCTAssertEqual(made.all.count, 1)
    }

    func testSoundThatIsSwitchedOffIsNotBroughtBack() async throws {
        var clip = Clip()
        clip.soundOn = false
        let source = try make(clip)
        let before = try await tracks(source).sound
        XCTAssertEqual(before.count, 1, "the sound is in the file")
        let on = try await sound(source).load(.isEnabled)
        XCTAssertFalse(on, "and it is switched off")

        let copy = try await share(source)
        XCTAssertFalse(copy.hasSound)
        let after = try await tracks(copy.url).sound
        XCTAssertEqual(after.count, 0)
    }

    func testUncompressedSoundIsEncodedAndKeepsItsFullLength() async throws {
        var clip = Clip()
        clip.sound = .pcm
        let source = try make(clip)
        let before = try await sounding(source)

        let copy = try await share(source)
        XCTAssertTrue(copy.hasSound)
        let after = try await sounding(copy.url)
        // Step 0 found a converted soundtrack ending 44 ms early.
        XCTAssertEqual(after.start.seconds, before.start.seconds, accuracy: 0.005)
        XCTAssertEqual(after.end.seconds, before.end.seconds, accuracy: 0.005)
        let levels = try await stored(Self.inside, in: copy.url)
        XCTAssertEqual(try XCTUnwrap(levels.dropFirst(levels.count / 2).first), 0.1, accuracy: 0.03, "the tone itself survives")
    }

    func testSoundThatStartsAfterThePictureStaysInStep() async throws {
        var clip = Clip()
        clip.soundStarts = 0.5
        let source = try make(clip)
        let before = try await sounding(source)
        XCTAssertEqual(before.start.seconds, 0.5, accuracy: 0.01, "the generated clip must really start late")

        let copy = try await share(source)
        let after = try await sounding(copy.url)
        XCTAssertEqual(after.start.seconds, before.start.seconds, accuracy: 0.003)
    }

    // MARK: - Sound outside what plays

    func testUntouchedRecordingKeepsItsWholeSoundtrack() async throws {
        let source = try markedClip(seconds: 3) { _ in false }
        let before = try await sounding(source)

        let copy = try await share(source)
        let after = try await sounding(copy.url)
        XCTAssertEqual(after.start.seconds, before.start.seconds, accuracy: 0.003)
        // Copying the packets would have meant stopping 23 to 46 ms early.
        XCTAssertEqual(after.end.seconds, before.end.seconds, accuracy: 0.005)
        let wanted = try await stored(Self.inside, in: copy.url)
        XCTAssertEqual(try XCTUnwrap(wanted.dropFirst(wanted.count / 2).first), 0.1, accuracy: 0.03, "the tone itself survives")
    }

    func testSoundBeforeAStartCutIsNotInTheCopy() async throws {
        // Loud until 2 s, then the part that is kept.
        let source = try markedClip(seconds: 5) { $0 < 2 }
        let trimmed = try await trimByCopying(source, from: 2, to: 5)
        let leaked = try await stored(Self.marker, in: trimmed)
        XCTAssertGreaterThan(try XCTUnwrap(leaked.prefix(3).max()), 0.1,
                             "the trimmed input must give back sound from before its start, or this test proves nothing")

        let copy = try await share(trimmed)
        let kept = try await stored(Self.marker, in: copy.url)
        XCTAssertLessThan(try XCTUnwrap(kept.max()), Self.silentEnough, "no stored packet gives back the sound before the cut")
        let wanted = try await stored(Self.inside, in: copy.url)
        XCTAssertEqual(try XCTUnwrap(wanted.dropFirst(wanted.count / 2).first), 0.1, accuracy: 0.03)
        let length = try await sounding(copy.url).duration.seconds
        XCTAssertEqual(length, 3.0, accuracy: 0.01, "encoded again over all of what plays")
    }

    func testSoundAfterAnEndCutIsNotInTheCopy() async throws {
        // The part that is kept, then loud from 3 s.
        let source = try markedClip(seconds: 5) { $0 >= 3 }
        let trimmed = try await trimByCopying(source, from: 0, to: 3)
        let leaked = try await stored(Self.marker, in: trimmed)
        XCTAssertGreaterThan(try XCTUnwrap(leaked.suffix(4).max()), 0.1,
                             "the trimmed input must give back sound from after its end, or this test proves nothing")

        let copy = try await share(trimmed)
        let kept = try await stored(Self.marker, in: copy.url)
        XCTAssertLessThan(try XCTUnwrap(kept.max()), Self.silentEnough, "no stored packet gives back the sound after the cut")
        let wanted = try await stored(Self.inside, in: copy.url)
        XCTAssertEqual(try XCTUnwrap(wanted.dropFirst(wanted.count / 2).first), 0.1, accuracy: 0.03)
        let end = try await sounding(copy.url).end.seconds
        XCTAssertEqual(end, 3.0, accuracy: 0.01, "all of what plays, right up to the cut")
    }

    func testSoundOutsideACutAtBothEndsIsNotInTheCopy() async throws {
        let source = try markedClip(seconds: 6) { $0 < 2 || $0 >= 4 }
        let trimmed = try await trimByCopying(source, from: 2, to: 4)
        let leaked = try await stored(Self.marker, in: trimmed)
        XCTAssertGreaterThan(try XCTUnwrap(leaked.prefix(3).max()), 0.1)
        XCTAssertGreaterThan(try XCTUnwrap(leaked.suffix(4).max()), 0.1)

        let copy = try await share(trimmed)
        let kept = try await stored(Self.marker, in: copy.url)
        XCTAssertLessThan(try XCTUnwrap(kept.max()), Self.silentEnough)
    }

    /// C-328. The trimmer cuts in 600ths of a second and the sound is whole
    /// samples, so for half of all lengths the sound runs a fraction of a
    /// sample past the picture. Found on Device B: a 53.5-second trim was
    /// refused with "The video could not be composed".
    func testATrimOfAnyLengthCanBeShared() async throws {
        let source = try make(Clip(seconds: 5, movieTimeScale: 600))
        // 1501/600 s is the refused case (an odd count of 600ths at
        // 44.1 kHz); 1500/600 s always worked.
        for sixHundredths in [1501, 1500, 1503, 907] as [Int64] {
            let url = file("mp4")
            let session = try XCTUnwrap(AVAssetExportSession(asset: AVURLAsset(url: source), presetName: AVAssetExportPresetPassthrough))
            session.timeRange = CMTimeRange(start: CMTime(value: 300, timescale: 600),
                                            duration: CMTime(value: sixHundredths, timescale: 600))
            try await session.export(to: url, as: .mp4)

            let length = Double(sixHundredths) / 600
            let copy = try await share(url)
            XCTAssertEqual(copy.seconds, length, accuracy: 0.05, "\(sixHundredths)/600 s")
            XCTAssertTrue(copy.hasSound)
            let shown = try await picture(copy.url).load(.timeRange)
            XCTAssertEqual(shown.duration.seconds, length, accuracy: 0.05)
            let end = try await sounding(copy.url).end.seconds
            XCTAssertEqual(end, length, accuracy: 0.01, "the sound still runs to the end of the picture")
        }
    }

    func testATrimOfATrimIsNotInTheCopyEither() async throws {
        // A copy trimmed once, saved, and trimmed again before sharing.
        let source = try markedClip(seconds: 6) { $0 < 2 || $0 >= 4 }
        let once = try await trimByCopying(source, from: 1, to: 5)
        let twice = try await trimByCopying(once, from: 1, to: 3)
        let leaked = try await stored(Self.marker, in: twice)
        XCTAssertGreaterThan(try XCTUnwrap(leaked.max()), 0.1)

        let copy = try await share(twice)
        let kept = try await stored(Self.marker, in: copy.url)
        XCTAssertLessThan(try XCTUnwrap(kept.max()), Self.silentEnough)
        XCTAssertEqual(copy.seconds, 2.0, accuracy: 0.05)
    }

    func testPictureBeforeAStartCutIsNotInTheCopy() async throws {
        let source = try make(Clip())
        let trimmed = try await trimByCopying(source, from: 1.5, to: 3)
        let cut = try await VideoShareCopy.storage(of: try await picture(trimmed))
        let before = try XCTUnwrap(cut)
        XCTAssertGreaterThan(before.samplesBefore, 0, "the trimmed input must hold frames from before its start")

        let copy = try await share(trimmed)
        let made = try await VideoShareCopy.storage(of: try await picture(copy.url))
        let after = try XCTUnwrap(made)
        XCTAssertEqual(after.samplesBefore, 0)
        XCTAssertEqual(after.samplesAfter, 0)
        XCTAssertEqual(copy.seconds, 1.5, accuracy: 0.05)
    }

    // MARK: - Details that identify

    func testLocationDeviceAndDateAreNotInTheCopy() async throws {
        func item(_ identifier: AVMetadataIdentifier, _ value: String) -> AVMetadataItem {
            let item = AVMutableMetadataItem()
            item.identifier = identifier
            item.value = value as NSString
            item.dataType = kCMMetadataBaseDataType_UTF8 as String
            return item
        }
        var clip = Clip()
        clip.metadata = [item(.quickTimeMetadataLocationISO6709, "+12.3456-098.7654+010.000/"),
                         item(.quickTimeMetadataMake, "Testmaker"), item(.quickTimeMetadataModel, "Testphone 99"),
                         item(.quickTimeMetadataCreationDate, "2001-02-03T04:05:06+0000")]
        clip.pictureMetadata = [item(.quickTimeMetadataModel, "Testlens 77")]
        let source = try make(clip)
        let original = try Data(contentsOf: source)
        for word in ["+12.3456", "Testphone 99", "Testlens 77", "2001-02-03"] {
            XCTAssertNotNil(original.range(of: Data(word.utf8)), "the generated clip must carry \(word)")
        }

        let copy = try await share(source)
        let bytes = try Data(contentsOf: copy.url)
        for word in ["+12.3456", "Testmaker", "Testphone 99", "Testlens 77", "2001-02-03"] {
            XCTAssertNil(bytes.range(of: Data(word.utf8)), "\(word) is in the copy")
        }
        let asset = AVURLAsset(url: copy.url)
        let general = try await asset.load(.metadata)
        XCTAssertTrue(general.isEmpty)
        for format in try await asset.load(.availableMetadataFormats) {
            let found = try await asset.loadMetadata(for: format)
            XCTAssertTrue(found.isEmpty, "\(format.rawValue)")   // the 3GPP location form lives here
        }
        for track in try await asset.load(.tracks) {
            let found = try await track.load(.metadata)
            XCTAssertTrue(found.isEmpty)
        }
    }

    // MARK: - Another app (step 6)

    private func outside(_ source: URL, name: String = "Video") async throws -> VideoShareCopy.OutsideCopy {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("vsc-out-\(UUID().uuidString)")
        scratch.append(folder)
        return try await VideoShareCopy.makeOutsideCopy(of: source, in: folder, name: name)
    }

    func testAnUntouchedRecordingLeavesWithItsOwnPictureAndNoDetails() async throws {
        func item(_ identifier: AVMetadataIdentifier, _ value: String) -> AVMetadataItem {
            let item = AVMutableMetadataItem()
            item.identifier = identifier
            item.value = value as NSString
            item.dataType = kCMMetadataBaseDataType_UTF8 as String
            return item
        }
        var clip = Clip()
        // Portrait, as a phone stores it: sideways frames and a turn.
        clip.transform = CGAffineTransform(rotationAngle: .pi / 2)
        clip.metadata = [item(.quickTimeMetadataLocationISO6709, "+12.3456-098.7654+010.000/"),
                         item(.quickTimeMetadataMake, "Testmaker"), item(.quickTimeMetadataModel, "Testphone 99"),
                         item(.quickTimeMetadataCreationDate, "2001-02-03T04:05:06+0000")]
        clip.pictureMetadata = [item(.quickTimeMetadataModel, "Testlens 77")]
        let source = try make(clip)
        let original = try Data(contentsOf: source)
        XCTAssertNotNil(original.range(of: Data("+12.3456".utf8)), "the generated clip must carry a location")
        let wanted = try await VideoShareCopy.storage(of: try await picture(source))
        let frames = try XCTUnwrap(wanted)
        let heard = try await sounding(source)

        let copy = try await outside(source)
        XCTAssertFalse(copy.pictureEncodedAgain, "nothing is hidden: the frames go as they are stored")
        XCTAssertEqual(copy.url.lastPathComponent, "Video.mov", "in the recording's own kind of file")
        let made = try await VideoShareCopy.storage(of: try await picture(copy.url))
        let carried = try XCTUnwrap(made)
        XCTAssertEqual(carried.sampleCount, frames.sampleCount)
        XCTAssertEqual(carried.payloadBytes, frames.payloadBytes, "the same frames, byte for byte")
        let (size, turn) = try await picture(copy.url).load(.naturalSize, .preferredTransform)
        XCTAssertEqual(size, CGSize(width: 160, height: 96))
        XCTAssertEqual(turn.b, 1, accuracy: 0.001, "still shown the way up it was")

        let bytes = try Data(contentsOf: copy.url)
        for word in ["+12.3456", "Testmaker", "Testphone 99", "Testlens 77", "2001-02-03"] {
            XCTAssertNil(bytes.range(of: Data(word.utf8)), "\(word) is in the copy")
        }
        let asset = AVURLAsset(url: copy.url)
        for format in try await asset.load(.availableMetadataFormats) {
            let found = try await asset.loadMetadata(for: format)
            XCTAssertTrue(found.isEmpty, "\(format.rawValue)")
        }
        let found = try await tracks(copy.url)
        XCTAssertEqual(found.all.count, 2, "one picture, one soundtrack, nothing else")
        for track in found.all {
            let details = try await track.load(.metadata)
            XCTAssertTrue(details.isEmpty)
        }
        let after = try await sounding(copy.url)
        XCTAssertEqual(after.start.seconds, heard.start.seconds, accuracy: 0.003)
        XCTAssertEqual(after.end.seconds, heard.end.seconds, accuracy: 0.005, "the whole soundtrack")
        XCTAssertEqual(try Data(contentsOf: source), original, "the journal's file is not changed")
    }

    func testPictureBeforeAStartCutIsEncodedAgainAtItsOwnSizeAndRate() async throws {
        var clip = Clip()
        clip.fps = 60
        let source = try make(clip)
        let trimmed = try await trimByCopying(source, from: 1.5, to: 3)
        let cut = try await VideoShareCopy.storage(of: try await picture(trimmed))
        XCTAssertGreaterThan(try XCTUnwrap(cut).samplesBefore, 0, "the trimmed input must hold frames from before its start")
        let whole = try await VideoShareCopy.wholePicture(in: AVURLAsset(url: trimmed))
        XCTAssertNil(whole)

        let copy = try await outside(trimmed, name: "My take")
        XCTAssertTrue(copy.pictureEncodedAgain)
        XCTAssertEqual(copy.url.lastPathComponent, "My take.mp4")
        let made = try await VideoShareCopy.storage(of: try await picture(copy.url))
        let after = try XCTUnwrap(made)
        XCTAssertEqual(after.samplesBefore, 0)
        XCTAssertEqual(after.samplesAfter, 0)
        let (size, fps, range) = try await picture(copy.url).load(.naturalSize, .nominalFrameRate, .timeRange)
        XCTAssertEqual(size, CGSize(width: 160, height: 96), "not made smaller")
        XCTAssertEqual(fps, 60, accuracy: 2, "not held to thirty frames a second")
        XCTAssertEqual(range.duration.seconds, 1.5, accuracy: 0.05, "not shortened")
    }

    /// The picture of an end cut stores nothing hidden, so its frames are
    /// copied across. The sound around the cut still must not go.
    func testSoundOutsideACutNeverLeavesEvenWhenThePictureIsCopied() async throws {
        // Cuts on whole seconds, where this clip's key frames are.
        for (from, to, loud) in [(0.0, 3.0, { (t: Double) in t >= 3 }), (2.0, 4.0, { (t: Double) in t < 2 || t >= 4 })] {
            let source = try markedClip(seconds: 6, loud: loud)
            let trimmed = try await trimByCopying(source, from: from, to: to)
            let leaked = try await stored(Self.marker, in: trimmed)
            XCTAssertGreaterThan(try XCTUnwrap(leaked.max()), 0.1,
                                 "the trimmed input must give back sound from outside its cut, or this test proves nothing")

            let copy = try await outside(trimmed)
            XCTAssertFalse(copy.pictureEncodedAgain, "the picture was whole, so this is the copied route")
            let kept = try await stored(Self.marker, in: copy.url)
            XCTAssertLessThan(try XCTUnwrap(kept.max()), Self.silentEnough, "no stored packet gives back the sound outside the cut")
            let wanted = try await stored(Self.inside, in: copy.url)
            XCTAssertEqual(try XCTUnwrap(wanted.dropFirst(wanted.count / 2).first), 0.1, accuracy: 0.03, "the kept sound survives")
            let length = try await sounding(copy.url).duration.seconds
            XCTAssertEqual(length, to - from, accuracy: 0.01, "all of what plays")
        }
    }

    func testSoundThatIsSwitchedOffDoesNotLeave() async throws {
        var clip = Clip()
        clip.soundOn = false
        let copy = try await outside(try make(clip))
        let found = try await tracks(copy.url)
        XCTAssertEqual(found.sound.count, 0, "nobody can switch it back on")
        XCTAssertEqual(found.picture.count, 1)
    }

    func testAVideoLongerThanConnectedCarriesLeavesWhole() async throws {
        var clip = Clip()
        clip.seconds = 76
        clip.fps = 2
        clip.sound = .none
        let copy = try await outside(try make(clip))
        let length = try await picture(copy.url).load(.timeRange).duration.seconds
        XCTAssertEqual(length, 76, accuracy: 0.6, "full length: no limit outside Études")
    }

    func testAFileWithNoPictureLeavesNothingBehind() async throws {
        let url = file("mov")
        try Data("not a video".utf8).write(to: url)
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("vsc-out-\(UUID().uuidString)")
        scratch.append(folder)
        do {
            _ = try await VideoShareCopy.makeOutsideCopy(of: url, in: folder, name: "Video")
            XCTFail("a file that is not a video was shared")
        } catch {
            XCTAssertTrue(error is VideoShareCopy.Failure, "\(error)")
        }
        let left = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        XCTAssertEqual(left, [], "the original is never the fallback, and no part of a copy is kept")
    }

    // MARK: - Sent to a Person or an Ensemble (step 3)

    /// The whole route on a real clip: what reaches the upload is the copy.
    func testADirectSendUploadsTheCopyOfARealClip() async throws {
        func item(_ identifier: AVMetadataIdentifier, _ value: String) -> AVMetadataItem {
            let item = AVMutableMetadataItem()
            item.identifier = identifier
            item.value = value as NSString
            item.dataType = kCMMetadataBaseDataType_UTF8 as String
            return item
        }
        var clip = Clip()
        clip.metadata = [item(.quickTimeMetadataLocationISO6709, "+12.3456-098.7654+010.000/"),
                         item(.quickTimeMetadataModel, "Testphone 99")]
        let source = try make(clip)
        let original = try Data(contentsOf: source)
        XCTAssertNotNil(original.range(of: Data("+12.3456".utf8)))

        let probe = VideoSendProbe()
        let reference = try await ConnectedVideoSend.upload(
            .init(localURL: source, filename: "Clip.mov", attachmentName: "Clip", mimeType: "video/quicktime"),
            using: probe)

        let sent = try XCTUnwrap(probe.uploadedBytes.first)
        XCTAssertNotEqual(sent, original)
        XCTAssertFalse(sent.isEmpty)
        for word in ["+12.3456", "Testphone 99"] {
            XCTAssertNil(sent.range(of: Data(word.utf8)), "\(word) was sent")
        }
        XCTAssertEqual(reference.mimeType, "video/mp4")
        XCTAssertEqual(reference.byteCount, Int64(sent.count))

        // What was uploaded plays as an upright HEVC picture with its sound.
        let check = file("mp4")
        try sent.write(to: check)
        let asset = AVURLAsset(url: check)
        let pictures = try await asset.loadTracks(withMediaType: .video)
        let formats = try await XCTUnwrap(pictures.first).load(.formatDescriptions)
        XCTAssertEqual(CMFormatDescriptionGetMediaSubType(try XCTUnwrap(formats.first)), kCMVideoCodecType_HEVC)
        let sounds = try await asset.loadTracks(withMediaType: .audio)
        XCTAssertEqual(sounds.count, 1)
        let seconds = try await asset.load(.duration).seconds
        XCTAssertEqual(seconds, clip.seconds, accuracy: 0.1)
        XCTAssertFalse(FileManager.default.fileExists(atPath: try XCTUnwrap(probe.uploads.first).localURL.path),
                       "the copy is not kept after the upload")
    }

    // MARK: - Refusals

    func testALongerClipIsRefusedAndLeavesNothing() async throws {
        var clip = Clip()
        clip.seconds = 76
        clip.fps = 2
        clip.sound = .none
        let source = try make(clip)
        let destination = file("mp4")
        do {
            _ = try await VideoShareCopy.makeConnectedCopy(of: source, to: destination)
            XCTFail("a 76 second clip was accepted")
        } catch let failure as VideoShareCopy.Failure {
            guard case .tooLong(let seconds) = failure else { return XCTFail("\(failure)") }
            XCTAssertEqual(seconds, 76, accuracy: 0.1)
            XCTAssertFalse(VideoShareCopy.isTemporary(failure), "trying again would not help")
        }
        XCTAssertFalse(FileManager.default.fileExists(atPath: destination.path))
    }

    func testAFileWithNoPictureIsRefused() async throws {
        let url = file("m4a")
        let writer = try AVAssetWriter(outputURL: url, fileType: .m4a)
        let audio = AVAssetWriterInput(mediaType: .audio, outputSettings: [
            AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: Self.rate, AVNumberOfChannelsKey: 1])
        writer.add(audio)
        XCTAssertTrue(writer.startWriting())
        writer.startSession(atSourceTime: .zero)
        try waitUntilReady(audio)
        XCTAssertTrue(audio.append(try pcm(from: 0, to: Self.rate) { _ in 0.1 }))
        audio.markAsFinished()
        let done = expectation(description: "written")
        writer.finishWriting { done.fulfill() }
        await fulfillment(of: [done], timeout: 60)

        let destination = file("mp4")
        do {
            _ = try await VideoShareCopy.makeConnectedCopy(of: url, to: destination)
            XCTFail("a sound file was accepted as a video")
        } catch {
            XCTAssertEqual(error as? VideoShareCopy.Failure, .noPicture)
        }
        XCTAssertFalse(FileManager.default.fileExists(atPath: destination.path))
    }

    func testTheLengthRule() {
        XCTAssertEqual(VideoShareCopy.encouragedSeconds, 60)
        XCTAssertEqual(VideoShareCopy.maximumSeconds, 75)
        XCTAssertTrue(VideoShareCopy.fitsConnected(seconds: 75))
        XCTAssertTrue(VideoShareCopy.fitsConnected(seconds: 75.4), "a trim to 1:15 may store a few frames more")
        XCTAssertFalse(VideoShareCopy.fitsConnected(seconds: 75.6))
        XCTAssertFalse(VideoShareCopy.fitsConnected(seconds: 0))
        XCTAssertFalse(VideoShareCopy.fitsConnected(seconds: .nan))
    }

    func testAnInterruptionIsTemporaryAndEverythingElseIsNot() {
        // -11847 is what Device B reported when the app left the foreground
        // in the middle of a copy (Step 0, 2026-12-26).
        let interrupted = VideoShareCopy.classify(NSError(domain: AVFoundationErrorDomain, code: -11847))
        XCTAssertEqual(interrupted as? VideoShareCopy.Failure, .interrupted)
        XCTAssertTrue(VideoShareCopy.isTemporary(interrupted))
        XCTAssertTrue(VideoShareCopy.isTemporary(VideoShareCopy.classify(CancellationError())))

        let full = VideoShareCopy.classify(NSError(domain: AVFoundationErrorDomain, code: AVError.Code.diskFull.rawValue))
        XCTAssertEqual(full as? VideoShareCopy.Failure, .storageFull)
        XCTAssertFalse(VideoShareCopy.isTemporary(full))

        let other = VideoShareCopy.classify(NSError(domain: AVFoundationErrorDomain, code: -11800))
        guard case .couldNotPrepare? = other as? VideoShareCopy.Failure else { return XCTFail("\(other)") }
        XCTAssertFalse(VideoShareCopy.isTemporary(other))
        for permanent in [VideoShareCopy.Failure.tooLarge(bytes: 1), .noPicture, .soundUnusable(""), .failedChecks([])] {
            XCTAssertFalse(VideoShareCopy.isTemporary(permanent))
        }
    }
}
