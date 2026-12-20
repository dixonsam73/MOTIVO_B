import XCTest
import AVFoundation
import UniformTypeIdentifiers
@testable import Etudes

final class OpenAudioTests: XCTestCase {
    private func fixture(_ ext: String) throws -> URL {
        try XCTUnwrap(Bundle(for: Self.self).url(forResource: "probe", withExtension: ext))
    }

    func testPickerOnlyOffersTheEditorsAudioFormats() throws {
        let audio = try MediaFormat.allCases.filter { $0.kind == .audio }.map {
            try XCTUnwrap(UTType(filenameExtension: $0.fileExtension))
        }
        XCTAssertEqual(Set(MediaFormat.audioContentTypes), Set(audio + [.mpeg4Audio]))
        XCTAssertTrue(Set(audio).isSubset(of: Set(AttachmentImportPolicy.importerContentTypes)))
    }

    func testBothInstallsRegisterJustThePickersAudioTypesAsAnAlternateViewer() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("MOTIVO")
        for name in ["Info.plist", "Info-SyncTest.plist"] {
            let data = try Data(contentsOf: root.appendingPathComponent(name))
            let info = try XCTUnwrap(PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
            let types = try XCTUnwrap(info["CFBundleDocumentTypes"] as? [[String: Any]])
            let audio = try XCTUnwrap(types.first)
            XCTAssertEqual(types.count, 1)
            XCTAssertEqual(audio["CFBundleTypeRole"] as? String, "Viewer")
            XCTAssertEqual(audio["LSHandlerRank"] as? String, "Alternate")
            XCTAssertEqual(Set(try XCTUnwrap(audio["LSItemContentTypes"] as? [String])),
                           Set(MediaFormat.audioContentTypes.map(\.identifier)))
            XCTAssertEqual(info["LSSupportsOpeningDocumentsInPlace"] as? Bool, true)
            XCTAssertNotEqual(info["UIFileSharingEnabled"] as? Bool, true)
        }
    }

    private func checkBothClocks(_ source: URL) async throws {
        let player = try AVAudioPlayer(contentsOf: source).duration
        let asset = try await AVURLAsset(url: source).load(.duration).seconds
        for duration in [player, asset] {
            var selection = AudioPassage(isOpen: true)
            selection.move(.a, to: 0.2, duration: duration)
            selection.move(.b, to: duration, duration: duration)
            let saved = try XCTUnwrap(RecordingLoop(selection, duration: duration))
            let timeline = await RecordingTimeline.load(source, saved: saved)
            XCTAssertEqual(timeline.duration, player, accuracy: 0.0001)
            let restored = try XCTUnwrap(saved.suspended(for: timeline.duration, legacyDuration: timeline.legacyDuration))
            XCTAssertEqual(restored.range, 0.2..<min(duration, player))
            XCTAssertNil(restored.repeatingRange)
            XCTAssertNil(saved.suspended(for: player + 1, legacyDuration: asset + 1))
        }
    }

    func testLoopRecallWithPartialAACPacket() async throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID()).m4a")
        defer { try? FileManager.default.removeItem(at: url) }
        do {
            let file = try AVAudioFile(forWriting: url, settings: [
                AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 48000, AVNumberOfChannelsKey: 1
            ])
            let buffer = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: 56123))
            buffer.frameLength = buffer.frameCapacity
            buffer.floatChannelData?[0].update(repeating: 0, count: Int(buffer.frameLength))
            try file.write(from: buffer)
        }
        try await checkBothClocks(url)
    }

    static func silentMP3(in dir: URL) throws -> URL {
        // 60 silent MPEG-1 Layer III frames, 128 kb/s at 44.1 kHz without padding.
        var silent = Data()
        for _ in 0..<60 {
            silent.append(contentsOf: [0xff, 0xfb, 0x90, 0x00])
            silent.append(Data(count: 413))
        }
        let mp3 = dir.appendingPathComponent("probe.mp3")
        try silent.write(to: mp3)
        return mp3
    }

    func testListenOnlyCopiesAndReleasesJustItsOwnFile() async throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let mp3 = try Self.silentMP3(in: dir)
        for ext in MediaFormat.audioExtensions {
            let source = try ext == "mp3" ? mp3 : fixture(ext)
            try await checkBothClocks(source)
            let bytes = try Data(contentsOf: source)
            var opened: OpenedAudio? = try await OpenedAudio.prepare(source)
            let copy = try XCTUnwrap(opened?.url)
            XCTAssertNotEqual(copy, source)
            XCTAssertEqual(copy.pathExtension, ext)
            XCTAssertEqual(opened?.title, "probe")
            XCTAssertGreaterThan(opened?.duration ?? 0, 0)
            XCTAssertEqual(try Data(contentsOf: copy), bytes)
            opened = nil
            XCTAssertFalse(FileManager.default.fileExists(atPath: copy.path))
            XCTAssertEqual(try Data(contentsOf: source), bytes)
        }
    }

    func testOpeningLargeStagedAudioReusesTheFile() async throws {
        // Sparse file exercises the same path as a long PCM recording without
        // adding hundreds of megabytes of fixtures or decoding on the test host.
        let fm = FileManager.default
        let file = fm.temporaryDirectory.appendingPathComponent("\(UUID()).wav")
        try Data().write(to: file)
        defer { try? fm.removeItem(at: file) }
        let writer = try FileHandle(forWritingTo: file)
        try writer.truncate(atOffset: 600 * 1024 * 1024)
        try writer.close()
        let clip = StagedAttachment(id: UUID(), data: try Data(contentsOf: file, options: .alwaysMapped),
                                    kind: .audio, sourceFormat: .wav, audioBackingFile: file)
        let alias = try await clip.timerAudioURL()
        defer { try? fm.removeItem(at: alias) }
        XCTAssertEqual(alias.deletingPathExtension().lastPathComponent, clip.id.uuidString)
        let original = try fm.attributesOfItem(atPath: file.path)
        let opened = try fm.attributesOfItem(atPath: alias.path)
        XCTAssertEqual(try XCTUnwrap(original[.systemFileNumber] as? NSNumber),
                       try XCTUnwrap(opened[.systemFileNumber] as? NSNumber))
    }

    func testRejectsRemoteUnsupportedAndUnreadableFiles() async throws {
        let bad = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID()).mp3")
        try Data("unreadable".utf8).write(to: bad)
        defer { try? FileManager.default.removeItem(at: bad) }
        for source in [bad, try fixture("caf"), try XCTUnwrap(URL(string: "https://example.invalid/a.wav"))] {
            do {
                _ = try await OpenedAudio.prepare(source)
                XCTFail("Unexpectedly opened \(source)")
            } catch { }
        }
        XCTAssertEqual(try Data(contentsOf: bad), Data("unreadable".utf8))
    }

    func testReceivedAndOpenedFilesCanLoopWithoutEditingOrEnablingFeedLoops() throws {
        let url = try fixture("wav")
        let mode = AudioListeningMode.standalone
        XCTAssertTrue(mode.usesLocalPlayer(for: url))
        XCTAssertTrue(mode.allowsLoop(for: url))
        XCTAssertFalse(mode.hasEditingTools)
        XCTAssertFalse(mode.allowsLoop(for: try XCTUnwrap(URL(string: "https://example.invalid/a.wav"))))
        XCTAssertFalse(AudioListeningMode.feed([:]).allowsLoop(for: url))
    }
}
