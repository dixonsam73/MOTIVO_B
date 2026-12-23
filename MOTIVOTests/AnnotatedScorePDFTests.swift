#if DEBUG
import XCTest
import PencilKit
import PDFKit
@testable import Etudes

@MainActor
final class AnnotatedScorePDFTests: XCTestCase {
    private let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    private var source: URL { directory.appendingPathComponent("Source.pdf") }
    private var score: ConnectedScoreShareRequest!
    private var store: ScoreInkStore { score.ink! }

    override func setUp() async throws {
        try await super.setUp()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let bounds = CGRect(x: 0, y: 0, width: 300, height: 400)
        let data = UIGraphicsPDFRenderer(bounds: bounds).pdfData { renderer in
            for i in 1...4 {
                renderer.beginPage()
                ("Étude \(i)" as NSString).draw(at: CGPoint(x: 32, y: 30), withAttributes: [.font: UIFont.systemFont(ofSize: 17)])
                for y in stride(from: 100, through: 140, by: 10) {
                    renderer.cgContext.fill(CGRect(x: 32, y: y, width: 236, height: 1))
                }
                renderer.cgContext.fillEllipse(in: CGRect(x: 95, y: 116, width: 10, height: 8))
            }
        }
        let document = try XCTUnwrap(PDFDocument(data: data))
        for i in 0..<4 {
            let page = try XCTUnwrap(document.page(at: i))
            page.setBounds(CGRect(x: 15, y: 10, width: 270, height: 370), for: .cropBox)
            page.rotation = i * 90
        }
        XCTAssertTrue(document.write(to: source))
        let id = UUID()
        score = ConnectedScoreShareRequest(scoreID: id, title: "Étude: A/B.PDF", url: source, currentPage: 2,
                                          ink: try XCTUnwrap(ScoreInkStore(scoreID: id, pdf: source, source: .init(source))))
    }

    override func tearDown() async throws {
        try FileManager.default.removeItem(at: directory)
        try await super.tearDown()
    }

    private func marks() -> PKDrawing {
        func stroke(_ y: CGFloat, width: CGFloat, ink: PKInk) -> PKStroke {
            let points = [54, 85, 116].map { x in
                PKStrokePoint(location: CGPoint(x: CGFloat(x), y: y), timeOffset: Double(x) / 1000,
                              size: CGSize(width: width, height: width), opacity: 1, force: 1, azimuth: 0, altitude: .pi / 2)
            }
            return PKStroke(ink: ink, path: PKStrokePath(controlPoints: points, creationDate: Date()))
        }
        // The crop begins 15 points from the left and 20 from the top.
        return PKDrawing(strokes: [
            stroke(100, width: 18, ink: PKInk(.marker, color: UIColor.systemYellow.withAlphaComponent(0.55))),
            // As in the Sketch round-trip test, the synthetic control point
            // size includes the monoline margin around the pen setting.
            stroke(140, width: DrawingTool.penWidths[0] + 2, ink: PKInk(DrawingTool.inkType, color: .red))
        ])
    }

