#if DEBUG && !SYNCTEST
import XCTest
@testable import Etudes

final class MusicArtworkTests: XCTestCase {
    func testRulerOpensOnPlayheadAndCyclesWithoutMovingTheLoop() {
        var window = AudioWindow()
        window.focusSong(at: 98.6, duration: 562, loop: nil)
        XCTAssertEqual(window.detail, 89...109)
        let phrase = 98.6..<102.1
        for expected in [95.0...105.0, 70...130, 90...110] {
            window.focusSong(at: 99, duration: 562, loop: phrase, span: window.nextSongSpan(duration: 562))
            XCTAssertEqual(window.detail, expected)
        }
    }

    func testRulerClampsAndFollowsThePlayheadInALongPassage() {
        var window = AudioWindow()
        window.focusSong(at: 0, duration: 180, loop: nil)
        XCTAssertEqual(window.detail, 0...20)
        window.focusSong(at: 15, duration: 180, loop: 15..<102)
        XCTAssertEqual(window.detail, 5...25)
        window.follow(26, duration: 180)
        XCTAssertEqual(window.detail, 16...36)
        window.focusSong(at: 179, duration: 180, loop: nil)
        XCTAssertEqual(window.detail, 160...180)
    }

    func testShortSongUsesOnlyAvailableZoomLevels() {
        var window = AudioWindow()
        window.focusSong(at: 5, duration: 14, loop: nil)
        XCTAssertNil(window.detail)
        window.focusSong(at: 5, duration: 14, loop: nil, span: window.nextSongSpan(duration: 14))
        XCTAssertEqual(window.detail, 0...10)
        window.focusSong(at: 5, duration: 14, loop: nil, span: window.nextSongSpan(duration: 14))
        XCTAssertEqual(window.visible(14), 0...14)
        window.focusSong(at: 1, duration: 6, loop: nil)
        XCTAssertEqual(window.visible(6), 0...6)
    }

    func testTenthsDoNotShowTheNextBeatEarly() {
        XCTAssertEqual(AudioWindow.practiceTime(98.6), "01:38.6")
        XCTAssertEqual(AudioWindow.practiceTime(59.99), "00:59.9")
        XCTAssertEqual(AudioWindow.practiceTime(60), "01:00.0")
        XCTAssertEqual(AudioWindow.practiceTime(3601.25), "1:00:01.2")
    }
}
#endif
