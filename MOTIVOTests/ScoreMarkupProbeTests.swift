#if DEBUG && !SYNCTEST
import XCTest
import SwiftUI
import PencilKit
import PDFKit
@testable import Etudes

@MainActor
final class ScoreMarkupProbeTests: XCTestCase {
    private func stroke(at point: CGPoint) -> PKDrawing {
        let points = (-10...10).map { i in
            PKStrokePoint(location: CGPoint(x: point.x + CGFloat(i), y: point.y),
                          timeOffset: Double(10 + i) / 100, size: CGSize(width: 5, height: 5),
                          opacity: 1, force: 1, azimuth: 0, altitude: .pi / 2)
        }
        let path = PKStrokePath(controlPoints: points, creationDate: Date())
        return PKDrawing(strokes: [PKStroke(ink: PKInk(.pen, color: .red), path: path)])
    }

    private func host(_ url: URL, reader: PDFScoreController, ink: ScoreMarkupOverlay,
                      selected: [Int]? = nil, initial: Int = 1) throws -> UIWindow {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: PDFScoreRepresentable(
            url: url, selectedPages: selected, controller: reader,
            pageIndex: .constant(0), pageCount: .constant(0),
            initialPage: initial, onPageChange: nil, onFailure: nil
        ).environment(ink))
        window.isHidden = false
        return window
    }

    func testJournalReadsOriginalPagesAndCannotOverwriteLaterEditsOrErasure() async throws {
        let suite = "ink-probe-\(UUID())"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
        let original = try ScoreMarkupSample.make()
        defer {
            defaults.removePersistentDomain(forName: suite)
            try? FileManager.default.removeItem(at: root)
            try? FileManager.default.removeItem(at: original)
        }
        let library = ScoreLibraryStore(defaults: defaults, scoresDirectory: root)
        let item = try library.importPDF(from: original)
        let url = library.url(for: item)
        let score = try XCTUnwrap(library.journalScore(for: url))
        let store = try XCTUnwrap(ScoreInkStore(scoreID: item.id, pdf: url, source: .init(url)))
        try store.save(stroke(at: CGPoint(x: 180, y: 120)), page: 4)
        let journal = ScoreMarkupOverlay(scoreID: item.id, pdf: url, journal: score)
        let reader = PDFScoreController()
        let window = try host(url, reader: reader, ink: journal, selected: [4, 2, 4, 99])
        defer { window.isHidden = true }
        try await Task.sleep(for: .milliseconds(450))
        XCTAssertEqual(journal.viewer?.document?.pageCount, 2)
        XCTAssertEqual(journal.originalPage(1), 2)
        XCTAssertNil(journal.originalPage(3))
        XCTAssertTrue(reader.goToPage(2))
        try await Task.sleep(for: .milliseconds(350))
        let viewer = try XCTUnwrap(journal.viewer)
        let current = try XCTUnwrap(viewer.currentPage)
        let preview = try XCTUnwrap(journal.pdfView(viewer, overlayViewFor: current) as? JournalInkView)
        let marks = try XCTUnwrap(preview.subviews.first as? UIImageView)
        XCTAssertEqual(preview.number, 4)
        XCTAssertNotNil(marks.image)
        XCTAssertFalse(preview.isUserInteractionEnabled)
        XCTAssertNil(journal.currentCanvas)
        let request = try XCTUnwrap(journal.editor(library: library))
        XCTAssertEqual(request.page, 4)
        let revision = score.previewID
        let edit = try host(url, reader: PDFScoreController(), ink: request.ink, initial: request.page)
        defer { edit.isHidden = true }
        try await Task.sleep(for: .milliseconds(450))
        let canvas = try XCTUnwrap(request.ink.currentCanvas)
        XCTAssertEqual(canvas.number, 4)
        XCTAssertTrue(canvas.isDrawingEnabled)
        XCTAssertEqual(canvas.drawing.strokes.count, 1)
        canvas.drawing = PKDrawing()
        XCTAssertTrue(request.ink.finishEditing())
        XCTAssertNotEqual(score.previewID, revision)
        journal.snapshot()
        journal.reloadJournal()
        XCTAssertNil(marks.image)
        XCTAssertEqual(try store.load(page: 4)?.strokes.count, 0)
        XCTAssertNil(try store.load(page: 2))
        try store.save(stroke(at: CGPoint(x: 180, y: 90)), page: 4)
        journal.reloadJournal()
        for _ in 0..<100 where marks.image == nil { try await Task.sleep(for: .milliseconds(20)) }
        XCTAssertNotNil(marks.image)
        XCTAssertTrue(viewer.currentPage === current)
        XCTAssertEqual(try Data(contentsOf: original), try Data(contentsOf: url))
        try Data(contentsOf: original).write(to: url, options: .atomic)
        XCTAssertNil(journal.editor(library: library), "Reopen a replaced PDF before editing")
    }

    func testWholeJournalScorePlacesInkOnTheSameNotesThroughRotationAndZoom() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let url = root.appendingPathComponent("Journal.pdf")
        try FileManager.default.moveItem(at: ScoreMarkupSample.make(), to: url)
        let score = JournalScore(id: UUID(), pdf: url, canEdit: false)
        let store = try XCTUnwrap(ScoreInkStore(scoreID: score.id, pdf: url, source: .init(url)))
        let point = CGPoint(x: 184, y: 105)
        for n in 1...5 { try store.save(stroke(at: point), page: n) }
        let journal = ScoreMarkupOverlay(scoreID: score.id, pdf: url, journal: score)
        let reader = PDFScoreController()
        let window = try host(url, reader: reader, ink: journal)
        defer { window.isHidden = true }
        try await Task.sleep(for: .milliseconds(450))
        let view = try XCTUnwrap(journal.viewer)
        for n in 1...5 {
            XCTAssertTrue(reader.goToPage(n))
            try await Task.sleep(for: .milliseconds(320))
            let page = try XCTUnwrap(view.currentPage)
            let crop = try XCTUnwrap(page.pageRef).getBoxRect(.cropBox)
            let overlay = try XCTUnwrap(journal.pdfView(view, overlayViewFor: page) as? JournalInkView)
            let marks = try XCTUnwrap(overlay.subviews.first as? UIImageView)
            for _ in 0..<80 where marks.image == nil { try await Task.sleep(for: .milliseconds(20)) }
            XCTAssertNotNil(marks.image)
            XCTAssertEqual(overlay.number, n)
            XCTAssertFalse(overlay.isUserInteractionEnabled)
            XCTAssertTrue(overlay.isDescendant(of: view))
            for scale in [1.0, 1.5] {
                view.scaleFactor = view.scaleFactorForSizeToFit * scale
                view.layoutIfNeeded()
                let actual = overlay.convert(CGPoint(x: marks.frame.midX, y: marks.frame.midY), to: view)
                let expected = view.convert(CGPoint(x: crop.minX + point.x, y: crop.maxY - point.y), from: page)
                XCTAssertEqual(actual.x, expected.x, accuracy: 3, "Page \(n)")
                XCTAssertEqual(actual.y, expected.y, accuracy: 3, "Page \(n)")
            }
        }
    }

    func testReaderTogglesMarkupInPlaceAndKeepsThePageAndInk() async throws {
        let url = try ScoreMarkupSample.make()
        defer { try? FileManager.default.removeItem(at: url) }
        let original = try Data(contentsOf: url)
        let ink = ScoreMarkupOverlay()
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        var pages: [Int] = []
        let reader = PDFScoreView(url: url, initialPage: 3, onPageChange: { pages.append($0) })
        window.rootViewController = UIHostingController(rootView: reader.environment(ink))
        window.isHidden = false
        defer { window.isHidden = true }
        try await Task.sleep(for: .milliseconds(500))
        let view = try XCTUnwrap(ink.viewer)
        let page = try XCTUnwrap(view.currentPage)
        XCTAssertEqual(page.document?.index(for: page), 2)
        XCTAssertFalse(view.isInMarkupMode)
        XCTAssertFalse(try XCTUnwrap(ink.currentCanvas).isUserInteractionEnabled)
        view.scaleFactor = view.scaleFactorForSizeToFit * 1.6
        let zoom = view.scaleFactor
        ink.editing = true
        try await Task.sleep(for: .milliseconds(350))
        XCTAssertTrue(view.isInMarkupMode)
        XCTAssertEqual(ink.tool, .fine)
        let canvas = try XCTUnwrap(ink.currentCanvas)
        XCTAssertTrue(canvas.isDrawingEnabled)
        XCTAssertEqual(canvas.drawingPolicy, UIDevice.current.userInterfaceIdiom == .pad ? .pencilOnly : .anyInput)
        ink.finger = true
        ink.tool = .highlighter
        XCTAssertEqual(canvas.drawingPolicy, .anyInput)
        XCTAssertEqual((canvas.tool as? PKInkingTool)?.inkType, .marker)
        canvas.drawing = stroke(at: CGPoint(x: 180, y: 180))
        ink.editing = false
        try await Task.sleep(for: .milliseconds(350))
        XCTAssertTrue(ink.viewer === view)
        XCTAssertTrue(view.currentPage === page)
        XCTAssertEqual(view.scaleFactor, zoom, accuracy: 0.02)
        XCTAssertFalse(view.isInMarkupMode)
        XCTAssertFalse(try XCTUnwrap(ink.currentCanvas).isDrawingEnabled)
        XCTAssertEqual(ink.currentCanvas?.drawing.strokes.count, 1)
        XCTAssertEqual(pages.last, 3)
        XCTAssertEqual(try Data(contentsOf: url), original)
    }

    func testDrawingControlsFitANarrowWindow() {
        let toolbar = DrawingToolbar(tool: .constant(.medium), finger: .constant(true),
                                     canUndo: true, canRedo: false, undo: {}, redo: {})
        let hosted = UIHostingController(rootView: toolbar)
        for width: CGFloat in [320, 375, 430, 600] {
            let measured = hosted.sizeThatFits(in: CGSize(width: width, height: 200))
            XCTAssertLessThanOrEqual(measured.width, width + 0.5)
            XCTAssertGreaterThanOrEqual(measured.height, 44)
            XCTAssertLessThanOrEqual(measured.height, width >= 430 ? 70 : 120)
        }
    }

    func testLiveOverlayMatchesFlattenedInkAtAllRotations() async throws {
        let url = try ScoreMarkupSample.make()
        defer { try? FileManager.default.removeItem(at: url) }
        let original = try Data(contentsOf: url)
        let ink = ScoreMarkupOverlay(), reader = PDFScoreController()
        let window = try host(url, reader: reader, ink: ink)
        defer { window.isHidden = true }
        try await Task.sleep(for: .milliseconds(400))
        let view = try XCTUnwrap(ink.viewer)
        ink.editing = true
        for i in 0..<5 {
            XCTAssertTrue(reader.goToPage(i + 1))
            try await Task.sleep(for: .milliseconds(320))
            let page = try XCTUnwrap(view.currentPage)
            let ref = try XCTUnwrap(page.pageRef)
            XCTAssertEqual(page.document?.index(for: page), i)
            let canvas = try XCTUnwrap(ink.currentCanvas, "Missing canvas on page \(i + 1)")
            let box = ref.getBoxRect(.cropBox)
            let width = ref.rotationAngle % 180 == 0 ? box.width : box.height
            let height = ref.rotationAngle % 180 == 0 ? box.height : box.width
            let bounds = CGRect(x: 0, y: 0, width: width, height: height)
            let target = CGPoint(x: 126, y: height - 103)
            let transform = ref.getDrawingTransform(.cropBox, rect: bounds, rotate: 0, preserveAspectRatio: true)
            let pagePoint = target.applying(transform.inverted())
            let hit = canvas.convert(view.convert(pagePoint, from: page), from: view)
            print("Overlay \(i + 1) rotation \(ref.rotationAngle), crop \(box), canvas \(canvas.bounds), hit \(hit)")
            XCTAssertTrue(canvas.bounds.contains(hit))
            canvas.drawing = stroke(at: hit)
            ink.snapshot()
            let bytes = try XCTUnwrap(ink.pages[i])
            XCTAssertEqual(try PKDrawing(data: bytes).strokes.count, 1)
            let flat = try ScoreMarkupSample.flatten(page, strokes: bytes)
            let attachment = XCTAttachment(data: flat, uniformTypeIdentifier: "com.adobe.pdf")
            attachment.name = "Flattened page \(i + 1).pdf"
            attachment.lifetime = .keepAlways
            add(attachment)
            let result = try XCTUnwrap(PDFDocument(data: flat))
            XCTAssertEqual(result.pageCount, 1)
            let output = try XCTUnwrap(result.page(at: 0))
            XCTAssertTrue(output.annotations.isEmpty)
            XCTAssertEqual(output.bounds(for: .mediaBox), bounds)
            let pdf = try XCTUnwrap(output.pageRef)
            let context = try XCTUnwrap(CGContext(data: nil, width: 9, height: 9, bitsPerComponent: 8,
                bytesPerRow: 36, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
            context.translateBy(x: 4.5 - target.x, y: 4.5 - target.y)
            context.drawPDFPage(pdf)
            let pixels = try XCTUnwrap(context.data?.assumingMemoryBound(to: UInt8.self))
            let reds = (0..<81).filter { pixels[4 * $0] > 160 && pixels[4 * $0 + 1] < 90 }
            XCTAssertGreaterThan(reds.count, 10, "Flattened ink displaced on page \(i + 1)")
        }
        XCTAssertTrue(reader.goToPage(1))
        try await Task.sleep(for: .milliseconds(400))
        XCTAssertEqual(ink.currentCanvas?.drawing.strokes.count, 1)
        XCTAssertEqual(try Data(contentsOf: url), original)
    }

    func testLongScoreReleasesOffscreenCanvases() async throws {
        let url = try ScoreMarkupSample.make(pageCount: 48)
        defer { try? FileManager.default.removeItem(at: url) }
        let ink = ScoreMarkupOverlay(), reader = PDFScoreController()
        let window = try host(url, reader: reader, ink: ink)
        defer { window.isHidden = true }
        try await Task.sleep(for: .milliseconds(400))
        let canvases = NSHashTable<UIView>.weakObjects()
        ink.editing = true
        var peak = 0
        for page in 1...48 {
            XCTAssertTrue(reader.goToPage(page))
            try await Task.sleep(for: .milliseconds(120))
            let canvas = try XCTUnwrap(ink.currentCanvas, "Missing overlay on page \(page)")
            canvases.add(canvas)
            if page % 8 == 0 { canvas.drawing = stroke(at: CGPoint(x: 150, y: 150)) }
            peak = max(peak, canvases.allObjects.count)
        }
        ink.snapshot()
        print("Live visited canvases peaked at \(peak) across 48 pages, \(canvases.allObjects.count) remain")
        XCTAssertLessThan(peak, 12)
        XCTAssertEqual(ink.pages.keys.sorted(), [7, 15, 23, 31, 39, 47])
    }
}
#endif
