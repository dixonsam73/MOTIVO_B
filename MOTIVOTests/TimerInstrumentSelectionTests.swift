import XCTest
@testable import Etudes

/// C-210: returning to the app put the default instrument back and cleared
/// the list in hand.
final class TimerInstrumentSelectionTests: XCTestCase {
    private let cello = TimerInstrumentSelection.Candidate(id: UUID(), name: "Cello")
    private let piano = TimerInstrumentSelection.Candidate(id: UUID(), name: "Piano")

    func testTheSessionsPickBeatsTheDefaultInstrument() {
        let idx = TimerInstrumentSelection.index(
            in: [cello, piano], pickedID: piano.id, primaryName: "Cello", currentID: nil)
        XCTAssertEqual(idx, 1)
    }

    func testWithNoPickTheDefaultInstrumentIsUsed() {
        let idx = TimerInstrumentSelection.index(
            in: [piano, cello], pickedID: nil, primaryName: " cello ", currentID: piano.id)
        XCTAssertEqual(idx, 1)
    }

    func testAPickThatNoLongerExistsFallsBackToTheDefault() {
        let idx = TimerInstrumentSelection.index(
            in: [cello, piano], pickedID: UUID(), primaryName: "Piano", currentID: nil)
        XCTAssertEqual(idx, 1)
    }

    func testWithNoDefaultTheCurrentSelectionIsKeptThenTheFirst() {
        XCTAssertEqual(TimerInstrumentSelection.index(
            in: [cello, piano], pickedID: nil, primaryName: nil, currentID: piano.id), 1)
        XCTAssertEqual(TimerInstrumentSelection.index(
            in: [cello, piano], pickedID: nil, primaryName: "Oboe", currentID: nil), 0)
        XCTAssertNil(TimerInstrumentSelection.index(
            in: [], pickedID: piano.id, primaryName: "Cello", currentID: nil))
    }

    func testThePickIsRememberedUntilForgotten() throws {
        let suite = "TimerInstrumentSelectionTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        XCTAssertNil(TimerInstrumentSelection.pickedID(in: defaults))
        let id = UUID()
        TimerInstrumentSelection.rememberPick(id, in: defaults)
        XCTAssertEqual(TimerInstrumentSelection.pickedID(in: defaults), id)
        TimerInstrumentSelection.forgetPick(in: defaults)
        XCTAssertNil(TimerInstrumentSelection.pickedID(in: defaults))
    }

    func testOnlyAnUntouchedTemplateMayBeSwapped() {
        let a = UUID(), b = UUID()
        let auto = [a: "Scales", b: "Bach"]
        XCTAssertTrue(TimerInstrumentSelection.listIsUntouchedTemplate(
            lines: [(a, "Scales", false), (b, "Bach", false)], autoTexts: auto))
        XCTAssertFalse(TimerInstrumentSelection.listIsUntouchedTemplate(
            lines: [(a, "Scales", true), (b, "Bach", false)], autoTexts: auto), "a ticked line")
        XCTAssertFalse(TimerInstrumentSelection.listIsUntouchedTemplate(
            lines: [(a, "Scales in thirds", false)], autoTexts: auto), "an edited line")
        XCTAssertFalse(TimerInstrumentSelection.listIsUntouchedTemplate(
            lines: [(a, "Scales", false), (UUID(), "Bar 12", false)], autoTexts: auto), "a typed line")
    }

    /// The Timer restores its selection on every return to the app. The list
    /// may only be cleared where the person chooses an instrument, never in
    /// the observers that also fire on a restore.
    func testRestoringASelectionDoesNotClearTheList() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let source = try String(contentsOf: root.appendingPathComponent("MOTIVO/PracticeTimerView.swift"), encoding: .utf8)
        for observer in [".onChange(of: instrumentIndex)", ".onChange(of: activityChoice)", ".onChange(of: activity)"] {
            let start = try XCTUnwrap(source.range(of: observer + " {"), observer)
            let body = source[start.upperBound...].prefix(900)
            let end = try XCTUnwrap(body.range(of: "\n        }\n"), observer)
            XCTAssertFalse(body[..<end.lowerBound].contains("taskLines.removeAll()"), observer)
        }
    }
}
