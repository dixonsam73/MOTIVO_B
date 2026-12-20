import XCTest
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

    func testListenOnlyCopiesAndReleasesJustItsOwnFile() async throws {
        // The other formats have speech fixtures. For MP3 use 60 silent
        // MPEG-1 Layer III frames, 128 kb/s at 44.1 kHz without padding.
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let mp3 = dir.appendingPathComponent("probe.mp3")
        var silent = Data()
        for _ in 0..<60 {
            silent.append(contentsOf: [0xff, 0xfb, 0x90, 0x00])
            silent.append(Data(count: 413))
        }
        try silent.write(to: mp3)
        for ext in MediaFormat.audioExtensions {
            let source = try ext == "mp3" ? mp3 : fixture(ext)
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
