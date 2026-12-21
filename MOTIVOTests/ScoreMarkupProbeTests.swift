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

    private func host(_ url: URL, reader: PDFScoreController, ink: ScoreMarkupOverlay) throws -> UIWindow {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: PDFScoreRepresentable(
            url: url, selectedPages: nil, controller: reader,
            pageIndex: .constant(0), pageCount: .constant(0),
            initialPage: 1, onPageChange: nil, onFailure: nil, markupTest: ink
        ))
        window.isHidden = false
        return window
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
