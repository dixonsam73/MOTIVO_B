import XCTest

#if targetEnvironment(simulator)
final class JournalNavigationTests: XCTestCase {
    @MainActor
    func testOpenHomePreservesTimerState() {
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

        let timer = app.buttons["button.timer"]
        // Ignore the elapsed time in "Running, 00:23".
        func state() -> Substring? {
            (timer.value as? String)?.split(separator: ",").first
        }
        XCTAssertTrue(timer.waitForExistence(timeout: 5))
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
