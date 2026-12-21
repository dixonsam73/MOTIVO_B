#if DEBUG && !SYNCTEST
import PencilKit

enum ScoreInkRenderer {
    /// The context is in original PDF page space. PencilKit starts at the
    /// top left of the crop box, including on a rotated page.
    static func draw(_ drawing: PKDrawing, on page: CGPDFPage, in context: CGContext, scale: CGFloat) throws {
        // PKDrawing.draw(in:frame:from:) trapped on the 26.4 simulator.
        let crop = page.getBoxRect(.cropBox)
        let area = drawing.bounds.integral.intersection(CGRect(origin: .zero, size: crop.size))
        guard !area.isEmpty, scale.isFinite, scale > 0 else { return }
        let bounded = min(scale, 4096 / max(area.width, area.height))
        var ink: CGImage?
        UITraitCollection(userInterfaceStyle: .light).performAsCurrent {
            ink = drawing.image(from: area, scale: bounded).cgImage
        }
        guard let ink else { throw CocoaError(.fileWriteUnknown) }
        context.draw(ink, in: CGRect(x: crop.minX + area.minX, y: crop.maxY - area.maxY,
                                     width: area.width, height: area.height))
    }
}
#endif
