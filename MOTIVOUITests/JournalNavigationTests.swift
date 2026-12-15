import XCTest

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
        XCTAssertEqual(log.label, "Log session")
        XCTAssertTrue(write.isHittable && log.isHittable)
        XCTAssertFalse(app.buttons["Show add actions"].exists)

        write.tap()
        let notes = app.textViews.firstMatch
        XCTAssertTrue(notes.waitForExistence(timeout: 5))
        XCTAssertLessThan(notes.frame.minY, app.buttons["picker.thread"].frame.minY)
        XCTAssertFalse(app.buttons["button.saveThought"].isEnabled)
        // No tap in Notes. Typing must work even with a hardware keyboard.
        app.typeText("Listen to the bow.")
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
