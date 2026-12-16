import XCTest
import PDFKit
import PencilKit
@testable import Etudes

/// C-272: a score shared Outside Études with only some pages chosen leaves
/// as a file holding exactly those pages.
final class ScoreExcerptOutsideShareTests: XCTestCase {
    private let fm = FileManager.default

    /// A PDF whose page n is 100 + 10n points wide, so a page can be told
    /// apart from every other by its size.
    private func score(pages: Int = 6) throws -> URL {
        let url = fm.temporaryDirectory.appendingPathComponent("C272-\(UUID().uuidString).pdf")
        addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        let context = try XCTUnwrap(CGContext(url as CFURL, mediaBox: nil, nil))
        for n in 1...pages {
            var box = CGRect(x: 0, y: 0, width: 100 + 10 * n, height: 200)
            context.beginPage(mediaBox: &box)
            context.fill(CGRect(x: 10, y: 10, width: 50, height: 50))
            context.endPage()
        }
        context.closePDF()
        return url
    }

    /// The original page numbers of the pages in a file, read from their widths.
    private func pages(in url: URL) throws -> [Int] {
        let document = try XCTUnwrap(PDFDocument(url: url))
        return (0..<document.pageCount).compactMap { document.page(at: $0) }
            .map { Int(($0.bounds(for: .mediaBox).width - 100) / 10) }
    }

    private func leaving(_ original: URL, pages: [Int]?, measured: URL? = nil, title: String = "Bach Suite.PDF") throws -> URL {
        let out = try OversizedShareVia.fileForOutsideShare(original: original, selectedPages: pages, measured: measured, scoreTitle: title)
        if out != original { addTeardownBlock { try? FileManager.default.removeItem(at: out) } }
        return out
    }

    func testCurrentPageLeavesAsThatPageAlone() throws {
        let whole = try score()
        let out = try leaving(whole, pages: [4])
        XCTAssertNotEqual(out, whole)
        XCTAssertEqual(try pages(in: out), [4])
        XCTAssertEqual(out.lastPathComponent, "Bach Suite — Page 4.pdf")
    }

    func testSelectedPagesLeaveAsExactlyThosePages() throws {
        let whole = try score()
        XCTAssertEqual(try pages(in: try leaving(whole, pages: [2, 3, 4])), [2, 3, 4])
        XCTAssertEqual(try pages(in: try leaving(whole, pages: [1, 3, 6])), [1, 3, 6], "pages that are not next to each other")
        XCTAssertEqual(try pages(in: try leaving(whole, pages: [6, 1, 3, 3])), [1, 3, 6], "in page order, each once")
        XCTAssertEqual(try pages(in: whole), [1, 2, 3, 4, 5, 6], "the score itself is untouched")
    }

    func testExcerptNamesMatchTheActualSelectionAndStayDistinct() throws {
        let whole = try score()
        let range = try leaving(whole, pages: [4, 2, 2, 3], title: " Étude: A/B.pdf ")
        XCTAssertEqual(range.lastPathComponent, "Étude A B — Pages 2–4.pdf")
        let first = try leaving(whole, pages: [6, 1, 3, 3])
        let second = try leaving(whole, pages: [1, 3, 6])
        XCTAssertEqual(first.lastPathComponent, "Bach Suite — Pages 1, 3, 6.pdf")
        XCTAssertEqual(first.lastPathComponent, second.lastPathComponent)
        XCTAssertEqual(ScoreShareName.filename(title: "Bach Suite.PDF", selectedPages: [6, 1, 3, 3]),
                       first.lastPathComponent)
        XCTAssertEqual(ScoreShareName.filename(title: "Bach Suite.PDF", selectedPages: nil), "Bach Suite.pdf")
        XCTAssertNotEqual(first, second)
        XCTAssertEqual(try pages(in: first), [1, 3, 6])
        let missing = try leaving(whole, pages: [1], title: " / : ")
        XCTAssertEqual(missing.lastPathComponent, "Score — Page 1.pdf")
        let long = try leaving(whole, pages: [2, 3], title: String(repeating: "楽譜", count: 200))
        XCTAssertTrue(long.lastPathComponent.hasSuffix(" — Pages 2–3.pdf"))
        XCTAssertLessThanOrEqual(long.lastPathComponent.utf8.count, 255)
    }

