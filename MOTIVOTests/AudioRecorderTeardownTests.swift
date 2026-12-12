import XCTest
@testable import Etudes

/// C-216: closing the recorder with a take that was neither kept nor deleted
/// lost the take.
final class AudioRecorderTeardownTests: XCTestCase {
    private let take = URL(fileURLWithPath: "/tmp/motivo_rec_test.m4a")

    func testATakeNobodyKeptOrDeletedIsKept() {
        XCTAssertEqual(AudioRecorderTeardown.unkeptTake(recordingURL: take, fileExists: { _ in true }), take)
    }

    func testNothingIsKeptWhenThereIsNoTake() {
        XCTAssertNil(AudioRecorderTeardown.unkeptTake(recordingURL: nil, fileExists: { _ in true }))
        XCTAssertNil(AudioRecorderTeardown.unkeptTake(recordingURL: take, fileExists: { _ in false }),
                     "a take whose file is gone was deleted or already handed off")
    }

    /// Keep and Delete both clear the take before the panel goes away, so
    /// the teardown neither keeps a kept take twice nor revives a deleted one.
    func testKeepAndDeleteClearTheTakeBeforeTeardown() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let source = try String(contentsOf: root.appendingPathComponent("MOTIVO/AudioRecorderView.swift"), encoding: .utf8)

        let save = try XCTUnwrap(source.range(of: "func saveRecording() {"))
        let saveBody = source[save.upperBound...].prefix(700)
        let cleared = try XCTUnwrap(saveBody.range(of: "recordingURL = nil"))
        let handed = try XCTUnwrap(saveBody.range(of: "onSave(url)"))
        XCTAssertLessThan(cleared.lowerBound, handed.lowerBound)

        let delete = try XCTUnwrap(source.range(of: "func deleteRecording() {"))
        XCTAssertTrue(source[delete.upperBound...].prefix(300).contains("recordingURL = nil"))

        let teardown = try XCTUnwrap(source.range(of: ".onDisappear {"))
        XCTAssertTrue(source[teardown.upperBound...].prefix(900).contains("AudioRecorderTeardown.unkeptTake"))
    }
}
