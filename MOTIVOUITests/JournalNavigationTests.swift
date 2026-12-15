import XCTest
import Vision

#if targetEnvironment(simulator)
final class JournalNavigationTests: XCTestCase {
    @MainActor
    private func launchHome() -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-Debug.appExperienceOverride_v1", "forceSolo"]
        app.launch()

        let name = app.textFields["Display name"]
        if name.waitForExistence(timeout: 2) {
            name.tap()
            name.typeText("Journal Test")
            let instrument = app.textFields["e.g. Piano, Bass, Clarinet"]
            instrument.tap()
            instrument.typeText("Viola")
            app.buttons["Continue"].tap()
        }
        XCTAssertTrue(app.buttons["button.timer"].waitForExistence(timeout: 5))
        return app
    }

    @MainActor
    func testIdleHomeOpensBothEditorsDirectly() {
        let app = launchHome()
        let write = app.buttons["button.writeThought"]
        let log = app.buttons["button.logSession"]
        XCTAssertEqual(write.label, "Write a thought")
        XCTAssertEqual(log.label, "Log a past session")
        XCTAssertEqual(write.frame.midX, log.frame.midX, accuracy: 1)
        XCTAssertEqual(write.frame.width, log.frame.width, accuracy: 1)
        XCTAssertGreaterThan(log.frame.minY, write.frame.maxY)
        XCTAssertGreaterThanOrEqual(write.frame.height, 44)
        XCTAssertGreaterThanOrEqual(log.frame.height, 44)
        XCTAssertTrue(write.isHittable && log.isHittable)
        XCTAssertFalse(app.buttons["Show add actions"].exists)

        write.tap()
        let notes = app.textViews.firstMatch
        XCTAssertTrue(notes.waitForExistence(timeout: 5))
        XCTAssertLessThan(notes.frame.minY, app.buttons["picker.thread"].frame.minY)
        XCTAssertFalse(app.buttons["button.saveThought"].isEnabled)
        // No tap in Notes. Typing must work even with a hardware keyboard.
        app.typeText("Listen to the bow.")
        XCTAssertGreaterThan(app.staticTexts["Notes"].firstMatch.frame.minY, app.buttons["Cancel"].frame.maxY)
        XCTAssertEqual(notes.value as? String, "Listen to the bow.")
        XCTAssertTrue(app.buttons["button.saveThought"].isEnabled)
        app.buttons["Cancel"].tap()
        app.buttons["Discard Changes"].tap()

        XCTAssertTrue(log.waitForExistence(timeout: 5))
        log.tap()
        XCTAssertTrue(app.buttons["button.saveSession"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.keyboards.firstMatch.exists)
        XCTAssertFalse(app.segmentedControls["picker.entryType"].exists)
        app.buttons["Cancel"].tap()
        XCTAssertTrue(write.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Finish"].exists)
    }

    @MainActor
    func testLongThoughtKeepsLastLineAboveKeyboard() throws {
        let app = launchHome()
        app.buttons["button.writeThought"].tap()
        let notes = app.textViews.firstMatch
        XCTAssertTrue(notes.waitForExistence(timeout: 5))
        let keyboard = app.keyboards.firstMatch
        try XCTSkipUnless(keyboard.waitForExistence(timeout: 4), "Needs the software keyboard.")
        var draft = ""
        for (start, marker) in [(1, "Friday"), (26, "Sunday")] {
            let block = ((start..<(start + 24)).map { "Take \($0)" } + [marker + " practice"]).joined(separator: "\n")
            let addition = draft.isEmpty ? block : "\n" + block
            app.typeText(addition)
            draft += addition
            XCTAssertEqual(notes.value as? String, draft)
            XCTAssertTrue(try visibleText(in: notes, contains: marker), "Line \(start + 24) is hidden")
            XCTAssertLessThanOrEqual(notes.frame.maxY, keyboard.frame.minY)
        }
        app.buttons["Cancel"].tap()
        app.buttons["Discard Changes"].tap()
    }

    // The accessibility frame clips at the keyboard even when the last
    // line is behind it. Read the visible editor as scrolling settles.
    @MainActor
    private func visibleText(in notes: XCUIElement, contains marker: String) throws -> Bool {
        let deadline = Date().addingTimeInterval(2)
        repeat {
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .fast
            let image = try XCTUnwrap(notes.screenshot().image.cgImage)
            let orientation: CGImagePropertyOrientation
            switch XCUIDevice.shared.orientation {
            case .landscapeLeft: orientation = .left
            case .landscapeRight: orientation = .right
            case .portraitUpsideDown: orientation = .down
            default: orientation = .up
            }
            try VNImageRequestHandler(cgImage: image, orientation: orientation).perform([request])
            let visible = request.results?.compactMap { $0.topCandidates(1).first?.string } ?? []
            if visible.contains(where: { $0.localizedCaseInsensitiveContains(marker) }) { return true }
        } while Date() < deadline
        add(XCTAttachment(screenshot: XCUIScreen.main.screenshot()))
        return false
    }

    @MainActor
    func testOpenHomePreservesTimerState() {
        let app = launchHome()
        let timer = app.buttons["button.timer"]
        // Ignore the elapsed time in "Running, 00:23".
        func state() -> Substring? {
            (timer.value as? String)?.split(separator: ",").first
        }
        let before = state()
        app.buttons["Open Journal and Feed"].tap()
        let home = app.buttons["Open Home"]
        XCTAssertTrue(home.waitForExistence(timeout: 5))
        XCTAssertEqual(home.label, "Open Home")
        home.tap()
        XCTAssertTrue(timer.waitForExistence(timeout: 5))
        XCTAssertEqual(state(), before)
    }
}
#endif
