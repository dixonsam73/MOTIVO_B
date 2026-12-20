import XCTest
@testable import Etudes

final class VideoRecorderPanelTests: XCTestCase {
    typealias Position = VideoRecorderPanelLayout.Position

    func testDeliberateDragsReachEveryCornerAndIgnoreMinorDrift() {
        let start = Position()
        XCTAssertEqual(start.moved(by: CGSize(width: 27, height: -27), landscape: true), start)
        let right = start.moved(by: CGSize(width: 700, height: -40), landscape: true)
        XCTAssertEqual(right, Position(atRight: true))
        let topRight = right.moved(by: CGSize(width: -4, height: -28), landscape: true)
        XCTAssertEqual(topRight, Position(atTop: true, atRight: true))
        let topLeft = topRight.moved(by: CGSize(width: -28, height: 0), landscape: true)
        XCTAssertEqual(topLeft, Position(atTop: true))
        XCTAssertEqual(topLeft.moved(by: CGSize(width: 80, height: 60), landscape: true), right)
        XCTAssertEqual(topRight.moved(by: CGSize(width: -60, height: 60), landscape: true), start)
    }

    func testPortraitOnlyChangesEdgeAndRemembersLandscapeSide() {
        let right = Position(atRight: true)
        XCTAssertEqual(right.moved(by: CGSize(width: -120, height: -10), landscape: false), right)
        let top = right.moved(by: CGSize(width: -100, height: -28), landscape: false)
        XCTAssertEqual(top, Position(atTop: true, atRight: true))
        let tall = VideoRecorderPanelLayout(space: CGSize(width: 820, height: 1100),
                                            card: CGSize(width: 396, height: 154), landscape: false)
        let upright = tall.centre(at: top, drag: CGSize(width: 200, height: 0))
        XCTAssertEqual(upright.x, 410, accuracy: 0.01)
        XCTAssertEqual(upright.y, tall.panel.height / 2, accuracy: 0.01)
        let wide = VideoRecorderPanelLayout(space: CGSize(width: 1100, height: 720),
                                            card: CGSize(width: 372, height: 120), landscape: true)
        let centre = wide.centre(at: top, drag: .zero)
        XCTAssertEqual(centre.x, wide.space.width - wide.panel.width / 2, accuracy: 0.01)
        XCTAssertEqual(centre.y, wide.panel.height / 2, accuracy: 0.01)
    }

    func testCardAndHandleStayInsideAvailableSpaceDuringDragsAndResizing() {
        // The camera row, safe areas and outer margins have already taken their space.
        for (width, height) in [(351, 590), (643, 300), (810, 1060), (1170, 730), (296, 400), (440, 150)] {
            let space = CGSize(width: width, height: height)
            let layout = VideoRecorderPanelLayout(space: space, card: CGSize(width: 396, height: 190),
                                                  landscape: width > height)
            for dx in [-1200, 0, 60, 1200] {
                for dy in [-1200, -40, 0, 1200] {
                    let point = layout.centre(at: Position(), drag: CGSize(width: dx, height: dy))
                    XCTAssertGreaterThanOrEqual(point.x - layout.panel.width / 2, -0.01)
                    XCTAssertLessThanOrEqual(point.x + layout.panel.width / 2, space.width + 0.01)
                    XCTAssertGreaterThanOrEqual(point.y - layout.panel.height / 2, -0.01)
                    XCTAssertLessThanOrEqual(point.y + layout.panel.height / 2, space.height + 0.01)
                }
            }
        }
    }
}
