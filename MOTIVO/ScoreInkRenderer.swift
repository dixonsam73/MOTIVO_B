#if DEBUG
import PDFKit
import PencilKit

enum ScoreInkRenderer {
    /// Give each page its own displayed paper size. PDFKit draws the score
    /// and any visible source annotations with the crop and rotation already
    /// applied. Only the separate PencilKit drawing needs that transform.
    @discardableResult
    static func writePage(_ page: PDFPage, drawing: PKDrawing?, to context: CGContext) throws -> Bool {
        guard let original = page.pageRef else { throw CocoaError(.fileReadCorruptFile) }
        let crop = original.getBoxRect(.cropBox)
        guard !crop.isEmpty, crop.width.isFinite, crop.height.isFinite else { throw CocoaError(.fileReadCorruptFile) }
        let sideways = original.rotationAngle % 180 != 0
        var bounds = CGRect(origin: .zero, size: sideways ? CGSize(width: crop.height, height: crop.width) : crop.size)
        context.beginPage(mediaBox: &bounds)
        defer { context.endPage() }
        context.saveGState()
        page.draw(with: .cropBox, to: context)
        context.restoreGState()
        guard let drawing, !drawing.strokes.isEmpty,
              drawing.bounds.intersects(CGRect(origin: .zero, size: crop.size)) else { return false }
        context.concatenate(original.getDrawingTransform(.cropBox, rect: bounds, rotate: 0, preserveAspectRatio: true))
        try draw(drawing, on: original, in: context, scale: 4)
        return true
    }

    /// The context is in original PDF page space. PencilKit starts at the
    /// top left of the crop box, including on a rotated page.
    static func draw(_ drawing: PKDrawing, on page: CGPDFPage, in context: CGContext, scale: CGFloat) throws {
        let crop = page.getBoxRect(.cropBox)
        guard let (ink, area) = try render(drawing, size: crop.size, scale: scale) else { return }
        context.draw(ink, in: CGRect(x: crop.minX + area.minX, y: crop.maxY - area.maxY,
                                     width: area.width, height: area.height))
    }

    /// Keep only the marked area. PDFKit rotates its overlay with the page.
    static func render(_ drawing: PKDrawing, size: CGSize, scale: CGFloat) throws -> (CGImage, CGRect)? {
        // PKDrawing.draw(in:frame:from:) trapped on the 26.4 simulator.
        let area = drawing.bounds.integral.intersection(CGRect(origin: .zero, size: size))
        guard !area.isEmpty, scale.isFinite, scale > 0 else { return nil }
        let bounded = min(scale, 4096 / max(area.width, area.height))
        var ink: CGImage?
        UITraitCollection(userInterfaceStyle: .light).performAsCurrent {
            ink = drawing.image(from: area, scale: bounded).cgImage
        }
        guard let ink else { throw CocoaError(.fileWriteUnknown) }
        return (ink, area)
    }
}
#endif
