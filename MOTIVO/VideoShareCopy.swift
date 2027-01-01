//
//  VideoShareCopy.swift
//  MOTIVO
//
//  C-75: THE COPY OF A VIDEO THAT LEAVES THE JOURNAL FOR CONNECTED.
//  (The copy for another app is made by the same code with the Connected
//  limits off: `Purpose`, and `VideoOutsideCopy.swift`.)
//
//  The Journal keeps the original, untouched. Connected (Feed, Person,
//  Ensemble) carries a copy made here: 1080p HEVC at about 5 Mbps, SDR, at
//  most 30 fps, stored upright, one picture track and at most one
//  soundtrack, no metadata. Choosing to share is the consent to make it.
//  The same principle as audio (`ConnectedAudioDerivative`) and PDF.
//
//  Measured on Device B (iPhone 17 Pro, 2026-12-26): every copy landed
//  between 4.5 and 5.1 Mbps overall and never over its target, at about
//  eight times real time for a 1080p source.
//
//  WHAT A COPY MUST NEVER DO, and what `verify` refuses:
//    - carry location, device, lens or date details, or auxiliary tracks;
//    - carry picture or sound from OUTSIDE what the file plays. A trim made
//      by copying keeps frames before the cut, and up to two sound packets
//      of real sound around it. So nothing stored is ever copied across:
//      the picture is re-encoded, and the sound is decoded over exactly
//      what plays and encoded again at the Connected audio rate;
//    - bring back a soundtrack that is switched off in the file, or lose
//      one that is switched on;
//    - be shortened, degraded step by step, or replaced by the original.
//      A copy that fails a check is deleted and the caller gets an error.
//
//  WHY THE SOUND IS ALWAYS ENCODED AGAIN (Samuel, 2026-12-27). Copying an
//  untouched recording's AAC was built and measured first. It needed the
//  first packets decoded to tell a recording's start from a cut (the file's
//  own figures cannot), and it had to stop the sound 23 to 46 ms early,
//  because an AAC packet also describes the sound after it and nothing in
//  a file tells an end cut from padding. One more AAC generation at
//  256 kbps keeps the whole soundtrack and needs neither.
//

import Foundation
import AVFoundation

enum VideoShareCopy {

    /// The length the app encourages, and the trimmer's first selection.
    static let encouragedSeconds: Double = 60
    /// The longest video Connected carries. At the measured rate 75 s is
    /// about 49 MB with its 256 kbps soundtrack, under the 52.4 MB limit.
    static let maximumSeconds: Double = 75
    /// A trim to "1:15" may store a few frames more than 75.000 s.
    static let lengthGrace: Double = 0.5
    static let pictureBitsPerSecond: Double = 5_000_000

    static func fitsConnected(seconds: Double) -> Bool {
        seconds.isFinite && seconds > 0 && seconds <= maximumSeconds + lengthGrace
    }

    struct Copy: Equatable {
        let url: URL
        let bytes: Int
        let seconds: Double
        /// False when no soundtrack is switched on in the file.
        let hasSound: Bool
    }

    enum Failure: Error, Equatable {
        /// The app left the foreground or the work was cancelled. Nothing is
        /// wrong with the video: make the copy again when the app is open.
        case interrupted
        /// Longer than `maximumSeconds`. The person can trim it.
        case tooLong(seconds: Double)
        /// The finished copy is over the upload limit. The person can trim it.
        case tooLarge(bytes: Int)
        case noPicture
        /// A switched-on soundtrack could not be carried. Never shared silent.
        case soundUnusable(String)
        case storageFull
        /// The finished copy broke a rule above. Numbers only, no content.
        case failedChecks([String])
        case couldNotPrepare(String)
    }

    /// True when the same request is worth making again unchanged.
    static func isTemporary(_ error: Error) -> Bool {
        error is CancellationError || (error as? Failure) == .interrupted
    }

    // MARK: - The Connected copy

    /// Makes the Connected copy of `source` at `destination` (an .mp4).
    /// Temporary files go in `scratch` and are removed before returning.
    /// On any failure nothing is left at `destination`.
    static func makeConnectedCopy(of source: URL, to destination: URL,
                                  scratch: URL = FileManager.default.temporaryDirectory) async throws -> Copy {
        try await makeCopy(of: source, to: destination, scratch: scratch, as: .connected)
    }

