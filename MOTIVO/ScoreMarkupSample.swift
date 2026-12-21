#if DEBUG && !SYNCTEST
import PDFKit
import PencilKit

enum ScoreMarkupSample {
    /// Same music at every orientation so a displaced fingering is easy to spot.
    /// The extra pages in the stress test are raster scores, like scans.
    static func make(pageCount: Int = 5) throws -> URL {
        let size = ManuscriptPaper.pageSize
        let upright = CGRect(origin: .zero, size: size)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2
        format.opaque = true
        let scan = UIGraphicsImageRenderer(size: size, format: format).image { music($0.cgContext) }
        let rotations = [0, 0, 90, 180, 270]
        let raw = UIGraphicsPDFRenderer(bounds: upright).pdfData { pdf in
            for i in 0..<pageCount {
                let angle = i < rotations.count ? rotations[i] : 0
                let sideways = angle % 180 != 0
                let bounds = sideways ? CGRect(x: 0, y: 0, width: size.height, height: size.width) : upright
                pdf.beginPage(withBounds: bounds, pageInfo: [:])
                let context = pdf.cgContext
                context.translateBy(x: bounds.midX, y: bounds.midY)
                context.rotate(by: -CGFloat(angle) * .pi / 180)
                context.translateBy(x: -upright.midX, y: -upright.midY)
                if i == 1 || i >= 5 { scan.draw(in: upright) } else { music(context) }
                let label = i == 0 ? "Printed score" : angle == 0 ? "Scanned score" : "Rotation \(angle)°"
                ("\(i + 1)     \(label)" as NSString).draw(at: CGPoint(x: 30, y: 18),
                    withAttributes: [.font: UIFont.systemFont(ofSize: 11, weight: .medium), .foregroundColor: UIColor.darkGray])
            }
        }
        guard let doc = PDFDocument(data: raw) else { throw CocoaError(.fileReadCorruptFile) }
        for i in 1..<min(pageCount, rotations.count) {
            guard let page = doc.page(at: i) else { throw CocoaError(.fileReadCorruptFile) }
            let rect = page.bounds(for: .mediaBox).insetBy(dx: 12, dy: 9).offsetBy(dx: 4, dy: -3)
            page.setBounds(rect, for: .cropBox)
            page.rotation = rotations[i]
        }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID()).pdf")
        guard doc.write(to: url) else { throw CocoaError(.fileWriteUnknown) }
        return url
    }

    private static func music(_ context: CGContext) {
        let paper = ManuscriptPaper(kind: .singleStaff, clef: .treble, barsPerRow: 4)
        ManuscriptPaperRenderer.draw(paper, in: context)
        context.setFillColor(CGColor(gray: 0.12, alpha: 1))
        let contour = [0, 1, 2, 4, 3, 1, 2, 0, 4, 5, 6, 7, 6, 4, 3, 2]
        for (row, staff) in ManuscriptPaperRenderer.staves(for: paper).enumerated() {
            for n in 0..<16 {
                let step = contour[(n + row * 3) % contour.count]
                let x = 79 + CGFloat(n) * 31.31
                let y = staff.top + 28 - CGFloat(step) * 3.5
                context.fillEllipse(in: CGRect(x: x - 4.5, y: y - 3.5, width: 9, height: 7))
                context.fill(CGRect(x: x + (step < 4 ? 3.6 : -4.5), y: step < 4 ? y - 23 : y, width: 0.9, height: 23))
            }
        }
    }

    /// Flatten just the page under test into a new in-memory PDF. No file handoff.
    static func flatten(_ page: PDFPage, strokes: Data?) throws -> Data {
        guard let original = page.pageRef else { throw CocoaError(.fileReadCorruptFile) }
        let drawing = try strokes.map { try PKDrawing(data: $0) }
        let crop = original.getBoxRect(.cropBox)
        let sideways = original.rotationAngle % 180 != 0
        var bounds = CGRect(origin: .zero, size: sideways ? CGSize(width: crop.height, height: crop.width) : crop.size)
        let output = NSMutableData()
        guard let consumer = CGDataConsumer(data: output),
              let context = CGContext(consumer: consumer, mediaBox: &bounds, nil) else { throw CocoaError(.fileWriteUnknown) }
        context.beginPDFPage(nil)
        context.concatenate(original.getDrawingTransform(.cropBox, rect: bounds, rotate: 0, preserveAspectRatio: true))
        context.drawPDFPage(original)
        if let drawing {
            // PKDrawing.draw(in:frame:from:) trapped on the 26.4 simulator.
            // Use the manuscript's light-paper rendering, bounded to the marked area.
            let area = drawing.bounds.integral.intersection(CGRect(origin: .zero, size: crop.size))
            if !area.isEmpty {
                let scale = min(4, 4096 / max(area.width, area.height))
                var ink: CGImage?
                UITraitCollection(userInterfaceStyle: .light).performAsCurrent {
                    ink = drawing.image(from: area, scale: scale).cgImage
                }
                guard let ink else { throw CocoaError(.fileWriteUnknown) }
                context.draw(ink, in: CGRect(x: crop.minX + area.minX, y: crop.maxY - area.maxY,
                                             width: area.width, height: area.height))
            }
        }
        context.endPDFPage()
        context.closePDF()
        return output as Data
    }
}
#endif
