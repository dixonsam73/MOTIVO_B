#if DEBUG && !SYNCTEST
import XCTest
@testable import Etudes

@MainActor
final class MusicArtworkTests: XCTestCase {
    func testDoubleTapFramesThePassageAndReturnsToTheWholeSong() throws {
        var timeline = MusicTimeline()
        timeline.open(at: 306.25, duration: 547)
        XCTAssertEqual(timeline.window.detail, 301.25...311.25)
        let loop = 305.6..<307.3
        timeline.toggleZoom(at: 306, loop: loop, duration: 547)
        XCTAssertNil(timeline.window.detail)
        timeline.focus(loop, duration: 547)
        XCTAssertNil(timeline.window.detail, "Resuming shouldn't undo whole-song zoom")
        timeline.toggleZoom(at: 400, loop: loop, duration: 547)
        let detail = try XCTUnwrap(timeline.window.detail)
        XCTAssertEqual(detail.lowerBound, 305.45, accuracy: 0.0001)
        XCTAssertEqual(detail.upperBound, 307.45, accuracy: 0.0001)
        timeline.toggleZoom(at: 306, loop: loop, duration: 547)
        XCTAssertNil(timeline.window.detail)
        timeline.toggleZoom(at: 5, loop: 50..<67, duration: 547)
        XCTAssertEqual(timeline.window.detail, 48.5...68.5)
    }

    func testZoomClampsToSongEndsAndKeepsShortSongsOnScreen() {
        var timeline = MusicTimeline()
        timeline.toggleZoom(at: 0, loop: nil, duration: 180)
        XCTAssertEqual(timeline.window.detail, 0...10)
        timeline.focus(15..<102, duration: 180)
        XCTAssertEqual(timeline.window.detail, 10...20)
        timeline.follow(from: 20, to: 21, duration: 180)
        XCTAssertEqual(timeline.window.detail, 16...26)
        timeline.open(at: 179, duration: 180)
        XCTAssertEqual(timeline.window.detail, 170...180)
        timeline.open(at: 1, duration: 6)
        XCTAssertNil(timeline.window.detail)
        timeline.toggleZoom(at: 1, loop: 0..<0.5, duration: 6)
        XCTAssertEqual(timeline.window.detail, 0...2)
        timeline.open(at: 1, duration: 1.5)
        XCTAssertNil(timeline.window.detail)
        timeline.toggleZoom(at: 0, loop: 0..<1, duration: 1.5)
        XCTAssertNil(timeline.window.detail)
    }

    func testPinchAndPanKeepTimeUnderMidpointAndIgnoreTheLastFinger() {
        var timeline = MusicTimeline()
        let passage = AudioPassage(isOpen: true)
        timeline.open(at: 25, duration: 100)
        func move(_ x: CGFloat, _ other: CGFloat?) {
            timeline.move(CGPoint(x: x, y: 48), second: other.map { CGPoint(x: $0, y: 48) },
                          width: 200, duration: 100, passage: passage)
        }
        move(25, 75) // Time at the midpoint is 22.5 s.
        move(50, 150)
        XCTAssertEqual(timeline.window.detail, 20...25)
        move(75, 175)
        XCTAssertEqual(timeline.window.detail, 19.375...24.375)
        move(0, 300)
        XCTAssertEqual(timeline.window.detail, 21...23)
        timeline.follow(from: 22, to: 24, duration: 100)
        move(140, nil)
        XCTAssertNil(timeline.finish())
        XCTAssertTrue(timeline.consumedTap)
        XCTAssertEqual(timeline.window.detail, 21...23)
        timeline.follow(from: 25, to: 26, duration: 100)
        XCTAssertEqual(timeline.window.detail, 21...23, "Don't chase playback after inspecting a different passage")
        move(0, 300)
        move(10, 15)
        XCTAssertNil(timeline.window.detail)
        XCTAssertNil(timeline.finish())
        XCTAssertEqual(AudioWindow.minimumSpan, 10, "The recording player keeps its existing limit")
    }

    func testAnExplicitJumpCanRevealPlaybackAfterPanningAway() {
        var timeline = MusicTimeline()
        timeline.open(at: 90, duration: 100)
        timeline.follow(from: 21, to: 22, duration: 100)
        XCTAssertEqual(timeline.window.detail, 85...95)
        timeline.follow(to: 32, duration: 100)
        XCTAssertEqual(timeline.window.detail, 27...37)
    }

