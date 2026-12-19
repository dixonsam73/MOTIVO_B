import XCTest
@testable import Etudes

/// The home page as a notebook (Samuel, 2026-12-13): timing is one tool
/// among the others. Details alone at the top; Drone, Metronome, Tuner;
/// Timer, Audio, Photo, Video; Manuscript, List, Scores. The last row
/// holds the entry actions or the untimed draft.
final class HomeToolArrangementTests: XCTestCase {

    private func source(_ name: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent("MOTIVO/\(name)"), encoding: .utf8)
    }

    private func slice(_ text: String, from start: String, to end: String) -> String? {
        guard let a = text.range(of: start), let b = text.range(of: end, range: a.upperBound..<text.endIndex) else { return nil }
        return String(text[a.lowerBound..<b.lowerBound])
    }

    func testHomeUsesTheRepeatSignAndRecordersKeepTheRecordSymbol() throws {
        let journal = try XCTUnwrap(slice(source("ContentView.swift"), from: "private func toolbarRow(",
                                          to: #".accessibilityLabel("Open Home")"#))
        let reader = try XCTUnwrap(slice(source("PracticeTimerView.swift"), from: "private func scoreViewerDestinationOverlay(",
                                         to: #".accessibilityLabel("Return to session timer")"#))
        for button in [journal, reader] {
            XCTAssertTrue(button.contains("EtudesRepeatMark.homeIcon"))
            XCTAssertFalse(button.contains("record.circle.fill"))
        }
        for file in ["AudioRecorderView.swift", "VideoRecorderView.swift"] {
            XCTAssertTrue(try source(file).contains("record.circle.fill"), file)
        }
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
                     "bottomActionSection(", "attachmentsSection"]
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

    func testEntryActionsUseOneRowAboveTheListAndAttachmentPreview() throws {
        let timer = try source("PracticeTimerView.swift")
        guard let tools = slice(timer, from: "private func bottomActionSection(", to: "private var tasksPadCard"),
              let row = slice(timer, from: "private func addEntryRow(", to: "private func bottomActionSection(")
        else { return XCTFail("missing tool or action row") }
        var cursor = tools.startIndex
        for marker in ["ManuscriptIcon(", "timerButtonCaption(\"List\")", "timerButtonCaption(\"Scores\")",
                       "addEntryRow", "tasksPadCard"] {
            guard let found = tools.range(of: marker, range: cursor..<tools.endIndex) else {
                return XCTFail("\(marker) out of order")
            }
            cursor = found.upperBound
        }
        XCTAssertTrue(row.contains("homeEntry.open(choice, idle: isIdleAddEntryAvailable, captureBusy: saveThoughtDisabledReason != nil)"))
        XCTAssertTrue(row.contains(".disabled(saveThoughtDisabledReason != nil)"))
        XCTAssertTrue(row.contains("else if isSaveThoughtAvailable {"))
        XCTAssertTrue(row.contains("saveThoughtRow"))
        XCTAssertTrue(row.contains("else if hasAttachments {"))
        XCTAssertTrue(row.contains("attachmentsToolButton"))
        XCTAssertFalse(timer.contains("showAddEntryActions"))
    }

    func testFirstEntryTapWinsUntilDismissalInEitherOrder() {
        var presentation = HomeEntryPresentation()
        for first in [HomeEntryPresentation.Editor.thought, .session] {
            presentation.open(first, idle: true, captureBusy: false)
            let second: HomeEntryPresentation.Editor = first == .thought ? .session : .thought
            presentation.open(second, idle: true, captureBusy: false)
            XCTAssertEqual(presentation.editor, first)
            presentation.editor = nil
            presentation.open(second, idle: true, captureBusy: false)
            XCTAssertEqual(presentation.editor, second)
            presentation.editor = nil
        }
    }

    func testTapRechecksTimingAndCaptureInProgress() {
        var presentation = HomeEntryPresentation()
        for choice in [HomeEntryPresentation.Editor.thought, .session] {
            presentation.open(choice, idle: false, captureBusy: false)
            XCTAssertNil(presentation.editor)
            presentation.open(choice, idle: true, captureBusy: true)
            XCTAssertNil(presentation.editor)
        }
    }

    /// A thread chosen for the session says so on the chip itself: a tick,
    /// a stronger outline, and "selected" to VoiceOver. A single chip has
    /// no others to fade and nowhere to move, so movement cannot be the
    /// only sign.
    func testAChosenThreadChipIsMarked() throws {
        let timer = try source("PracticeTimerView.swift")
        guard let chip = slice(timer, from: "private func ambientThreadChip(", to: "private func timerButtonCaption(")
        else { return XCTFail("not found") }
        XCTAssertTrue(chip.contains("provisionalThreadLabel == thread ||"))
        XCTAssertTrue(chip.contains("if isChosen {\n                    Image(systemName: \"checkmark\")"))
        XCTAssertTrue(chip.contains("lineWidth: isChosen ? 1.25 : 0.75"))
        XCTAssertTrue(chip.contains(".accessibilityAddTraits(isChosen ? .isSelected : [])"))
    }

    /// C-261: opening Details no longer hides the thread chips. The names
    /// Details shows sit below the chips, beside the note in wide landscape.
    func testThreadChipsStayWhileDetailsIsOpen() throws {
        let timer = try source("PracticeTimerView.swift")
        guard let showing = slice(timer, from: "private var areThreadChipsShowing: Bool {", to: "private func ambientThreadContinuitySection(")
        else { return XCTFail("not found") }
        XCTAssertTrue(showing.contains("return showThreadSuggestions && !chips.isEmpty\n"))
        XCTAssertFalse(showing.contains("showSessionMetaSetup"))
    }
}
