import XCTest
@testable import Etudes

/// The running and paused timer's panel (Samuel, 2026-12-13). Every text
/// in it must be readable against what it sits on: WCAG 4.5:1 for the
/// button titles, and well past that for the time.
final class TimerPanelStyleTests: XCTestCase {

    private func luminance(_ c: TimerPanelStyle.RGB) -> Double {
        func lin(_ v: Double) -> Double { v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
        return 0.2126 * lin(c.red) + 0.7152 * lin(c.green) + 0.0722 * lin(c.blue)
    }

    private func contrast(_ a: TimerPanelStyle.RGB, _ b: TimerPanelStyle.RGB) -> Double {
        let (x, y) = (luminance(a), luminance(b))
        return (max(x, y) + 0.05) / (min(x, y) + 0.05)
    }

    func testEveryTextIsReadableOnItsFill() {
        XCTAssertGreaterThanOrEqual(contrast(TimerPanelStyle.numerals, TimerPanelStyle.panel), 7)
        for pair in [TimerPanelStyle.pause, TimerPanelStyle.resume, TimerPanelStyle.finish, TimerPanelStyle.reset] {
            XCTAssertGreaterThanOrEqual(contrast(pair.text, pair.fill), 6, "\(pair)")
        }
    }

    func testThePanelIsQuietAndTheButtonsStandOffIt() {
        // Close to the page's cream (0.96, 0.95, 0.92), a little greener.
        XCTAssertGreaterThan(luminance(TimerPanelStyle.panel), 0.8)
        XCTAssertGreaterThan(TimerPanelStyle.panel.green, TimerPanelStyle.panel.red)
        XCTAssertGreaterThan(TimerPanelStyle.panel.green, TimerPanelStyle.panel.blue)
    }

    /// The time and the buttons do not move between running and paused:
    /// one row, one Finish and one Reset that never fade, and a first
    /// button that changes from Pause (blue-grey) to Resume (sage).
    func testRunningAndPausedShareOneLayout() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let card = try String(contentsOf: root.appendingPathComponent("MOTIVO/TimerCard.swift"), encoding: .utf8)
        for name in ["pause", "resume", "finish", "reset"] {
            XCTAssertEqual(card.components(separatedBy: "colours: TimerPanelStyle.\(name),").count - 1, 1, name)
        }
        // Only the first button is drawn with the cross-fade's opacities.
        guard let from = card.range(of: "private var transportControls"),
              let to = card.range(of: "private func pauseSlot(", range: from.upperBound..<card.endIndex)
        else { return XCTFail("not found") }
        let controls = String(card[from.upperBound..<to.lowerBound])
        guard let fade = controls.range(of: ".opacity(incomingOpacity)"), let finish = controls.range(of: "title: \"Finish\"")
        else { return XCTFail("not found") }
        XCTAssertLessThan(fade.lowerBound, finish.lowerBound)
        XCTAssertEqual(controls.components(separatedBy: ".opacity(").count - 1, 2)
        // Finish reads as a stop and Reset as a caution; Resume as go.
        XCTAssertGreaterThan(TimerPanelStyle.finish.fill.red, TimerPanelStyle.finish.fill.green)
        XCTAssertGreaterThan(TimerPanelStyle.reset.fill.green, TimerPanelStyle.finish.fill.green)
        XCTAssertGreaterThan(TimerPanelStyle.resume.fill.green, TimerPanelStyle.resume.fill.red)
        XCTAssertFalse(card.contains("\"Running\""), "no state word in the panel")
        XCTAssertFalse(card.contains("\"Paused\""))
        XCTAssertFalse(card.contains(".shadow("))
        XCTAssertFalse(card.contains(".stroke("))
        let row = try String(contentsOf: root.appendingPathComponent("MOTIVO/MediaRecorderRowCard.swift"), encoding: .utf8)
        XCTAssertTrue(row.contains("if timerIsActive && timerIsRunning {"), "solid green only while running")
        XCTAssertTrue(row.contains(".foregroundStyle(timerIsActive ? Theme.Colors.primaryAction : recorderIcon)"),
                      "grey like the other tools until the timer is started")
        XCTAssertTrue(row.contains(".fill(timerIsActive ? Theme.Colors.primaryAction.opacity(0.14) : Color.clear)"),
                      "pale green means paused, never untouched")
    }
}
