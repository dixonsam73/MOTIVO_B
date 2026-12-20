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

    func testListenOnlyCopiesAndReleasesJustItsOwnFile() async throws {
        for ext in ["wav", "aiff", "m4a", "flac"] {
            let source = try fixture(ext)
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
