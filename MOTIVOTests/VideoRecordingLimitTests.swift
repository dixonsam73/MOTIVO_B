//
//  VideoRecordingLimitTests.swift
//  MOTIVOTests
//
//  C-231: a video take that reaches 15 minutes stops and says why.
//
//  **NOT OBSERVED:** no 15-minute take was recorded, on a simulator or a
//  device. These test the limit, the rule for the notice, and (by source)
//  that the recorder's timer uses them. The stop itself is the ordinary
//  Stop path, which is what keeps the take.
//

import XCTest
@testable import Etudes

final class VideoRecordingLimitTests: XCTestCase {

    func testTheLimitIsStillFifteenMinutes() {
        XCTAssertEqual(VideoRecordingLimit.seconds, 900)
        XCTAssertFalse(VideoRecordingLimit.reached(899.9))
        XCTAssertTrue(VideoRecordingLimit.reached(900))
    }

    func testNoticeWhenTheLimitStoppedAKeptTake() {
        XCTAssertEqual(
            VideoRecordingLimit.notice(stoppedAtLimit: true, takeReadyToSave: true, faultMessage: nil),
            VideoRecordingLimit.message)
    }

    func testNoNoticeForAnOrdinaryStop() {
        XCTAssertNil(VideoRecordingLimit.notice(stoppedAtLimit: false, takeReadyToSave: true, faultMessage: nil))
    }

    /// It must not say the take is ready when it is not.
    func testNoNoticeWhenTheTakeWasNotKept() {
        XCTAssertNil(VideoRecordingLimit.notice(stoppedAtLimit: true, takeReadyToSave: false, faultMessage: nil))
    }

    func testAFaultMessageIsNotReplaced() {
        XCTAssertNil(VideoRecordingLimit.notice(stoppedAtLimit: true, takeReadyToSave: true, faultMessage: "audio"))
    }

    func testTheRecorderUsesTheLimitAndTheNotice() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let source = try String(contentsOf: root.appendingPathComponent("MOTIVO/VideoRecorderView.swift"), encoding: .utf8)
        XCTAssertTrue(source.contains("if VideoRecordingLimit.reached(elapsedRecordingTime) {"))
        XCTAssertTrue(source.contains("takeReadyToSave: succeeded && self.isReadyToSave"))
        XCTAssertFalse(source.contains("elapsedRecordingTime >= 15 * 60"))
    }
}
