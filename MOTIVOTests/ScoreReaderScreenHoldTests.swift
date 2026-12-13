//
//  ScoreReaderScreenHoldTests.swift
//  MOTIVOTests
//
//  C-235. An open score keeps the screen on; closing it gives Auto-Lock
//  back without touching a recorder's hold.
//

import XCTest
@testable import Etudes

@MainActor
final class ScoreReaderScreenHoldTests: XCTestCase {

    override func setUp() async throws { RecordingIdleTimerGuard.resetForTesting() }
    override func tearDown() async throws { RecordingIdleTimerGuard.resetForTesting() }

    func testHoldsOnlyWhileAScoreIsShowingInTheForeground() {
        XCTAssertTrue(ScoreReaderScreenHold.shouldHold(showingScore: true, appActive: true))
        XCTAssertFalse(ScoreReaderScreenHold.shouldHold(showingScore: true, appActive: false))
        XCTAssertFalse(ScoreReaderScreenHold.shouldHold(showingScore: false, appActive: true))
        XCTAssertFalse(ScoreReaderScreenHold.shouldHold(showingScore: false, appActive: false))
    }

    func testClosingAScoreGivesAutoLockBack() {
        RecordingIdleTimerGuard.hold(ScoreReaderScreenHold.homeOwner)
        XCTAssertFalse(RecordingIdleTimerGuard.holders.isEmpty)
        RecordingIdleTimerGuard.release(ScoreReaderScreenHold.homeOwner)
        XCTAssertTrue(RecordingIdleTimerGuard.holders.isEmpty)
    }

    func testClosingAScoreLeavesARecordingProtected() {
        for recorder in ["audio-recorder", "video-recorder"] {
            RecordingIdleTimerGuard.hold(recorder)
            for owner in [ScoreReaderScreenHold.homeOwner, ScoreReaderScreenHold.attachmentOwner] {
                RecordingIdleTimerGuard.hold(owner)
                RecordingIdleTimerGuard.release(owner)
                XCTAssertEqual(RecordingIdleTimerGuard.holders, [recorder])
            }
            RecordingIdleTimerGuard.release(recorder)
        }
        XCTAssertTrue(RecordingIdleTimerGuard.holders.isEmpty)
    }

    func testStoppingARecordingLeavesAnOpenScoreHeld() {
        RecordingIdleTimerGuard.hold(ScoreReaderScreenHold.homeOwner)
        RecordingIdleTimerGuard.hold("audio-recorder")
        RecordingIdleTimerGuard.release("audio-recorder")
        XCTAssertEqual(RecordingIdleTimerGuard.holders, [ScoreReaderScreenHold.homeOwner])
    }

    func testOwnersDifferFromTheRecordersAndEachOther() {
        let names = [ScoreReaderScreenHold.homeOwner, ScoreReaderScreenHold.attachmentOwner, "audio-recorder", "video-recorder"]
        XCTAssertEqual(Set(names).count, names.count)
    }

    // MARK: - Wiring

    private func source(_ name: String) -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        return (try? String(contentsOf: root.appendingPathComponent("MOTIVO/\(name)"), encoding: .utf8)) ?? ""
    }

    func testBothReadersHoldAndNothingElseDoes() {
        XCTAssertTrue(source("PracticeTimerView.swift").contains(".keepsScreenOnForScore(owner: ScoreReaderScreenHold.homeOwner)"))
        XCTAssertTrue(source("AttachmentViewerView.swift")
            .contains(".keepsScreenOnForScore(currentAttachmentKind == .pdf, owner: ScoreReaderScreenHold.attachmentOwner)"))
        let modifier = source("ScoreReaderScreenHold.swift")
        XCTAssertTrue(modifier.contains(".onDisappear { RecordingIdleTimerGuard.release(owner) }"))
        XCTAssertTrue(modifier.contains("scenePhase == .active"))
        XCTAssertFalse(modifier.contains("AppStorage"), "no setting")
    }
}