    /// What a copy is made for. The sound is the same in all three: decoded
    /// over exactly what plays and encoded again.
    enum Purpose {
        /// 1080p HEVC at about 5 Mbps, SDR, at most 30 fps, 75 s, 50 MiB.
        case connected
        /// For another app (`VideoOutsideCopy.swift`): the picture encoded
        /// again at the source's own frame size, frame rate and colour,
        /// aiming at this many bytes. No limit on length or size.
        case outsideEncoded(targetBytes: Int64)
        /// For another app: the picture's own frames copied across as they
        /// are stored. Only for a picture that stores nothing outside what
        /// it plays; `stored` is what it stores, and the copy must match.
        case outsideUntouched(stored: Storage)

        var isConnected: Bool { if case .connected = self { return true } else { return false } }
    }

    static func makeCopy(of source: URL, to destination: URL, scratch: URL, as purpose: Purpose) async throws -> Copy {
        let connected = purpose.isConnected
        var temporaries: [URL] = []
        defer { for url in temporaries { try? FileManager.default.removeItem(at: url) } }
        do {
            let asset = AVURLAsset(url: source, options: [AVURLAssetPreferPreciseDurationAndTimingKey: true])
            guard let picture = try await asset.loadTracks(withMediaType: .video).first else { throw Failure.noPicture }
            let (pictureRange, natural, transform, fps) =
                try await picture.load(.timeRange, .naturalSize, .preferredTransform, .nominalFrameRate)
            let seconds = pictureRange.duration.seconds
            guard seconds.isFinite, seconds > 0 else { throw Failure.noPicture }
            guard !connected || fitsConnected(seconds: seconds) else { throw Failure.tooLong(seconds: seconds) }

            let composition = AVMutableComposition()
            guard let shown = composition.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid) else {
                throw Failure.couldNotPrepare("picture track")
            }
            try shown.insertTimeRange(pictureRange, of: picture, at: .zero)

            var prepared: PreparedSound?
            if let wanted = try await intendedSound(in: asset, pictureRange: pictureRange) {
                let sound = try await prepareSound(wanted, asset: asset, scratch: scratch, temporaries: &temporaries)
                guard let heard = composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid) else {
                    throw Failure.couldNotPrepare("sound track")
                }
                try heard.insertTimeRange(sound.range, of: sound.track, at: wanted.range.start - pictureRange.start)
                prepared = sound
            }
            try Task.checkCancellation()
            try? FileManager.default.removeItem(at: destination)