    func testPinchCancelsASeekOrMarkerPreviewWithoutCommittingEither() {
        var timeline = MusicTimeline()
        var passage = AudioPassage(isOpen: true)
        passage.move(.a, to: 22, duration: 100)
        passage.move(.b, to: 28, duration: 100)
        timeline.open(at: 25, duration: 100)
        for y in [CGFloat(22), 48] {
            timeline.move(CGPoint(x: 40, y: y), second: nil, width: 200, duration: 100, passage: passage)
            timeline.move(CGPoint(x: 60, y: y), second: nil, width: 200, duration: 100, passage: passage)
            XCTAssertEqual(timeline.edit?.time, 23)
            XCTAssertEqual(timeline.preview(passage, duration: 100).a, y == 22 ? 23 : 22)
            timeline.move(CGPoint(x: 60, y: y), second: CGPoint(x: 120, y: y),
                          width: 200, duration: 100, passage: passage)
            XCTAssertEqual(timeline.preview(passage, duration: 100), passage)
            XCTAssertNil(timeline.finish())
        }
    }

    func testCloseHandlesAreDistinctAndDragRelativeToTheirOriginalTimes() throws {
        var passage = AudioPassage(isOpen: true)
        passage.move(.a, to: 0, duration: 100)
        passage.move(.b, to: 1, duration: 100)
        let scale = MusicTimeline.Scale(visible: 0...100, width: 200)
        XCTAssertEqual(scale.handle(.a, in: passage), 0)
        XCTAssertEqual(scale.handle(.b, in: passage), 44)
        var timeline = MusicTimeline()
        timeline.move(CGPoint(x: 44, y: 22), second: nil, width: 200, duration: 100, passage: passage)
        timeline.move(CGPoint(x: 54, y: 22), second: nil, width: 200, duration: 100, passage: passage)
        let edit = try XCTUnwrap(timeline.finish())
        XCTAssertEqual(edit.point, .b)
        XCTAssertEqual(edit.time, 6)
        XCTAssertNil(timeline.finish())
    }

    func testRulerDivisionsStayReadableAtDifferentScales() {
        for span in [2.0, 4, 10, 37.9, 200, 3000, 20000] {
            for width in [CGFloat(280), 346, 742] {
                let scale = MusicTimeline.Scale(visible: 0...span, width: width)
                let steps = scale.divisions(editing: true)
                XCTAssertGreaterThanOrEqual(scale.x(Double(steps.major) / 10), 32.99)
                XCTAssertTrue(steps.major.isMultiple(of: steps.half))
                XCTAssertTrue(steps.half.isMultiple(of: steps.minor))
                XCTAssertEqual(scale.divisions(editing: false).minor, steps.half)
            }
        }
    }

    func testPortraitAndLandscapeKeepTheWheelClearOfThePointsAndTransport() {
        for size in [CGSize(width: 320, height: 500), CGSize(width: 375, height: 597),
                     CGSize(width: 402, height: 724), CGSize(width: 667, height: 375),
                     CGSize(width: 874, height: 381)] {
            let both = MusicLayout(size: size, loop: true, wheel: true)
            let wheelHalf: CGFloat = both.landscape ? 34.5 : 88
            XCTAssertGreaterThanOrEqual(both.points - both.bar, both.landscape ? 35 : 70)
            XCTAssertGreaterThanOrEqual(both.wheelCentre - wheelHalf, both.points + 22)
            XCTAssertLessThanOrEqual(both.wheelCentre + wheelHalf, both.deck - (both.landscape ? 27 : 31.5))
            for loop in [false, true] {
                for wheel in [false, true] {
                    let layout = MusicLayout(size: size, loop: loop, wheel: wheel)
                    XCTAssertEqual(layout.deck, both.deck)
                    if loop && !layout.landscape {
                        XCTAssertGreaterThanOrEqual(layout.bar - layout.clock, 60)
                    }
                    if !loop && wheel {
                        XCTAssertGreaterThan(layout.wheelCentre - wheelHalf, layout.bar + 31)
                    }
                }
            }
        }
    }

    func testTenthsDoNotShowTheNextBeatEarly() {
        XCTAssertEqual(AudioWindow.practiceTime(98.6), "01:38.6")
        XCTAssertEqual(AudioWindow.practiceTime(59.99), "00:59.9")
        XCTAssertEqual(AudioWindow.practiceTime(60), "01:00.0")
        XCTAssertEqual(AudioWindow.practiceTime(3601.25), "1:00:01.2")
    }
}
#endif