    func testWholeScoreHasVisibleFlatInkAtEveryRotationAndLeavesEditableFilesAlone() async throws {
        let original = try Data(contentsOf: source)
        for number in 1...4 { try store.save(marks(), page: number) }
        let ink = try (1...4).map { try Data(contentsOf: store.file(page: $0)) }
        let file = try await AnnotatedScorePDF.make(for: score, pages: nil)
        XCTAssertEqual(file.url.lastPathComponent, "Étude A B — Annotated.pdf")
        let result = try XCTUnwrap(PDFDocument(url: file.url))
        XCTAssertEqual(result.pageCount, 4)
        for i in 0..<4 {
            let page = try XCTUnwrap(result.page(at: i))
            XCTAssertTrue(page.annotations.isEmpty)
            XCTAssertEqual(page.rotation, 0)
            let size = page.bounds(for: .mediaBox).size
            XCTAssertEqual(size, i % 2 == 0 ? CGSize(width: 270, height: 370) : CGSize(width: 370, height: 270))
            let highlight = [CGPoint(x: 85, y: 100), CGPoint(x: 270, y: 85),
                             CGPoint(x: 185, y: 270), CGPoint(x: 100, y: 185)][i]
            let line = [CGPoint(x: 85, y: 140), CGPoint(x: 230, y: 85),
                        CGPoint(x: 185, y: 230), CGPoint(x: 140, y: 185)][i]
            XCTAssertGreaterThan(try pixels(on: page, near: highlight) { $0 > 205 && $1 > 150 && $2 < 200 }, 100)
            XCTAssertGreaterThan(try pixels(on: page, near: line) { $0 > 180 && $1 < 90 && $2 < 90 }, 20)
            XCTAssertEqual(try Data(contentsOf: store.file(page: i + 1)), ink[i])
            XCTAssertEqual(try store.load(page: i + 1)?.strokes.count, 2)
        }
        XCTAssertEqual(try Data(contentsOf: source), original)
        let sample = XCTAttachment(data: try Data(contentsOf: file.url), uniformTypeIdentifier: "com.adobe.pdf")
        sample.name = "Annotated rotations.pdf"
        sample.lifetime = .keepAlways
        add(sample)
    }