            let session: AVAssetExportSession?
            if case .outsideUntouched = purpose {
                // The frames as they are stored, the way up they are shown.
                shown.preferredTransform = transform
                session = AVAssetExportSession(asset: composition, presetName: AVAssetExportPresetPassthrough)
            } else {
                // Upright. For Connected: SDR, at most 30 frames a second.
                let rect = CGRect(origin: .zero, size: natural).applying(transform)
                func even(_ x: CGFloat) -> CGFloat { max(2, (abs(x) / 2).rounded() * 2) }
                let frame = AVMutableVideoComposition()
                frame.renderSize = CGSize(width: even(rect.width), height: even(rect.height))
                if connected, fps > 30.5 {
                    frame.frameDuration = CMTime(value: 1, timescale: 30)
                    frame.sourceTrackIDForFrameTiming = kCMPersistentTrackID_Invalid
                } else {
                    frame.frameDuration = CMTime(value: 1, timescale: Int32(max(1, (fps > 0 ? fps : 30).rounded())))
                    frame.sourceTrackIDForFrameTiming = shown.trackID
                }
                let instruction = AVMutableVideoCompositionInstruction()
                // The whole composition, not the picture's own length: the sound
                // is whole samples, so it can run a fraction of a sample past
                // the picture, and an instruction that stops short of that is
                // refused as "could not be composed" (C-328).
                instruction.timeRange = CMTimeRange(start: .zero, duration: composition.duration)
                let layer = AVMutableVideoCompositionLayerInstruction(assetTrack: shown)
                layer.setTransform(transform.concatenating(CGAffineTransform(translationX: -rect.minX, y: -rect.minY)), at: .zero)
                instruction.layerInstructions = [layer]
                frame.instructions = [instruction]
                if connected {
                    frame.colorPrimaries = AVVideoColorPrimaries_ITU_R_709_2
                    frame.colorTransferFunction = AVVideoTransferFunction_ITU_R_709_2
                    frame.colorYCbCrMatrix = AVVideoYCbCrMatrix_ITU_R_709_2
                }
                // For another app, the preset that holds the source's frame size.
                let large = !connected && min(frame.renderSize.width, frame.renderSize.height) > 1080
                session = AVAssetExportSession(asset: composition,
                                               presetName: large ? AVAssetExportPresetHEVC3840x2160 : AVAssetExportPresetHEVC1920x1080)
                session?.videoComposition = frame
                // Apple's preset runs near 10 Mbps; a size to aim at brings it
                // to the recorder's own rate. The floor keeps a very short
                // clip whole. For another app the aim is the source's own
                // size: left to itself the preset fell to 0.7 Mbps on a still
                // scene (Step 0, Device B).
                var aim = Int64((pictureBitsPerSecond + (prepared?.bitsPerSecond ?? 0)) / 8 * seconds)
                if case .outsideEncoded(let targetBytes) = purpose { aim = targetBytes }
                session?.fileLengthLimit = max(aim, 1_000_000)
            }
            guard let session else { throw Failure.couldNotPrepare("export session") }
            session.metadataItemFilter = .forSharing()
            session.metadata = []
            session.shouldOptimizeForNetworkUse = true
            try await session.export(to: destination, as: destination.pathExtension.lowercased() == "mov" ? .mov : .mp4)

