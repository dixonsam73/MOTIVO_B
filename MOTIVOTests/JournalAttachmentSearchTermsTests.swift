//
//  JournalAttachmentSearchTermsTests.swift
//  MOTIVOTests
//
//  The Journal's search finds an entry by the name of a sketch or PDF
//  attached to it, as it already did by a recording's title.
//

import XCTest
import PencilKit
@testable import Etudes

final class JournalAttachmentSearchTermsTests: XCTestCase {

    private let id = UUID()

    private func term(kind: String?, displayName: String? = nil, fileURL: String? = nil,
                      audio: [String: String] = [:], video: [String: String] = [:],
                      isSketch: Bool = false) -> String? {
        JournalAttachmentSearchTerms.term(kind: kind, id: id, displayName: displayName, fileURL: fileURL,
                                          audioTitles: audio, videoTitles: video, isSketch: { isSketch })
    }

    func testANamedSketchOrPDFIsFoundByItsName() {
        XCTAssertEqual(term(kind: "pdf", displayName: "  Coda idea ", fileURL: "/a/\(id.uuidString).pdf"), "Coda idea")
        XCTAssertEqual(term(kind: "file", displayName: "Set list"), "Set list")
    }

    func testAnUnnamedSketchOffersNothing() {
        // Its file is named by an id, which nobody searches for.
        XCTAssertNil(term(kind: "pdf", displayName: nil, fileURL: "/a/\(id.uuidString).pdf"))
        XCTAssertNil(term(kind: "pdf", displayName: "   ", fileURL: "/a/\(id.uuidString).pdf"))
    }

    /// What the save paths really store for a sketch nobody named: the pad's
    /// own title, not nothing (Codex, 2026-12-12).
    func testASketchSavedUnderThePadsOwnTitleOffersNothing() {
        let saved = ManuscriptPadView.defaultTitle
        XCTAssertEqual(saved, "Sketch")
        XCTAssertNil(term(kind: "pdf", displayName: saved, isSketch: true))
        // A sketch the person named is found, and so is another PDF they
        // happened to call "Sketch".
        XCTAssertEqual(term(kind: "pdf", displayName: "Sketch 2", isSketch: true), "Sketch 2")
        XCTAssertEqual(term(kind: "pdf", displayName: saved, isSketch: false), saved)
    }

    /// The same, through the file check the Journal uses, with real files.
    @MainActor
    func testTheFileDecidesWhetherSketchIsTheDefaultTitle() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let sketch = dir.appendingPathComponent("\(UUID().uuidString).pdf")
        try ManuscriptSketchFile.write(ManuscriptSketch(paper: ManuscriptPaper(kind: .plain, clef: .none),
                                                        drawing: PKDrawing()), to: sketch)
        // The copy made for another person is the same page without the drawing's data.
        let shared = try ManuscriptSketchFile.shareableURL(for: sketch)
        defer { if shared.isTemporary { try? FileManager.default.removeItem(at: shared.url) } }
        let other = shared.url
        XCTAssertNotEqual(other.path, sketch.path)

        func search(_ url: URL) -> String? {
            JournalAttachmentSearchTerms.term(
                kind: "pdf", id: id, displayName: ManuscriptPadView.defaultTitle, fileURL: url.path,
                audioTitles: [:], videoTitles: [:],
                isSketch: { JournalAttachmentSearchTerms.isSketchFile(storedPath: url.path) })
        }
        XCTAssertNil(search(sketch), "an untitled sketch must not be found by typing Sketch")
        XCTAssertEqual(search(other), "Sketch", "a PDF that is not a sketch keeps the name it was given")
    }

    func testRecordingsAreFoundAsBefore() {
        XCTAssertEqual(term(kind: "audio", fileURL: "/a/Take 3.m4a", audio: [id.uuidString: "Slow take"]), "Slow take")
        XCTAssertEqual(term(kind: " Video ", fileURL: "/a/clip.mov", video: [id.uuidString: "Bowing"]), "Bowing")
        XCTAssertEqual(term(kind: "audio", fileURL: "/a/Take 3.m4a"), "Take 3")
        XCTAssertEqual(term(kind: "audio", fileURL: "file:///a/Take%203.m4a"), "Take 3")
        XCTAssertNil(term(kind: "audio"))
    }

    func testTheJournalSearchUsesIt() throws {
        let source = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("MOTIVO/ContentView.swift")
        let code = try String(contentsOf: source, encoding: .utf8)
        XCTAssertTrue(code.contains("JournalAttachmentSearchTerms.term("))
        XCTAssertTrue(code.contains("displayName: attachment.value(forKey: \"displayName\") as? String"))
    }
}
