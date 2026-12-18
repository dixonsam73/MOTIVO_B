import XCTest
import Vision

#if targetEnvironment(simulator)
final class JournalNavigationTests: XCTestCase {
    @MainActor
    private func launchApp(connected: Bool = false, extra: [String] = []) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-Debug.appExperienceOverride_v1", connected ? "forceConnected" : "forceSolo",
                               "-api_base_url_v1", "http://127.0.0.1:1", "-api_token_v1", "offline-preview"] + extra
        app.launch()
        return app
    }

    @MainActor
    private func launchHome(connected: Bool = false, extra: [String] = []) -> XCUIApplication {
        let app = launchApp(connected: connected, extra: extra)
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
    func testWelcomeOnFirstLaunch() throws {
        let app = launchApp()
        let name = app.textFields["Display name"]
        try XCTSkipUnless(name.waitForExistence(timeout: 5), "Requires a new simulator journal.")
        let instrument = app.textFields["e.g. Piano, Bass, Clarinet"]
        let proceed = app.buttons["Continue"]
        XCTAssertTrue(app.staticTexts["Welcome to Études"].exists)
        XCTAssertTrue(app.staticTexts["A practice journal that grows with you."].exists)
        XCTAssertEqual(name.frame.minX, instrument.frame.minX, accuracy: 1)
        XCTAssertLessThanOrEqual(proceed.frame.width, 465)
        XCTAssertEqual(proceed.frame.midX, app.frame.midX, accuracy: 1)
        XCTAssertFalse(proceed.isEnabled)
        let welcome = XCTAttachment(screenshot: app.screenshot())
        welcome.name = "Welcome"
        welcome.lifetime = .keepAlways
        add(welcome)

        app.buttons["About Études"].tap()
        app.buttons["Done"].tap()
        name.tap()
        name.typeText("Journal Test")
        instrument.tap()
        instrument.typeText("Double Bass")
        XCTAssertTrue(proceed.isEnabled)
        app.buttons["Add"].tap()
        XCTAssertTrue(app.staticTexts["Double Bass"].waitForExistence(timeout: 3))
        instrument.tap()
        instrument.typeText("Piano")
        XCTAssertTrue(proceed.isHittable)
        if app.keyboards.firstMatch.exists {
            XCTAssertLessThanOrEqual(proceed.frame.maxY, app.keyboards.firstMatch.frame.minY)
        }
        let ready = XCTAttachment(screenshot: app.screenshot())
        ready.name = "Instruments"
        ready.lifetime = .keepAlways
        add(ready)
        proceed.tap()
        XCTAssertTrue(app.buttons["button.timer"].waitForExistence(timeout: 5))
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
        let collapse = app.buttons["button.collapseDetails"]
        XCTAssertTrue(collapse.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["button.saveSession"].exists)
        XCTAssertFalse(app.keyboards.firstMatch.exists)
        XCTAssertFalse(app.segmentedControls["picker.entryType"].exists)
        XCTAssertTrue(app.buttons["picker.instrument"].exists)
        XCTAssertTrue(app.buttons["picker.activity"].exists)
        XCTAssertEqual(app.buttons["picker.duration"].value as? String, "Add duration")
        XCTAssertTrue(app.buttons["picker.thread"].isEnabled)
        XCTAssertFalse(app.staticTexts["Choose a duration longer than zero."].exists)
        collapse.tap()
        XCTAssertFalse(app.buttons["button.saveSession"].isEnabled)
        XCTAssertTrue(app.buttons["picker.thread"].isEnabled)
        app.buttons["Cancel"].tap()
        XCTAssertTrue(log.waitForExistence(timeout: 5))
    }

    @MainActor
    func testPastSessionAllowsThreadFirstAndKeepsEditsAcrossCollapse() {
        let app = launchHome()
        app.buttons["button.logSession"].tap()
        let collapse = app.buttons["button.collapseDetails"]
        XCTAssertTrue(collapse.waitForExistence(timeout: 5))
        let thread = app.buttons["picker.thread"]
        thread.tap()
        let name = app.textFields["Type a thread name"]
        XCTAssertTrue(name.waitForExistence(timeout: 4))
        name.tap()
        name.typeText("Concert week")
        app.buttons["Set"].tap()
        XCTAssertTrue(collapse.waitForExistence(timeout: 4))
        XCTAssertEqual(thread.value as? String, "Concert week")
        let start = app.buttons["picker.startTime"]
        let original = start.value as? String
        start.tap()
        XCTAssertTrue(app.pickerWheels.firstMatch.waitForExistence(timeout: 4))
        XCTAssertGreaterThanOrEqual(app.pickerWheels.count, 3, "Day, hour and minute must be available")
        app.pickerWheels.firstMatch.swipeDown()
        let changed = start.value as? String
        XCTAssertNotEqual(changed, original)
        app.buttons["picker.duration"].tap()
        XCTAssertEqual(app.pickerWheels.count, 2)
        app.pickerWheels.element(boundBy: 1).adjust(toPickerWheelValue: "25 min")
        XCTAssertEqual(app.buttons["picker.duration"].value as? String, "25 min")
        XCTAssertTrue(app.buttons["button.saveSession"].isEnabled)
        let navigation = app.navigationBars.firstMatch
        let heading = navigation.staticTexts["Log session"].firstMatch
        if navigation.frame.width >= 400 {
            XCTAssertEqual(heading.frame.midX, navigation.frame.midX, accuracy: 3)
        }
        collapse.tap()
        let details = app.buttons["button.sessionDetails"]
        XCTAssertTrue(details.waitForExistence(timeout: 4))
        XCTAssertTrue(details.label.contains("25 min"))
        details.tap()
        XCTAssertEqual(start.value as? String, changed)
        XCTAssertEqual(thread.value as? String, "Concert week")
        start.tap()
        collapse.tap()
        XCTAssertTrue(details.waitForExistence(timeout: 4))
        app.buttons["Cancel"].tap()
        app.buttons["Discard Changes"].tap()
    }

    @MainActor
    func testReviewRetainsDraftOnReturnToTimer() {
        let app = launchHome()
        XCTAssertTrue(app.buttons["button.logSession"].isHittable)
        app.buttons["button.timer"].tap()
        let finish = app.buttons["Finish"]
        XCTAssertTrue(finish.waitForExistence(timeout: 5))
        finish.tap()
        let details = app.buttons["button.sessionDetails"]
        XCTAssertTrue(details.waitForExistence(timeout: 5))
        XCTAssertFalse(app.switches["Share with followers"].exists)
        XCTAssertFalse(app.switches["Include completed tasks"].exists)
        let notes = app.textViews.firstMatch
        notes.tap()
        notes.typeText("Draft rehearsal")
        details.tap()
        XCTAssertTrue(app.buttons["picker.activity"].waitForExistence(timeout: 3), "One tap with the keyboard up")
        XCTAssertTrue(app.buttons["button.saveSession"].exists)
        app.buttons["picker.activity"].tap()
        app.buttons["Rehearsal"].tap()
        XCTAssertEqual(app.buttons["picker.activity"].value as? String, "Rehearsal")
        app.buttons["button.collapseDetails"].tap()
        XCTAssertTrue(details.label.contains("Rehearsal"))
        details.tap()
        app.buttons["picker.startTime"].tap()
        app.pickerWheels.firstMatch.swipeDown()
        let revised = app.buttons["picker.startTime"].value as? String
        XCTAssertNotNil(revised)
        app.buttons["button.collapseDetails"].tap()
        app.buttons["button.focus"].tap()
        XCTAssertTrue(app.staticTexts["Unfocused"].exists)
        XCTAssertFalse(app.buttons["Clear Focus"].exists)
        app.buttons["Back to Timer"].tap()
        XCTAssertTrue(finish.waitForExistence(timeout: 5))
        finish.tap()
        XCTAssertTrue(notes.waitForExistence(timeout: 5))
        XCTAssertEqual(notes.value as? String, "Draft rehearsal")
        XCTAssertTrue(details.label.contains("Rehearsal"))
        details.tap()
        XCTAssertEqual(app.buttons["picker.startTime"].value as? String, revised)
        app.buttons["Back to Timer"].tap()
        XCTAssertTrue(app.buttons["Reset"].waitForExistence(timeout: 4))
        app.buttons["Reset"].tap()
    }

    @MainActor
    func testConnectedSessionPreview() {
        let app = launchHome(connected: true)
        app.buttons["button.logSession"].tap()
        XCTAssertTrue(app.buttons["button.collapseDetails"].waitForExistence(timeout: 4))
        let share = app.switches["Share with followers"].firstMatch
        let summary = app.descendants(matching: .any)["label.saveAttachmentLine"].firstMatch
        XCTAssertTrue(summary.waitForExistence(timeout: 5))
        if share.value as? String == "0" { share.tap() }
        XCTAssertTrue(summary.label.contains("Followers will see the session"), summary.label)
        XCTAssertEqual(app.buttons["button.saveSession"].label, "Save & Share")
        let notes = app.textViews.firstMatch
        notes.tap()
        notes.typeText("Keep the bow light.")
        if waitForKeyboard(app.keyboards.firstMatch, in: app) {
            XCTAssertGreaterThan(notes.frame.minY, summary.frame.maxY)
            XCTAssertLessThanOrEqual(notes.frame.maxY, app.keyboards.firstMatch.frame.minY)
        }
        app.buttons["Make Notes private"].tap()
        XCTAssertTrue(summary.label.contains("Notes stay private."), summary.label)
        app.buttons["button.focus"].tap()
        XCTAssertFalse(app.buttons["Clear Focus"].exists)
        share.tap()
        XCTAssertTrue(summary.label.contains("Only you will see this session"))
        XCTAssertEqual(app.buttons["button.saveSession"].label, "Save Privately")
        assertNotesPrivacyHidden(app)
        share.tap()
        XCTAssertTrue(summary.label.contains("Notes stay private."))
        XCTAssertTrue(app.buttons["Share Notes with followers"].exists)
        app.buttons["Cancel"].tap()
        app.buttons["Discard Changes"].tap()
    }

    @MainActor
    private func assertNotesPrivacyHidden(_ app: XCUIApplication) {
        XCTAssertTrue(app.staticTexts["Notes"].exists)
        for label in ["Notes are private", "Share Notes with followers", "Make Notes private"] {
            XCTAssertFalse(app.buttons[label].exists, label)
        }
    }

    @MainActor
    func testReviewOnlyShowsNotesPrivacyWhenSharing() {
        let app = launchHome(connected: true)
        app.buttons["button.timer"].tap()
        let finish = app.buttons["Finish"]
        XCTAssertTrue(finish.waitForExistence(timeout: 5))
        finish.tap()
        let share = app.switches["Share with followers"].firstMatch
        XCTAssertTrue(share.waitForExistence(timeout: 5))
        if share.value as? String == "0" { share.tap() }
        let makePrivate = app.buttons["Make Notes private"]
        if makePrivate.exists { makePrivate.tap() }
        let include = app.buttons["Share Notes with followers"]
        XCTAssertTrue(include.exists)
        share.tap()
        assertNotesPrivacyHidden(app)
        share.tap()
        XCTAssertTrue(include.exists)
        app.buttons["Back to Timer"].tap()
        XCTAssertTrue(app.buttons["Reset"].waitForExistence(timeout: 4))
        app.buttons["Reset"].tap()
    }

    @MainActor
    func testFocusScrollsFullyIntoViewAndClearsBelowTheTrack() {
        let app = launchHome()
        app.buttons["button.logSession"].tap()
        let opener = app.buttons["button.focus"]
        XCTAssertTrue(opener.waitForExistence(timeout: 5))
        opener.tap()
        let bottom = app.staticTexts["Focused"].firstMatch
        XCTAssertTrue(bottom.waitForExistence(timeout: 4))
        XCTAssertGreaterThan(opener.frame.minY, app.navigationBars.firstMatch.frame.maxY)
        XCTAssertLessThan(bottom.frame.maxY, app.frame.maxY - 44)
        let track = app.descendants(matching: .any)["slider.focus"].firstMatch
        XCTAssertTrue(track.waitForExistence(timeout: 2))
        track.coordinate(withNormalizedOffset: CGVector(dx: 0.7, dy: 0.5)).tap()
        let clear = app.buttons["Clear Focus"]
        XCTAssertTrue(clear.waitForExistence(timeout: 3))
        XCTAssertTrue(clear.isHittable)
        XCTAssertGreaterThan(clear.frame.minY, bottom.frame.maxY)
        opener.tap()
        XCTAssertEqual(opener.value as? String, "Set")
        opener.tap()
        clear.tap()
        XCTAssertEqual(opener.value as? String, "Unset")
        app.buttons["Cancel"].tap()
    }

    @MainActor
    func testConnectedNotesWithLargestText() throws {
        let app = launchHome(connected: true, extra: [
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"
        ])
        app.buttons["button.logSession"].tap()
        let thread = app.buttons["picker.thread"]
        XCTAssertTrue(thread.waitForExistence(timeout: 5))
        XCTAssertGreaterThan(thread.frame.height, 80, "Thread and its value should stack")
        let notes = app.textViews.firstMatch
        notes.tap()
        notes.typeText("Quartet")
        let keyboard = app.keyboards.firstMatch
        try XCTSkipUnless(waitForKeyboard(keyboard, in: app), "Needs the software keyboard.")
        XCTAssertTrue(try visibleText(in: app, above: keyboard, contains: "Quartet"))
        app.buttons["Cancel"].tap()
        app.buttons["Discard Changes"].tap()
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