            let problems = try await verify(destination, pictureSeconds: seconds, sound: prepared, purpose: purpose)
            guard problems.isEmpty else { throw Failure.failedChecks(problems) }
            let bytes = fileBytes(destination)
            guard !connected || Int64(bytes) <= ConnectedUploadLimit.bytes else { throw Failure.tooLarge(bytes: bytes) }
            return Copy(url: destination, bytes: bytes, seconds: seconds, hasSound: prepared != nil)
        } catch {
            try? FileManager.default.removeItem(at: destination)
            throw classify(error)
        }
    }

    // MARK: - The soundtrack the file plays

    struct WantedSound {
        let track: AVAssetTrack
        /// The part of it that sounds under the picture, in the file's time.
        let range: CMTimeRange
        let sampleRate: Double
        let channels: Int
    }

    /// The soundtrack a player would play, or nil for a video that plays
    /// silent. Only a soundtrack that is switched ON counts: one that is
    /// switched off is never brought back, and one that is switched on but
    /// cannot be read is an error, never a silent share.
    static func intendedSound(in asset: AVAsset, pictureRange: CMTimeRange) async throws -> WantedSound? {
        var on: [AVAssetTrack] = []
        for track in try await asset.loadTracks(withMediaType: .audio) {
            if try await track.load(.isEnabled) { on.append(track) }
        }
        guard !on.isEmpty else { return nil }
        var readable: AVAssetTrack?
        for track in on {
            if readable == nil, try await track.load(.isDecodable) { readable = track }
        }
        guard let track = readable else { throw Failure.soundUnusable("\(on.count) switched on, none decodable") }
        let (segments, formats) = try await track.load(.segments, .formatDescriptions)
        // Where it actually sounds: a recording's sound often begins a few
        // hundredths of a second after its picture, and that gap is kept.
        let sounding = segments.filter { !$0.isEmpty }.map(\.timeMapping.target)
        guard let first = sounding.first, let last = sounding.last else { return nil }
        let range = CMTimeRange(start: first.start, end: last.end)
        let overlap = range.intersection(pictureRange)
        // An empty soundtrack, or one that never sounds under the picture.
        guard overlap.duration.seconds >= 0.05 else { return nil }
        guard let format = formats.first, let basic = CMAudioFormatDescriptionGetStreamBasicDescription(format)?.pointee else {
            throw Failure.soundUnusable("no format")
        }
        return WantedSound(track: track, range: overlap,
                           sampleRate: basic.mSampleRate, channels: Int(basic.mChannelsPerFrame))
    }

    private struct PreparedSound {
        /// Held because a track does not keep its file open by itself.
        let asset: AVAsset
        let track: AVAssetTrack
        let range: CMTimeRange
        let stored: Storage
        let bitsPerSecond: Double
    }

    /// The sound as a small file of its own, made from exactly what plays
    /// and checked before the picture is encoded.
    private static func prepareSound(_ wanted: WantedSound, asset: AVAsset, scratch: URL,
                                     temporaries: inout [URL]) async throws -> PreparedSound {
        try Task.checkCancellation()
        let file = scratch.appendingPathComponent("share-sound-\(UUID().uuidString).mov")
        temporaries.append(file)
        try await encodeSound(wanted, asset: asset, to: file)
        let made = AVURLAsset(url: file, options: [AVURLAssetPreferPreciseDurationAndTimingKey: true])
        guard let track = try await made.loadTracks(withMediaType: .audio).first,
              let stored = try await storage(of: track) else {
            throw Failure.soundUnusable("encoded sound unreadable")
        }
        let (played, rate) = try await track.load(.timeRange, .estimatedDataRate)
        // What is stored around it is the encoder's own start-up and padding.
        let packet = max(stored.packetDuration.seconds, 0.001)
        guard stored.leadIn.seconds <= 3 * packet, stored.tail.seconds <= 3 * packet,
              abs(played.duration.seconds - wanted.range.duration.seconds) <= 0.005 else {
            throw Failure.soundUnusable(String(format: "encoded sound %.3f s for %.3f s", played.duration.seconds, wanted.range.duration.seconds))
        }
        return PreparedSound(asset: made, track: track, range: played, stored: stored, bitsPerSecond: Double(rate))
    }

    private final class SoundPump: @unchecked Sendable {
        // One accessor at a time: `requestMediaDataWhenReady` calls serially.
        let output: AVAssetReaderTrackOutput
        let input: AVAssetWriterInput
        init(output: AVAssetReaderTrackOutput, input: AVAssetWriterInput) { self.output = output; self.input = input }
    }

    /// Decodes exactly `wanted.range` and encodes it as AAC at the Connected
    /// audio target. A QuickTime file, not .m4a: the .m4a writer leaves the
    /// encoder's start-up delay implicit, and a later copy into the share
    /// file then ends the sound about 44 ms early (measured, Step 0).
    private static func encodeSound(_ wanted: WantedSound, asset: AVAsset, to file: URL) async throws {
        let channels = min(max(wanted.channels, 1), 2)
        let rate = wanted.sampleRate == 44_100 ? 44_100.0 : 48_000.0
        let reader = try AVAssetReader(asset: asset)
        reader.timeRange = wanted.range
        let output = AVAssetReaderTrackOutput(track: wanted.track, outputSettings: [
            AVFormatIDKey: kAudioFormatLinearPCM, AVLinearPCMBitDepthKey: 16, AVLinearPCMIsFloatKey: false,
            AVLinearPCMIsBigEndianKey: false, AVLinearPCMIsNonInterleaved: false,
            AVSampleRateKey: rate, AVNumberOfChannelsKey: channels])
        guard reader.canAdd(output) else { throw Failure.soundUnusable("reader refused") }
        reader.add(output)
        try? FileManager.default.removeItem(at: file)
        let writer = try AVAssetWriter(outputURL: file, fileType: .mov)
        let settings: [String: Any] = [
            AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: rate, AVNumberOfChannelsKey: channels,
            AVEncoderBitRateKey: ConnectedAudioDerivative.targetBitrate]
        guard writer.canApply(outputSettings: settings, forMediaType: .audio) else { throw Failure.soundUnusable("writer refused") }
        let input = AVAssetWriterInput(mediaType: .audio, outputSettings: settings)
        input.expectsMediaDataInRealTime = false
        writer.add(input)
        guard reader.startReading(), writer.startWriting() else {
            throw (reader.error ?? writer.error) ?? Failure.soundUnusable("could not start")
        }
        writer.startSession(atSourceTime: wanted.range.start)
        let pump = SoundPump(output: output, input: input)
        await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in
            pump.input.requestMediaDataWhenReady(on: DispatchQueue(label: "etudes.share.video.sound")) {
                while pump.input.isReadyForMoreMediaData {
                    if let buffer = pump.output.copyNextSampleBuffer() { pump.input.append(buffer) }
                    else { pump.input.markAsFinished(); done.resume(); return }
                }
            }
        }
        await writer.finishWriting()
        guard reader.status == .completed, writer.status == .completed else {
            throw (reader.error ?? writer.error) ?? Failure.soundUnusable("conversion stopped")
        }
    }

    // MARK: - What a track stores around what it plays

    /// A file writes where play ends in 600ths of a second, so the end can
    /// sit up to 1.7 ms inside the last packet. The packet count is the
    /// exact test; this only allows for that rounding.
    private static let editRounding = 0.0025

    /// Read from the samples themselves, not from the file's summary.
    struct Storage: Equatable {
        var sampleCount = 0
        var payloadBytes: Int64 = 0
        /// Whole samples that end before what plays begins.
        var samplesBefore = 0
        /// Whole samples that begin at or after what plays ends.
        var samplesAfter = 0
        /// Stored before what plays: start of play minus the first sample.
        var leadIn = CMTime.zero
        /// Stored after what plays: end of the last sample minus end of play.
        var tail = CMTime.zero
        var packetDuration = CMTime.zero
        /// What plays, in the track's own time.
        var shown = CMTimeRange.zero
    }

    /// nil when it cannot be established: more than one edit, a speed
    /// change, or samples that cannot be read. Callers treat nil as unsafe.
    static func storage(of track: AVAssetTrack) async throws -> Storage? {
        let segments = try await track.load(.segments).filter { !$0.isEmpty }
        guard segments.count == 1, let map = segments.first?.timeMapping,
              abs(map.source.duration.seconds - map.target.duration.seconds) < 0.002,
              try await track.load(.canProvideSampleCursors),
              let cursor = track.makeSampleCursorAtFirstSampleInDecodeOrder() else { return nil }
        var stored = Storage()
        stored.shown = map.target
        stored.packetDuration = cursor.currentSampleDuration
        var first = CMTime.positiveInfinity, last = CMTime.negativeInfinity
        let slack = CMTime(value: 1, timescale: 1000)
        repeat {
            let start = cursor.presentationTimeStamp, length = cursor.currentSampleDuration
            guard start.isNumeric, length.isNumeric else { return nil }
            stored.sampleCount += 1
            stored.payloadBytes += cursor.currentSampleStorageRange.length
            first = min(first, start); last = max(last, start + length)
            if start + length <= map.source.start + slack { stored.samplesBefore += 1 }
            if start >= map.source.end - slack { stored.samplesAfter += 1 }
        } while cursor.stepInDecodeOrder(byCount: 1) == 1
        stored.leadIn = max(.zero, map.source.start - first)
        stored.tail = max(.zero, last - map.source.end)
        return stored
    }

    // MARK: - The checks a copy must pass before it may leave

    private static func verify(_ url: URL, pictureSeconds: Double, sound: PreparedSound?,
                               purpose: Purpose) async throws -> [String] {
        let connected = purpose.isConnected
        var untouched: Storage?
        if case .outsideUntouched(let stored) = purpose { untouched = stored }
        var problems: [String] = []
        let asset = AVURLAsset(url: url, options: [AVURLAssetPreferPreciseDurationAndTimingKey: true])
        let all = try await asset.load(.tracks)
        let pictures = all.filter { $0.mediaType == .video }, sounds = all.filter { $0.mediaType == .audio }
        if pictures.count != 1 { problems.append("picture tracks \(pictures.count)") }
        if sounds.count != (sound == nil ? 0 : 1) { problems.append("sound tracks \(sounds.count), wanted \(sound == nil ? 0 : 1)") }
        if all.count != pictures.count + sounds.count { problems.append("other tracks \(all.count - pictures.count - sounds.count)") }
        if try await !asset.load(.metadata).isEmpty { problems.append("file metadata") }
        for track in all {
            if try await !track.load(.metadata).isEmpty { problems.append("track metadata") }
        }

        if let picture = pictures.first {
            let (range, natural, transform, fps, formats) =
                try await picture.load(.timeRange, .naturalSize, .preferredTransform, .nominalFrameRate, .formatDescriptions)
            if abs(range.duration.seconds - pictureSeconds) > 0.1 {
                problems.append(String(format: "picture %.3f s, wanted %.3f s", range.duration.seconds, pictureSeconds))
            }
            let format = formats.first
            if untouched == nil {
                if !transform.isIdentity { problems.append("not upright") }
                if format.map({ CMFormatDescriptionGetMediaSubType($0) }) != kCMVideoCodecType_HEVC { problems.append("not HEVC") }
            }
            if connected {
                if max(natural.width, natural.height) > 1920 || min(natural.width, natural.height) > 1080 { problems.append("over 1080p") }
                if fps > 30.5 { problems.append(String(format: "%.1f fps", fps)) }
                let transfer = format.flatMap { CMFormatDescriptionGetExtension($0, extensionKey: kCMFormatDescriptionExtension_TransferFunction) } as? String
                if transfer != (kCMFormatDescriptionTransferFunction_ITU_R_709_2 as String) { problems.append("not SDR") }
            }
            if let stored = try await storage(of: picture) {
                if stored.samplesBefore > 0 || stored.samplesAfter > 0 {
                    problems.append("hidden picture \(stored.samplesBefore) before, \(stored.samplesAfter) after")
                }
                // An untouched picture is the source's own frames, every
                // one and nothing more.
                if let untouched, stored.sampleCount != untouched.sampleCount || stored.payloadBytes != untouched.payloadBytes {
                    problems.append("picture not carried as stored: \(stored.sampleCount) frames for \(untouched.sampleCount)")
                }
            } else {
                problems.append("picture storage unknown")
            }
        }

        if let sound, let heard = sounds.first {
            // The prepared sound was checked before the picture was encoded;
            // here it must have arrived as the same packets, nothing added.
            if let stored = try await storage(of: heard) {
                if stored.sampleCount != sound.stored.sampleCount || stored.payloadBytes != sound.stored.payloadBytes {
                    problems.append("sound not carried as prepared: \(stored.sampleCount) packets for \(sound.stored.sampleCount)")
                }
                if abs(stored.leadIn.seconds - sound.stored.leadIn.seconds) > 0.0005 || stored.tail.seconds > sound.stored.tail.seconds + editRounding {
                    problems.append(String(format: "sound stored outside what plays: %.1f ms before, %.1f ms after",
                                           stored.leadIn.seconds * 1000, stored.tail.seconds * 1000))
                }
                if abs(stored.shown.duration.seconds - sound.range.duration.seconds) > 0.005 {
                    problems.append(String(format: "sound %.3f s, wanted %.3f s", stored.shown.duration.seconds, sound.range.duration.seconds))
                }
            } else {
                problems.append("sound storage unknown")
            }
        }
        return problems
    }

    // MARK: - Small things

    static func fileBytes(_ url: URL) -> Int {
        ((try? FileManager.default.attributesOfItem(atPath: url.path))?[.size] as? NSNumber)?.intValue ?? 0
    }

    /// Sorts what went wrong into what the caller acts on. Numbers and
    /// identifiers only: no file name, path or content.
    static func classify(_ error: Error) -> Error {
        if error is Failure || error is CancellationError { return error }
        let ns = error as NSError
        if ns.domain == AVFoundationErrorDomain {
            // -11847 operation interrupted (measured on Device B when the app
            // left the foreground mid-copy), -11818 session interrupted,
            // -11819 media services reset, -11801 out of memory.
            if [-11847, -11818, -11819, -11801].contains(ns.code) { return Failure.interrupted }
            if ns.code == AVError.Code.diskFull.rawValue { return Failure.storageFull }
        }
        if ns.domain == NSCocoaErrorDomain {
            if ns.code == NSUserCancelledError { return Failure.interrupted }
            if ns.code == NSFileWriteOutOfSpaceError { return Failure.storageFull }
        }
        return Failure.couldNotPrepare(ConnectedAudioDerivative.diagnostic(error))
    }
}