    func testEntireDocumentStillLeavesWhole() throws {
        let whole = try score()
        XCTAssertEqual(try leaving(whole, pages: nil), whole)
        XCTAssertEqual(try leaving(whole, pages: []), whole)
    }

    /// From the too-large card the file already made and measured goes.
    func testTheMeasuredFileStillGoes() throws {
        let whole = try score()
        let measured = try PDFSubsetExporter.export(from: whole, selectedPages: [2, 5])
        let out = try leaving(whole, pages: [2, 5], measured: measured)
        defer { try? fm.removeItem(at: measured) }
        XCTAssertEqual(out.lastPathComponent, "Bach Suite — Pages 2, 5.pdf")
        XCTAssertEqual(try fm.attributesOfItem(atPath: out.path)[.systemFileNumber] as? NSNumber,
                       try fm.attributesOfItem(atPath: measured.path)[.systemFileNumber] as? NSNumber)
        XCTAssertEqual(try pages(in: out), [2, 5])
        // A whole score that was too large goes as the file measured, as before.
        XCTAssertEqual(try leaving(whole, pages: nil, measured: measured), measured)
    }

    func testAFailedExportThrowsAndNeverReturnsTheWholeScore() throws {
        let whole = try score()
        XCTAssertThrowsError(try leaving(whole, pages: [9]), "a page the score does not have")
        XCTAssertThrowsError(try leaving(whole, pages: [2, 9]), "one real page and one not: not a shorter excerpt")
        XCTAssertThrowsError(try leaving(whole, pages: [0]))
        XCTAssertThrowsError(try leaving(whole, pages: [2], measured: whole), "the whole score offered as the excerpt")
        let notAPDF = fm.temporaryDirectory.appendingPathComponent("C272-\(UUID().uuidString).pdf")
        try Data("not a pdf".utf8).write(to: notAPDF)
        addTeardownBlock { try? FileManager.default.removeItem(at: notAPDF) }
        XCTAssertThrowsError(try leaving(notAPDF, pages: [1]))
    }

    /// Other attachments are not PDFs with pages chosen and go as they are.
    func testOtherFilesAreUnchanged() throws {
        let audio = fm.temporaryDirectory.appendingPathComponent("C272-\(UUID().uuidString).m4a")
        try Data([1, 2, 3]).write(to: audio)
        addTeardownBlock { try? FileManager.default.removeItem(at: audio) }
        XCTAssertEqual(try leaving(audio, pages: nil), audio)
    }

    /// An excerpt of a manuscript sketch goes without its editable drawing.
    func testASketchExcerptLeavesClean() throws {
        let url = fm.temporaryDirectory.appendingPathComponent("C272-\(UUID().uuidString).pdf")
        addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        try ManuscriptSketchFile.write(ManuscriptSketch(paper: ManuscriptPaper(kind: .singleStaff, clef: .bass), drawing: PKDrawing()), to: url)
        XCTAssertTrue(ManuscriptSketchFile.carriesSketch(url))
        let out = try leaving(url, pages: [1])
        XCTAssertTrue(ManuscriptSketchFile.isClean(out))
        XCTAssertEqual(PDFDocument(url: out)?.pageCount, 1)
    }

    /// The Outside Études row passes the chosen pages, and a failure shows
    /// the alert: there is no second attempt with the original.
    func testTheShareScreenPassesTheChosenPages() throws {
        let path = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("MOTIVO/ConnectedAttachmentShareUI.swift")
        let text = try String(contentsOf: path, encoding: .utf8)
        let start = try XCTUnwrap(text.range(of: "private func shareOutside(measured: URL? = nil) {"))
        let rest = text[start.upperBound...]
        let body = String(rest[..<(try XCTUnwrap(rest.range(of: "\n    }\n")).lowerBound)])
        XCTAssertTrue(body.contains("original: url, selectedPages: selectedPages, measured: measured, scoreTitle: request.title"))
        XCTAssertEqual(body.components(separatedBy: "onIOSShare(").count - 1, 1, "one hand-over, inside the do")
        let failure = try XCTUnwrap(body.range(of: "} catch {"))
        XCTAssertFalse(body[failure.upperBound...].contains("onIOSShare"))
        XCTAssertTrue(body[failure.upperBound...].contains("errorMessage ="))
    }
}