    private func pixels(on page: PDFPage, near point: CGPoint, matching: (UInt8, UInt8, UInt8) -> Bool) throws -> Int {
        let context = try XCTUnwrap(CGContext(data: nil, width: 80, height: 80, bitsPerComponent: 8,
            bytesPerRow: 320, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.setFillColor(UIColor.white.cgColor)
        context.fill(CGRect(x: 0, y: 0, width: 80, height: 80))
        context.scaleBy(x: 2, y: 2)
        context.translateBy(x: 20 - point.x, y: 20 - (page.bounds(for: .mediaBox).height - point.y))
        context.drawPDFPage(try XCTUnwrap(page.pageRef))
        let bytes = try XCTUnwrap(context.data?.assumingMemoryBound(to: UInt8.self))
        return (0..<6400).filter { i in
            matching(bytes[4 * i], bytes[4 * i + 1], bytes[4 * i + 2])
        }.count
    }

    func testOnlyExplicitlySelectedPagesGoAndShareViaKeepsTheMeasuredVersion() async throws {
        let version = ScoreShareVersion()
        let pages = [4, 1, 4]
        try store.save(marks(), page: 1)
        try store.save(PKDrawing(), page: 4)
        try store.save(marks(), page: 2)
        try Data([1, 2, 3]).write(to: store.file(page: 2))
        XCTAssertTrue(version.ready)
        XCTAssertNil(try version.export(for: score, pages: pages))
        version.includeMarks = true
        XCTAssertFalse(version.ready)
        XCTAssertThrowsError(try version.export(for: score, pages: pages))
        await version.prepare(score, pages: pages)
        let payload = try XCTUnwrap(version.export(for: score, pages: pages)).payload
        XCTAssertEqual(payload.mimeType, "application/pdf")
        XCTAssertEqual(payload.filename, "Étude A B — Annotated — Pages 1, 4.pdf")
        XCTAssertEqual(payload.attachmentName, payload.filename)
        XCTAssertEqual(payload.pageCount, 2)
        let result = try XCTUnwrap(PDFDocument(url: payload.localURL))
        XCTAssertEqual(result.pageCount, 2)
        XCTAssertEqual(result.page(at: 0)?.bounds(for: .mediaBox).width, 270)
        XCTAssertEqual(result.page(at: 1)?.bounds(for: .mediaBox).width, 370)
        let bytes = try Data(contentsOf: payload.localURL)
        try store.save(PKDrawing(), page: 1)
        XCTAssertThrowsError(try version.export(for: score, pages: [2, 3]))
        XCTAssertThrowsError(try version.export(for: score, pages: pages, measured: source))
        let file = try XCTUnwrap(version.export(for: score, pages: pages, measured: payload.localURL))
        let outside = NativeAttachmentFile.annotated(file)
        XCTAssertEqual(outside.url, payload.localURL)
        XCTAssertEqual(try Data(contentsOf: outside.url), bytes)
        version.includeMarks = false
        XCTAssertNil(try version.export(for: score, pages: pages))
        XCTAssertTrue(FileManager.default.fileExists(atPath: outside.url.path))
        XCTAssertNil(try ScoreShareVersion().export(for: score, pages: nil))
    }

    func testCurrentPageOnlyErasureDamageAndSourceReplacementNeverFallBack() async throws {
        try store.save(marks(), page: score.currentPage)
        let pages = [score.currentPage]
        let version = ScoreShareVersion()
        version.includeMarks = true
        await version.prepare(score, pages: pages)
        let url = try XCTUnwrap(version.export(for: score, pages: pages)?.url)
        XCTAssertEqual(url.lastPathComponent, "Étude A B — Annotated — Page 2.pdf")
        XCTAssertEqual(PDFDocument(url: url)?.pageCount, 1)
        version.includeMarks = false
        XCTAssertFalse(FileManager.default.fileExists(atPath: url.path))
        func refuse(_ selection: [Int]?) async {
            let share = ScoreShareVersion()
            share.includeMarks = true
            await share.prepare(score, pages: selection)
            XCTAssertFalse(share.ready)
            XCTAssertNotNil(share.error)
            XCTAssertThrowsError(try share.export(for: score, pages: selection))
        }
        await refuse([])
        await refuse([2, 5])
        await refuse([1])
        try store.save(PKDrawing(), page: 2)
        await refuse(pages)
        try store.save(marks(), page: 3)
        try Data([0]).write(to: store.file(page: 2))
        await refuse(nil)
        await refuse([2, 3])
        try Data(contentsOf: source).write(to: source, options: .atomic)
        await refuse([3])
    }

    func testAFlattenedManuscriptCarriesNeitherEditableDrawingNorAnnotations() async throws {
        let sketch = ManuscriptSketch(paper: ManuscriptPaper(kind: .singleStaff, clef: .bass), drawing: marks())
        try ManuscriptSketchFile.write(sketch, to: source)
        XCTAssertTrue(ManuscriptSketchFile.carriesSketch(source))
        score.ink = try XCTUnwrap(ScoreInkStore(scoreID: score.scoreID, pdf: source, source: .init(source)))
        try store.save(marks(), page: 1)
        let pdf = try await AnnotatedScorePDF.make(for: score, pages: [1])
        XCTAssertTrue(ManuscriptSketchFile.isClean(pdf.url))
        XCTAssertTrue(try XCTUnwrap(PDFDocument(url: pdf.url)?.page(at: 0)).annotations.isEmpty)
        XCTAssertTrue(ManuscriptSketchFile.carriesSketch(source))
        XCTAssertEqual(try store.load(page: 1)?.strokes.count, 2)
    }

    func testVisiblePDFAnnotationsArePartOfThePrintedPage() async throws {
        let document = try XCTUnwrap(PDFDocument(url: source))
        for i in 0..<4 {
            let page = try XCTUnwrap(document.page(at: i))
            let stamp = PDFAnnotation(bounds: CGRect(x: 90, y: 170, width: 20, height: 20),
                                      forType: .square, withProperties: nil)
            stamp.color = .blue
            stamp.interiorColor = .blue
            page.addAnnotation(stamp)
        }
        try XCTUnwrap(document.dataRepresentation()).write(to: source, options: .atomic)
        score.ink = try XCTUnwrap(ScoreInkStore(scoreID: score.scoreID, pdf: source, source: .init(source)))
        try store.save(marks(), page: 2)
        let file = try await AnnotatedScorePDF.make(for: score, pages: nil)
        let result = try XCTUnwrap(PDFDocument(url: file.url))
        let positions = [CGPoint(x: 85, y: 200), CGPoint(x: 170, y: 85),
                         CGPoint(x: 185, y: 170), CGPoint(x: 200, y: 185)]
        for (i, position) in positions.enumerated() {
            let flat = try XCTUnwrap(result.page(at: i))
            XCTAssertTrue(flat.annotations.isEmpty)
            XCTAssertGreaterThan(try pixels(on: flat, near: position) { $0 < 60 && $1 < 60 && $2 > 200 }, 1200)
        }
    }
}
#endif
