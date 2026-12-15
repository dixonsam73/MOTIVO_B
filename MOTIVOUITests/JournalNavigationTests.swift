import XCTest
import Vision

#if targetEnvironment(simulator)
final class JournalNavigationTests: XCTestCase {
    @MainActor
    private func launchHome(connected: Bool = false, extra: [String] = []) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-Debug.appExperienceOverride_v1", connected ? "forceConnected" : "forceSolo",
                               "-api_base_url_v1", "http://127.0.0.1:1", "-api_token_v1", "offline-preview"] + extra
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
        let app = launchHome(extra: ["-appSettings_showManuscript", "YES"])
        let manuscript = app.buttons["Manuscript"].frame
        let write = app.buttons["button.writeThought"]
        let log = app.buttons["button.logSession"]
        XCTAssertEqual(write.label, "Add a thought")
        XCTAssertEqual(log.label, "Log a past session")
        XCTAssertEqual(write.frame.midX, log.frame.midX, accuracy: 1)
        for button in [write, log] {
            XCTAssertEqual(button.frame.width, manuscript.width, accuracy: 1)
            XCTAssertEqual(button.frame.height, manuscript.height, accuracy: 1)
        }
        XCTAssertEqual(log.frame.minY - write.frame.maxY, write.frame.minY - manuscript.maxY, accuracy: 1)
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
    private func waitForKeyboard(_ keyboard: XCUIElement, in app: XCUIApplication) -> Bool {
        let viewport = app.frame
        let deadline = Date().addingTimeInterval(10)
        repeat {
            if keyboard.exists {
                let keys = keyboard.frame
                if !keys.isEmpty && keys.midY < viewport.maxY { return true }
            }
            RunLoop.current.run(until: Date().addingTimeInterval(0.1))
        } while Date() < deadline
        return false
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
            // The simulator can briefly move the keyboard off screen during
            // typeText. Check visibility only once it has returned (C-259).
            XCTAssertTrue(waitForKeyboard(keyboard, in: app))
            XCTAssertTrue(try visibleText(in: app, above: keyboard, contains: marker),
                          "Line \(start + 24) is hidden")
        }
        app.buttons["Cancel"].tap()
        app.buttons["Discard Changes"].tap()
    }

    // The editor's accessibility frame can extend under the keyboard or be
    // clipped to it. Read the actual screen above the keys as scrolling settles.
    @MainActor
    private func visibleText(in app: XCUIApplication, above keyboard: XCUIElement, contains marker: String) throws -> Bool {
        let frame = app.frame
        let deadline = Date().addingTimeInterval(2)
        repeat {
            guard keyboard.exists else { break }
            let height = (keyboard.frame.minY - frame.minY) / frame.height
            guard height > 0, height < 1 else { break }
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .fast
            // Vision measures a normalised rectangle from the bottom left.
            request.regionOfInterest = CGRect(x: 0, y: 1 - height, width: 1, height: height)
            let image = try XCTUnwrap(app.screenshot().image.cgImage)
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
    func testJournalTimeViewsStayWhenTotalsAreHidden() {
        let app = launchHome(extra: ["-appSettings_showStreaksAndTotals", "NO"])
        let open = app.buttons["Open Journal"]
        open.tap()
        XCTAssertTrue(app.buttons["Open Home"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.segmentedControls.firstMatch.exists)
        XCTAssertTrue(app.buttons["Open Insights"].exists)
        for label in ["Week", "Month", "Year", "Week"] {
            let lens = app.buttons[label]
            lens.tap()
            XCTAssertTrue(lens.isSelected)
            XCTAssertTrue(app.textFields["Search"].isHittable)
        }
        app.buttons["Filters"].tap()
        XCTAssertTrue(app.staticTexts["Instrument"].waitForExistence(timeout: 3))
        app.buttons["Filters"].tap()
        app.buttons["Open Home"].tap()
    }

    @MainActor
    func testPeopleIconOpensWithoutAnUnreadBadge() {
        let app = launchHome(connected: true, extra: [
            "-appSettings_showToolLabels", "NO",
            "-Debug.currentUserIDOverride", "people-empty-ui",
            "-backendUserID_v1", "22222222-2222-4222-8222-222222222222",
            "-FollowStore.requests::people-empty-ui", "()"
        ])
        app.buttons["Open Journal"].tap()
        let feed = app.segmentedControls.firstMatch.buttons.element(boundBy: 1)
        XCTAssertTrue(feed.waitForExistence(timeout: 5))
        feed.tap()
        let people = app.buttons["People"]
        XCTAssertTrue(people.waitForExistence(timeout: 5))
        XCTAssertEqual(people.value as? String ?? "", "")
        XCTAssertGreaterThanOrEqual(people.frame.width, 44)
        XCTAssertGreaterThanOrEqual(people.frame.height, 44)
        let insights = app.buttons["Open Insights"]
        XCTAssertTrue(insights.isHittable)
        XCTAssertGreaterThanOrEqual(insights.frame.width, 44)
        XCTAssertGreaterThanOrEqual(insights.frame.height, 44)
        people.tap()
        XCTAssertTrue(app.buttons["Close People"].waitForExistence(timeout: 5))
        app.buttons["Close People"].tap()
    }

    @MainActor
    func testUnreadRequestsLeadThroughJournalAndFeedToPeople() {
        // Incoming and outgoing requests overlap in this offline fixture.
        // Only two belong in the badge and in People.
        let app = launchHome(connected: true, extra: [
            "-appSettings_showStreaksAndTotals", "NO",
            "-Debug.currentUserIDOverride", "journal-ui",
            "-backendUserID_v1", "11111111-1111-4111-8111-111111111111",
            "-FollowStore.requests::journal-ui", "(\"test-a\", \"test-b\", \"outgoing\")",
            "-FollowStore.outgoingRequests::journal-ui", "(\"outgoing\")"
        ])
        let journal = app.buttons["Open Journal"]
        XCTAssertEqual(journal.value as? String, "2 unread in Feed")
        journal.tap()
        XCTAssertTrue(app.buttons["Week"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["People"].exists)
        let picker = app.segmentedControls.firstMatch
        let feed = picker.buttons.element(boundBy: 1)
        XCTAssertTrue(feed.label.contains("2"), feed.label)
        let searchY = app.textFields["Search Journal"].frame.midY
        let switchY = picker.frame.midY
        feed.tap()
        let people = app.buttons["People"]
        XCTAssertTrue(people.waitForExistence(timeout: 3))
        XCTAssertEqual(people.value as? String, "2 unread")
        XCTAssertFalse(app.buttons["Week"].exists)
        XCTAssertEqual(picker.frame.midY, switchY, accuracy: 1)
        XCTAssertEqual(app.textFields["Search Feed"].frame.midY, searchY, accuracy: 1)
        people.tap()
        XCTAssertTrue(app.staticTexts["Requests"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons.matching(identifier: "Accept follow request").count, 2)
        app.buttons["Close People"].tap()
        XCTAssertTrue(people.waitForExistence(timeout: 4))
        XCTAssertEqual(people.value as? String, "2 unread")
        picker.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.buttons["Week"].waitForExistence(timeout: 3))
        XCTAssertTrue(feed.label.contains("2"))
        app.buttons["Open Home"].tap()
        XCTAssertTrue(journal.waitForExistence(timeout: 4))
        XCTAssertEqual(journal.value as? String, "2 unread in Feed")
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
        app.buttons["Open Journal"].tap()
        let home = app.buttons["Open Home"]
        XCTAssertTrue(home.waitForExistence(timeout: 5))
        XCTAssertEqual(home.label, "Open Home")
        home.tap()
        XCTAssertTrue(timer.waitForExistence(timeout: 5))
        XCTAssertEqual(state(), before)
    }
}
#endif
