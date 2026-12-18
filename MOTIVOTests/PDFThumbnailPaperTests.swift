import XCTest
import UIKit
@testable import Etudes

/// C-286: a score whose pages carry no background of their own must still
/// be shown on white paper, whatever appearance the drawing thread resolves.
final class PDFThumbnailPaperTests: XCTestCase {
    /// One page with nothing behind a single small black mark.
    private func transparentPage() -> Data {
        UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 200, height: 200)).pdfData { context in
            context.beginPage()
            UIColor.black.setFill()
            context.fill(CGRect(x: 90, y: 90, width: 20, height: 20))
        }
    }

    private func pixel(_ image: UIImage, x: Int, y: Int) throws -> [UInt8] {
        let source = try XCTUnwrap(image.cgImage)
        var bytes = [UInt8](repeating: 0, count: 4)
        let context = try XCTUnwrap(CGContext(data: &bytes, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                                              space: CGColorSpaceCreateDeviceRGB(),
                                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.draw(source, in: CGRect(x: -x, y: y - source.height + 1, width: source.width, height: source.height))
        return bytes
    }

    func testTransparentPageIsDrawnOnWhitePaperInDarkAppearance() throws {
        var image: UIImage?
        UITraitCollection(userInterfaceStyle: .dark).performAsCurrent {
            image = AttachmentStore.generatePDFThumbnail(data: transparentPage(), cacheKey: UUID().uuidString,
                                                         size: CGSize(width: 100, height: 100))
        }
        let thumbnail = try XCTUnwrap(image)
        let corner = try pixel(thumbnail, x: 4, y: 4)
        XCTAssertEqual(corner, [255, 255, 255, 255])
        let source = try XCTUnwrap(thumbnail.cgImage)
        let centre = try pixel(thumbnail, x: source.width / 2, y: source.height / 2)
        XCTAssertLessThan(centre[0], 40)
    }
}
