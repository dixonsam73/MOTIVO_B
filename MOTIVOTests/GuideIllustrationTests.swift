import XCTest
import UIKit
@testable import Etudes

final class GuideIllustrationTests: XCTestCase {
    @MainActor
    func testEveryIllustrationLoadsAndHasAnAccessibleDescription() throws {
        XCTAssertEqual(GuideFigure.allCases.count, 17)
        for figure in GuideFigure.allCases {
            let image = try XCTUnwrap(UIImage(named: figure.rawValue), figure.rawValue)
            XCTAssertGreaterThan(image.size.width * image.scale, 1000, figure.rawValue)
            XCTAssertFalse(figure.description.isEmpty, figure.rawValue)
        }
    }
}
