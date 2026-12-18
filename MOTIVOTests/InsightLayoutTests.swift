import XCTest
import SwiftUI
@testable import Etudes

@MainActor
final class InsightLayoutTests: XCTestCase {
    func testPhoneAndPadUseTheAvailableWidth() {
        let phone = InsightLayout(width: 402, regular: false, type: .large)
        XCTAssertEqual(phone.contentWidth, 370)
        XCTAssertFalse(phone.twoColumns)
        XCTAssertEqual(phone.chartColumns, 1)

        let portrait = InsightLayout(width: 834, regular: true, type: .large)
        XCTAssertTrue(portrait.twoColumns)
        XCTAssertEqual(portrait.chartColumns, 2)
        let landscape = InsightLayout(width: 1210, regular: true, type: .large)
        XCTAssertTrue(landscape.twoColumns)
        XCTAssertEqual(landscape.contentWidth, 1086)
        XCTAssertEqual(landscape.chartColumns, 3)
    }

    func testSparsePadKeepsAllCardsInTheOverviewColumn() {
        for width in [CGFloat(834), 1210] {
            let layout = InsightLayout(width: width, regular: true, type: .large, canSplit: false)
            XCTAssertFalse(layout.twoColumns)
            XCTAssertEqual(layout.contentWidth, 616)
            for count in 1...3 {
                XCTAssertEqual(layout.columns(forChartCount: count), 1)
            }
        }
    }

    func testSingleCardUnderSplitOverviewKeepsOneColumnWidth() {
        let layout = InsightLayout(width: 1210, regular: true, type: .large)
        XCTAssertEqual(layout.columns(forChartCount: 1), 2)
        XCTAssertEqual(layout.columns(forChartCount: 2), 2)
        XCTAssertEqual(layout.columns(forChartCount: 3), 3)
    }

    func testSmallWindowsAndAccessibilitySizesStack() {
        for layout in [InsightLayout(width: 590, regular: true, type: .large),
                       InsightLayout(width: 1210, regular: true, type: .accessibility2)] {
            XCTAssertFalse(layout.twoColumns)
            XCTAssertEqual(layout.chartColumns, 1)
        }
    }

    func testMoreFrequentPracticeKeepsTheRingsCloserThroughoutTheReveal() {
        for progress in [CGFloat(0), 0.5, 1] {
            let frame = PracticeGraphicGeometry(progress: progress)
            let rhythms: [ReturnPatternInsight] = [.everyDay, .every1to2Days, .every2to3Days, .everyFewDays]
            let widths = rhythms.map { rhythm in
                let x = frame.ringCentres(rhythm)
                return x[3] - x[0]
            }
            XCTAssertTrue(zip(widths, widths.dropFirst()).allSatisfy { $0 < $1 })
        }
        XCTAssertEqual(PracticeGraphicGeometry(progress: 1).ringCentres(.varies), [8, 25, 72, 100])
    }

    func testPracticeWindowMarkerFollowsTheArcOnlyForADominantPeriod() throws {
        for progress in [CGFloat(0), 0.5, 1] {
            let frame = PracticeGraphicGeometry(progress: progress)
            let morning = try XCTUnwrap(frame.marker(.mornings))
            let evening = try XCTUnwrap(frame.marker(.evenings))
            XCTAssertEqual(morning.x, 23.18, accuracy: 0.001)
            XCTAssertEqual(morning.x + evening.x, 108, accuracy: 0.001)
            XCTAssertEqual(morning.y, evening.y, accuracy: 0.001)
            XCTAssertEqual(frame.marker(.afternoons), CGPoint(x: 54, y: 24 - 8 * progress))
            XCTAssertNil(frame.marker(.spreadThroughDay))
            XCTAssertNil(frame.marker(.insufficientData))
        }
    }

    func testShapeShowsItsRelativeLengthsFromTheFirstFrame() {
        let start = PracticeGraphicGeometry(progress: 0)
        let end = PracticeGraphicGeometry(progress: 1)
        let final = end.barHalfHeights(.wideRanging)
        XCTAssertEqual(Set(final).count, 4)
        XCTAssertEqual(Set(end.barHalfHeights(.consistent)).count, 1)
        for (initial, target) in zip(start.barHalfHeights(.wideRanging), final) {
            XCTAssertEqual(initial, 0.6 * target, accuracy: 0.001)
        }
    }

    func testRowBarsMatchTheSegmentsEvenWhenRoundedPercentagesTie() {
        let scale = InsightTimeScale([195, 194, 102, 102, 89, 75, 75, 60, 51, 44, 51].map {
            InsightTimeSlice(name: "\($0)", seconds: $0)
        })
        XCTAssertEqual(scale.percentage(195), "19%")
        XCTAssertEqual(scale.percentage(194), "19%")
        for time in [195, 194, 51] {
            XCTAssertEqual(scale.rowWidth(time, available: 334, limit: 64), 334 * scale.fraction(time), accuracy: 0.001)
        }
    }

    func testDominantInstrumentScalesAllRowBarsTogether() {
        let scale = InsightTimeScale([InsightTimeSlice(name: "Bass Guitar", seconds: 880),
                                      InsightTimeSlice(name: "Double Bass", seconds: 110),
                                      InsightTimeSlice(name: "Other", seconds: 10, isRemainder: true)])
        XCTAssertEqual(scale.fraction(880), 0.88, accuracy: 0.001)
        XCTAssertEqual(scale.rowWidth(880, available: 334, limit: 64), 64, accuracy: 0.001)
        XCTAssertEqual(scale.rowWidth(110, available: 334, limit: 64), 8, accuracy: 0.001)
        XCTAssertEqual(scale.rowWidth(10, available: 334, limit: 64), 1)
    }

    func testShortActivityAndNoTimeAreDistinct() {
        let scale = InsightTimeScale([InsightTimeSlice(name: "Practice", seconds: 6000),
                                      InsightTimeSlice(name: "Writing", seconds: 12)])
        XCTAssertEqual(scale.percentage(12), "<1%")
        XCTAssertEqual(scale.rowWidth(12, available: 334, limit: 64), 1)

        let empty = InsightTimeScale([])
        XCTAssertEqual(empty.fraction(0), 0)
        XCTAssertEqual(empty.percentage(0), "0%")
        XCTAssertEqual(empty.rowWidth(0, available: 334, limit: 64), 0)
    }
}
