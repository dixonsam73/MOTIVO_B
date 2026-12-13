import XCTest
@testable import Etudes

/// The home page as a notebook (Samuel, 2026-12-13): timing is one tool
/// among the others. Two rows of four: Timer, Audio, Photo, Video, then
/// Manuscript, List, Scores, Add entry.
final class HomeToolArrangementTests: XCTestCase {

    private func source(_ name: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent("MOTIVO/\(name)"), encoding: .utf8)
    }

    private func slice(_ text: String, from start: String, to end: String) -> String? {
        guard let a = text.range(of: start), let b = text.range(of: end, range: a.upperBound..<text.endIndex) else { return nil }
        return String(text[a.lowerBound..<b.lowerBound])
    }

    func testTheRowsLineUpBecauseEveryToolHasAPlaceOfTheSameWidth() {
        XCTAssertEqual(TimerPageArrangement.toolSlotWidth, 72, "the width of a tool's button")
        XCTAssertGreaterThan(TimerPageArrangement.toolCaptionWidth, TimerPageArrangement.toolSlotWidth)
        // Four places and three gaps fit the narrowest iPhone's column (375 − 32).
        XCTAssertLessThanOrEqual(4 * TimerPageArrangement.toolSlotWidth + 3 * Theme.Spacing.m, 343)
    }

    func testTheOrderOfThePage() throws {
        let timer = try source("PracticeTimerView.swift")
        guard let page = slice(timer, from: "private func mainContent(", to: "// MARK: - Opened sections beside the column")
        else { return XCTFail("not found") }
        let order = ["compactToolsSection(", "mediaRecorderSection", "if hasStartedSinceReset {", "timerSection",
                     "bottomActionSection(", "attachmentsToggleRow", "attachmentsSection", "saveThoughtRow"]
        var cursor = page.startIndex
        for marker in order {
            guard let found = page.range(of: marker, range: cursor..<page.endIndex) else { return XCTFail("\(marker) out of order") }
            cursor = found.upperBound
        }
    }

    /// One Pause and one Finish on the page. The Timer tool starts the timer
    /// when nothing has started; after that it only brings the controls
    /// into view.
    func testTheTimerToolStartsAndOtherwiseOnlyShowsTheControls() throws {
        let timer = try source("PracticeTimerView.swift")
        guard let action = slice(timer, from: "onTimer: {", to: "\n        )") else { return XCTFail("not found") }
        XCTAssertTrue(action.contains("if hasStartedSinceReset {"))
        XCTAssertTrue(action.contains("timerControlsScrollRequest &+= 1"))
        XCTAssertTrue(action.contains("start()"))
        for forbidden in ["pause()", "finish()", "reset()", "requestResetTimer()"] {
            XCTAssertFalse(action.contains(forbidden), forbidden)
        }
        let row = try source("MediaRecorderRowCard.swift")
        XCTAssertTrue(row.contains(".accessibilityLabel(\"Timer\")"))
        XCTAssertTrue(row.contains("Starts timing a session."))
        XCTAssertTrue(row.contains("captureCaption(\"Timer\")"))
        XCTAssertFalse(try source("TimerCard.swift").contains("Start Timer"))
    }

    /// While the timer has been started Add entry is not offered, and its
    /// place stays, so Manuscript, List and Scores keep their columns.
    func testAddEntryKeepsItsPlaceWhenItIsNotOffered() throws {
        let timer = try source("PracticeTimerView.swift")
        guard let slot = slice(timer, from: "idleAddEntryButton\n                    timerButtonCaption(\"Add entry\")",
                               to: ".frame(maxWidth: .infinity, alignment: .center)")
        else { return XCTFail("not found") }
        XCTAssertTrue(slot.contains(".opacity(idleAddEntryOpacity)"))
        XCTAssertTrue(slot.contains(".allowsHitTesting(isIdleAddEntryAvailable)"))
        XCTAssertTrue(slot.contains(".accessibilityHidden(!isIdleAddEntryAvailable)"))
        XCTAssertFalse(timer.contains("if isIdleAddEntryAvailable {\n                    idleAddEntryButton"))
    }

    /// Attachments is not in the tools' row, so its arrival moves no tool.
    func testAttachmentsHasARowOfItsOwn() throws {
        let timer = try source("PracticeTimerView.swift")
        guard let tools = slice(timer, from: "private func bottomActionSection(", to: "private var tasksPadCard")
        else { return XCTFail("not found") }
        XCTAssertFalse(tools.contains("paperclip"))
        guard let row = slice(timer, from: "private var attachmentsToggleRow", to: "private func bottomActionSection(")
        else { return XCTFail("not found") }
        XCTAssertTrue(row.contains("paperclip"))
        XCTAssertTrue(row.contains("timerButtonCaption(\"Attachments\")"))
    }
}
