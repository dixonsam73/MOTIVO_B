//
//  LongPressHintTests.swift
//  MOTIVOTests
//
//  The three "Touch and hold" hints (Drone, Metronome, beat grouping): once
//  per visit, again on a later visit until the long press has been used,
//  about six seconds each, and the old "seen" flags prove nothing.
//  Not seen here: the hint on a screen.
//

import XCTest
@testable import Etudes

final class LongPressHintTests: XCTestCase {

    private var defaults: UserDefaults!
    private var suite: String!

    override func setUp() {
        suite = "LongPressHintTests-\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suite)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suite)
    }

    func testShowsOncePerVisit() {
        var visit = LongPressHintVisit()
        XCTAssertTrue(visit.claim(.drone, defaults: defaults))
        XCTAssertFalse(visit.claim(.drone, defaults: defaults))
    }

    func testEachHintIsCountedSeparately() {
        var visit = LongPressHintVisit()
        XCTAssertTrue(visit.claim(.drone, defaults: defaults))
        XCTAssertTrue(visit.claim(.metronome, defaults: defaults))
        XCTAssertTrue(visit.claim(.beatGrouping, defaults: defaults))
    }

    func testShowsAgainOnALaterVisitUntilTheGestureIsUsed() {
        var visit = LongPressHintVisit()
        XCTAssertTrue(visit.claim(.metronome, defaults: defaults))
        visit.begin()
        XCTAssertTrue(visit.claim(.metronome, defaults: defaults))
        LongPressHint.metronome.markGestureUsed(in: defaults)
        visit.begin()
        XCTAssertFalse(visit.claim(.metronome, defaults: defaults))
    }

    func testUsingOneGestureLeavesTheOtherHints() {
        LongPressHint.drone.markGestureUsed(in: defaults)
        var visit = LongPressHintVisit()
        XCTAssertFalse(visit.claim(.drone, defaults: defaults))
        XCTAssertTrue(visit.claim(.metronome, defaults: defaults))
        XCTAssertTrue(visit.claim(.beatGrouping, defaults: defaults))
    }

    /// An install that only ever saw the hints still gets them.
    func testOldSeenFlagsAreNotProofOfDiscovery() {
        for key in ["ptv_hasSeenDroneLongPressHint_v1",
                    "ptv_hasSeenMetronomeLongPressHint_v1",
                    "metronome_hasSeenGroupingHint_v1"] {
            defaults.set(true, forKey: key)
        }
        var visit = LongPressHintVisit()
        for hint in LongPressHint.allCases {
            XCTAssertTrue(visit.claim(hint, defaults: defaults), "\(hint)")
        }
    }

    func testStaysAboutSixSeconds() {
        XCTAssertEqual(LongPressHint.visibleSeconds, 6)
    }

    /// The old flags are gone from the app, and nothing ties a hint to
    /// Show Tool Labels.
    func testSourceUsesOnlyTheNewRule() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        for file in ["PracticeTimerView.swift", "MetronomeControlStripCard.swift"] {
            let source = try String(contentsOf: root.appendingPathComponent("MOTIVO/\(file)"), encoding: .utf8)
            XCTAssertFalse(source.contains("hasSeenDroneLongPressHint"), file)
            XCTAssertFalse(source.contains("hasSeenMetronomeLongPressHint"), file)
            XCTAssertFalse(source.contains("hasSeenGroupingHint"), file)
        }
        let rule = try String(contentsOf: root.appendingPathComponent("MOTIVO/LongPressHint.swift"), encoding: .utf8)
        XCTAssertFalse(rule.contains("appSettings_showToolLabels"))
    }
}
