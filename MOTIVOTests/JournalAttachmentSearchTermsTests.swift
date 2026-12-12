//
//  JournalAttachmentSearchTermsTests.swift
//  MOTIVOTests
//
//  The Journal's search finds an entry by the name of a sketch or PDF
//  attached to it, as it already did by a recording's title.
//

import XCTest
@testable import Etudes

final class JournalAttachmentSearchTermsTests: XCTestCase {

    private let id = UUID()

    private func term(kind: String?, displayName: String? = nil, fileURL: String? = nil,
                      audio: [String: String] = [:], video: [String: String] = [:]) -> String? {
        JournalAttachmentSearchTerms.term(kind: kind, id: id, displayName: displayName, fileURL: fileURL,
                                          audioTitles: audio, videoTitles: video)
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
