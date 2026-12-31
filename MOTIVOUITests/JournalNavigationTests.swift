import XCTest
import Vision
import AVFoundation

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
            let proceed = app.buttons["Continue"]
            XCTAssertTrue(proceed.wait(for: \.isEnabled, toEqual: true, timeout: 4))
            XCTAssertTrue(proceed.wait(for: \.isHittable, toEqual: true, timeout: 4))
            proceed.tap()
        }
        XCTAssertTrue(app.buttons["button.timer"].waitForExistence(timeout: 5))
        return app
    }

#if DEBUG && !SYNCTEST
    @MainActor
    func testSketchDrawingControls() throws {
        let app = launchHome(extra: ["-appSettings_showManuscript", "YES"])
        let tablet = UIDevice.current.userInterfaceIdiom == .pad
        let device = XCUIDevice.shared
        device.orientation = .portrait
        defer { device.orientation = .portrait }
        app.buttons["Manuscript"].tap()
        let paper = app.buttons["Treble"]
        XCTAssertTrue(paper.waitForExistence(timeout: 6))
        paper.tap()
        let medium = app.buttons["Medium pen"]
        XCTAssertTrue(medium.waitForExistence(timeout: 6))
        XCTAssertTrue(medium.isSelected)
        XCTAssertFalse(app.buttons["Save"].isEnabled)
        let input = app.buttons["Draw with finger"]
        XCTAssertEqual(input.exists, tablet)
        if tablet {
            XCTAssertEqual(input.value as? String, "On")
            input.tap()
            XCTAssertEqual(input.value as? String, "Off")
            input.tap()
        }
        for name in ["Fine pen", "Broad pen", "Eraser", "Highlighter"] {
            let button = app.buttons[name]
            XCTAssertTrue(button.isHittable)
            XCTAssertGreaterThanOrEqual(button.frame.width, 43)
            button.tap()
            XCTAssertTrue(button.isSelected, name)
        }
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.39))
        start.press(forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 80, dy: 0)))
        let undo = app.buttons["Undo"]
        XCTAssertTrue(undo.wait(for: \.isEnabled, toEqual: true, timeout: 5))
        XCTAssertTrue(app.buttons["Save"].isEnabled)
        undo.tap()
        let redo = app.buttons["Redo"]
        XCTAssertTrue(redo.wait(for: \.isEnabled, toEqual: true, timeout: 5))
        redo.tap()
        XCTAssertTrue(undo.wait(for: \.isEnabled, toEqual: true, timeout: 5))
        let image = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        image.name = "Sketch highlighter"
        image.lifetime = .keepAlways
        add(image)
        app.buttons["Cancel"].tap()
        let discard = app.buttons["Discard Sketch"]
        XCTAssertTrue(discard.waitForExistence(timeout: 4))
        discard.tap()
        XCTAssertTrue(app.buttons["Manuscript"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testLibraryScoreMarkupAcrossLaunches() throws {
        // Only the reserved, disposable three-page music fixture can be
        // active in this run. Never draw on the simulator's usual score.
        let app = launchHome(extra: ["-appSettings_showScores", "YES",
                                     "-scoreLibrary_activeScore_v2", "6C8E0F3C-4A40-4924-BE3C-7ACD98F8D9D6"])
        try XCTSkipUnless(app.buttons["Resume active score"].exists, "Needs the disposable three-page score.")
        XCUIDevice.shared.orientation = .portrait
        func tap(_ name: String) {
            let button = app.buttons[name].firstMatch
            XCTAssertTrue(button.waitForExistence(timeout: 8), name)
            XCTAssertTrue(button.wait(for: \.isEnabled, toEqual: true, timeout: 5), name)
            button.tap()
        }
        func draw(_ tool: String) {
            tap("Markup")
            if UIDevice.current.userInterfaceIdiom == .pad { tap("Draw with finger") }
            tap(tool)
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.4))
            start.press(forDuration: 0.12, thenDragTo: start.withOffset(CGVector(dx: 90, dy: 12)))
            XCTAssertTrue(app.buttons["Undo"].wait(for: \.isEnabled, toEqual: true, timeout: 5))
        }
        func checkReadingPage(_ name: String, marked: Bool) throws {
            XCTAssertTrue(app.buttons["Page 2 of 3"].waitForExistence(timeout: 8))
            XCTAssertTrue(app.buttons["Markup"].wait(for: \.isEnabled, toEqual: true, timeout: 5))
            try checkScoreHighlight(name, marked: marked)
        }
        tap("Resume active score")
        try checkReadingPage("Clean score", marked: false)
        draw("Highlighter")
        // Background while still in Markup, then destroy the whole process.
        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 6))
        app.terminate()
        app.launch()
        tap("Resume active score")
        try checkReadingPage("Restored highlight", marked: true)
        draw("Eraser")
        tap("Undo")
        tap("Redo")
        tap("Done")
        tap("Return to session timer")
        app.terminate()
        app.launch()
        tap("Resume active score")
        try checkReadingPage("Erased after relaunch", marked: false)
    }

    @MainActor
    private func checkScoreHighlight(_ name: String, marked: Bool) throws {
        let screenshot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        // Count yellow pixels on the black-and-white page, away from
        // the system bars and the reader's controls.
        let image = try XCTUnwrap(screenshot.image.cgImage)
        let context = try XCTUnwrap(CGContext(data: nil, width: 240, height: 360, bitsPerComponent: 8,
            bytesPerRow: 960, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.draw(image, in: CGRect(x: 0, y: 0, width: 240, height: 360))
        let pixels = try XCTUnwrap(context.data?.assumingMemoryBound(to: UInt8.self))
        let yellow = (240 * 90 ..< 240 * 270).filter { i in
            let p = pixels.advanced(by: 4 * i)
            return p[0] > 205 && p[1] > 180 && p[2] < 165
        }
        if marked { XCTAssertGreaterThan(yellow.count, 20) }
        else { XCTAssertTrue(yellow.isEmpty) }
    }

    @MainActor
    func testScoreShareStartsPrivateAndSendsTheChosenAnnotatedPagesToIOS() throws {
        try checkScoreShare(oversized: false)
    }

    @MainActor
    func testOversizedAnnotatedExcerptKeepsMarksAndPagesThroughShareVia() throws {
        try checkScoreShare(oversized: true)
    }

    @MainActor
    private func checkScoreShare(oversized: Bool) throws {
        // Both fixtures are disposable. In the second, page 3 contains
        // enough scan data to cross the actual Connected limit on export.
        let id = oversized ? "13D59DDD-8DE0-4D27-B2D8-2E8F676A5519" : "6C8E0F3C-4A40-4924-BE3C-7ACD98F8D9D6"
        let app = launchHome(connected: oversized, extra: ["-appSettings_showScores", "YES",
                                                         "-scoreLibrary_activeScore_v2", id])
        try XCTSkipUnless(app.buttons["Resume active score"].exists, "Needs the disposable three-page score.")
        XCUIDevice.shared.orientation = .portrait
        func tap(_ name: String) {
            let button = app.buttons[name].firstMatch
            XCTAssertTrue(button.wait(for: \.isHittable, toEqual: true, timeout: 8), name)
            button.tap()
        }
        func mark(_ tool: String) {
            tap("Markup")
            if UIDevice.current.userInterfaceIdiom == .pad, tool == "Highlighter" { tap("Draw with finger") }
            tap(tool)
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.4))
            start.press(forDuration: 0.12, thenDragTo: start.withOffset(CGVector(dx: 90, dy: 12)))
            if tool == "Highlighter" { tap("Fine pen") }
            let line = start.withOffset(CGVector(dx: 0, dy: 45))
            line.press(forDuration: 0.12, thenDragTo: line.withOffset(CGVector(dx: 90, dy: 30)))
            XCTAssertTrue(app.buttons["Undo"].wait(for: \.isEnabled, toEqual: true, timeout: 5))
            tap("Done")
        }
        func checkChoice() {
            XCTAssertTrue(app.buttons["Original"].waitForExistence(timeout: 6))
            XCTAssertTrue(app.buttons["Original"].isSelected)
            XCTAssertTrue(app.staticTexts["Your marks stay private."].exists)
            tap("Annotated")
            XCTAssertTrue(app.staticTexts["Includes your marks in a separate PDF."].waitForExistence(timeout: 20))
        }
        tap("Resume active score")
        XCTAssertTrue(app.buttons["Page 2 of 3"].waitForExistence(timeout: 6))
        mark("Highlighter")
        if UIDevice.current.userInterfaceIdiom == .pad { XCUIDevice.shared.orientation = .landscapeLeft }
        defer { XCUIDevice.shared.orientation = .portrait }
        tap("Share score")
        tap("Current page")
        checkChoice()
        XCTAssertTrue(app.staticTexts["Page 2"].exists)
        tap("Back")
        if !oversized {
            tap("Entire document")
            checkChoice()
            tap("Back")
        }
        tap("Selected pages…")
        tap("2")
        tap("3")
        tap("Done")
        checkChoice()
        XCTAssertTrue(app.staticTexts["Pages 2–3"].exists)
        let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        screenshot.name = "Annotated excerpt choice"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        if oversized {
            tap("Person")
            XCTAssertTrue(app.staticTexts["Too large to share"].waitForExistence(timeout: 6))
            tap("Share via…")
        } else {
            tap("Outside Études")
        }
        let name = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "— Annotated")).firstMatch
        XCTAssertTrue(name.waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Close"].firstMatch.waitForExistence(timeout: 8))
        let shared = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shared.name = "System share sheet"
        shared.lifetime = .keepAlways
        add(shared)
        tap("Close")
        XCUIDevice.shared.orientation = .portrait
        mark("Eraser")
        tap("Return to session timer")
    }

    @MainActor
    func testJournalExcerptEditsOriginalPageAndShowsLatestInk() throws {
        let app = launchHome(extra: ["-appSettings_showScores", "YES",
                                     "-scoreLibrary_activeScore_v2", "6C8E0F3C-4A40-4924-BE3C-7ACD98F8D9D6"])
        try XCTSkipUnless(app.buttons["Resume active score"].exists, "Needs the disposable three-page score.")
        XCUIDevice.shared.orientation = .portrait
        func tap(_ name: String) {
            let button = app.buttons[name].firstMatch
            XCTAssertTrue(button.waitForExistence(timeout: 6), name)
            XCTAssertTrue(button.wait(for: \.isEnabled, toEqual: true, timeout: 5), name)
            button.tap()
        }
        func openScore() {
            let score = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "QA pencil score")).firstMatch
            XCTAssertTrue(score.waitForExistence(timeout: 6))
            score.tap()
        }
        tap("button.logSession")
        tap("picker.duration")
        app.pickerWheels.element(boundBy: 1).adjust(toPickerWheelValue: "25 min")
        tap("button.collapseDetails")
        tap("Attach score")
        openScore()
        tap("Custom…")
        tap("1")
        tap("3")
        tap("Done")
        tap("button.saveSession")
        func openSecondPage() {
            let row = app.descendants(matching: .any)["row.openDetail"].firstMatch
            XCTAssertTrue(row.waitForExistence(timeout: 8))
            row.tap()
            openScore()
            XCTAssertTrue(app.buttons["Page 1 of 2"].waitForExistence(timeout: 6))
            app.swipeLeft()
            XCTAssertTrue(app.buttons["Page 2 of 2"].waitForExistence(timeout: 6))
        }
        openSecondPage()
        for tool in ["Highlighter", "Eraser"] {
            if tool == "Eraser" {
                app.terminate()
                app.launch()
                tap("Open Journal")
                openSecondPage()
                XCTAssertTrue(app.buttons["Edit in Scores"].wait(for: \.isEnabled, toEqual: true, timeout: 6))
                try checkScoreHighlight("Journal after relaunch", marked: true)
            }
            XCTAssertFalse(app.buttons["Undo"].exists)
            tap("Edit in Scores")
            XCTAssertTrue(app.buttons["Page 3 of 3"].waitForExistence(timeout: 6))
            if UIDevice.current.userInterfaceIdiom == .pad { tap("Draw with finger") }
            tap(tool)
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.4))
            start.press(forDuration: 0.12, thenDragTo: start.withOffset(CGVector(dx: 90, dy: 12)))
            XCTAssertTrue(app.buttons["Undo"].wait(for: \.isEnabled, toEqual: true, timeout: 5))
            tap("Done")
            XCTAssertTrue(app.buttons["Page 2 of 2"].waitForExistence(timeout: 6))
            XCTAssertTrue(app.buttons["Edit in Scores"].wait(for: \.isHittable, toEqual: true, timeout: 6))
            try checkScoreHighlight("Journal after " + tool, marked: tool == "Highlighter")
        }
    }

    @MainActor
    func testTemporaryScoreMarkup() throws {
        let app = launchHome(extra: ["-appSettings_showScores", "YES"])
        let tablet = UIDevice.current.userInterfaceIdiom == .pad
        let device = XCUIDevice.shared
        device.orientation = .portrait
        defer { device.orientation = .portrait }
        func tap(_ title: String) {
            let button = app.buttons[title].firstMatch
            XCTAssertTrue((button.exists && button.isHittable) || button.wait(for: \.isHittable, toEqual: true, timeout: 6), title)
            XCTAssertTrue(button.isEnabled || button.wait(for: \.isEnabled, toEqual: true, timeout: 4), title)
            button.tap()
        }
        func record(_ name: String) {
            let image = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            image.name = name
            image.lifetime = .keepAlways
            add(image)
        }
        func drag() {
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.38, dy: 0.39))
            start.press(forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 86, dy: 27)))
        }
        if app.buttons["Resume active score"].exists {
            tap("Resume active score")
            // Exercise the timer-owned reader when this simulator has a score.
            // Keep its opening page unchanged and leave all ink on the sample.
            let position = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Page ' AND label CONTAINS ' of '")).firstMatch
            XCTAssertTrue(position.waitForExistence(timeout: 8))
            let initial = position.label
            let share = app.buttons["Share score"]
            XCTAssertTrue(share.isHittable)
            tap("Markup")
            XCTAssertTrue(app.buttons["Fine pen"].waitForExistence(timeout: 5))
            XCTAssertFalse(share.exists)
            XCTAssertEqual(position.label, initial)
            tap("Done")
            XCTAssertTrue(share.wait(for: \.isHittable, toEqual: true, timeout: 5))
            XCTAssertEqual(position.label, initial)
            tap("Return to session timer")
            XCTAssertTrue(app.buttons["Resume active score"].waitForExistence(timeout: 5))
            tap("Resume active score")
            XCTAssertTrue(app.buttons[initial].waitForExistence(timeout: 8))
            tap("Open scores library")
        } else {
            tap("Open scores")
        }
        tap("Try markup on a sample score")
        XCTAssertTrue(app.buttons["Page 1 of 5"].waitForExistence(timeout: 8))
        tap("Markup")
        XCTAssertTrue(app.buttons["Done"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Fine pen"].isSelected)
        XCTAssertFalse(app.buttons["Undo"].isEnabled)
        XCTAssertEqual(app.buttons["Draw with finger"].exists, tablet)
        if tablet {
            XCTAssertEqual(app.buttons["Draw with finger"].value as? String, "Off")
            app.swipeLeft()
            XCTAssertTrue(app.buttons["Previous page"].wait(for: \.isEnabled, toEqual: true, timeout: 4))
            tap("Previous page")
            tap("Draw with finger")
        }
        tap("Highlighter")
        drag()
        record("Highlighter")
        tap("Undo")
        tap("Redo")
        tap("Fine pen")
        drag()
        tap("Eraser")
        drag()
        tap("Undo")
        tap("Done")
        XCTAssertTrue(app.buttons["Page 1 of 5"].waitForExistence(timeout: 5))
        app.swipeLeft()
        XCTAssertTrue(app.buttons["Page 2 of 5"].waitForExistence(timeout: 5))
        tap("Markup")
        XCTAssertFalse(app.buttons["Undo"].isEnabled)
        tap("Next page")
        XCTAssertTrue(app.buttons["Page 3 of 5"].waitForExistence(timeout: 5))
        tap("Fine pen")
        drag()
        tap("Done")
        tap("Reload")
        XCTAssertTrue(app.buttons["Page 3 of 5"].waitForExistence(timeout: 4))
        record("Rotated page reloaded")
        tap("Preview")
        XCTAssertTrue(app.staticTexts["Flattened page 3"].waitForExistence(timeout: 4))
        record("Flattened rotated page")
        tap("Close preview")
        XCTAssertTrue(app.buttons["Close preview"].waitForNonExistence(timeout: 5))
        tap("Markup")
        let done = app.buttons["Done"].firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: 4))
        device.orientation = .landscapeLeft
        // The window rotates before the controls settle. A tap at the old
        // position can miss Markup and turn the page on the next drag.
        let window = app.windows.firstMatch
        let landscape = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            let frame = window.frame
            return frame.width > frame.height && done.exists && done.isHittable
                && done.frame.midX > frame.midX
        }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [landscape], timeout: 8), .completed)
        window.pinch(withScale: 1.8, velocity: 1)
        drag()
        record("Zoom in landscape")
        tap("Undo")
        tap("Done")
        XCTAssertTrue(app.buttons["Page 3 of 5"].waitForExistence(timeout: 5))
        tap("Close markup test")
        XCTAssertTrue(app.buttons["Try markup on a sample score"].waitForExistence(timeout: 4))
    }
#endif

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
        XCTAssertTrue(app.images["guide.AboutSession"].waitForExistence(timeout: 4))
        XCTAssertFalse(app.buttons["Sign In"].exists)
        app.buttons["Done"].tap()
        name.tap()
        name.typeText("Journal Test")
        instrument.tap()
        instrument.typeText("Double Bass")
        XCTAssertTrue(proceed.isEnabled)
        let addInstrument = app.buttons["Add"]
        XCTAssertTrue(addInstrument.wait(for: \.isHittable, toEqual: true, timeout: 4))
        addInstrument.tap()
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
    func testAudioLicencesFromAbout() {
        let app = launchHome()
        app.buttons["Open profile"].tap()
        for title in ["About Études", "Audio software licences"] {
            let link = app.buttons[title]
            for _ in 0..<16 {
                if link.isHittable { break }
                app.swipeUp()
            }
            XCTAssertTrue(link.isHittable)
            link.tap()
        }
        XCTAssertTrue(app.staticTexts["Signalsmith Stretch"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.staticTexts["Signalsmith Linear"].exists)
    }

    @MainActor
    func testIllustratedGuidesFromProfile() {
        let app = launchHome()
        func reveal(_ element: XCUIElement, slowly: Bool = false) {
            for _ in 0..<18 {
                if element.isHittable { return }
                if slowly { app.swipeUp(velocity: .slow) } else { app.swipeUp() }
            }
            XCTFail("Could not scroll to \(element)")
        }

        app.buttons["Open profile"].tap()
        let about = app.buttons["About Études"]
        reveal(about)
        about.tap()
        let previews = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'guide.'"))
        let first = app.images["guide.AboutSession"]
        XCTAssertTrue(first.waitForExistence(timeout: 4))
        XCTAssertTrue(first.label.contains("Afternoon Practice"))
        XCTAssertEqual(previews.count, 0)
        first.tap()
        XCTAssertTrue(first.isHittable)
        let tools = "The built-in tuner, metronome and drone are there when you need them. Touch and hold the metronome or drone to open its controls."
        reveal(app.staticTexts.matching(NSPredicate(format: "label == %@", tools)).firstMatch, slowly: true)
        let score = app.images["guide.AboutScore"]
        reveal(score, slowly: true)
        // A sliver of the toolbar is enough to be hittable. Include the whole score.
        let offset = score.frame.midY - app.frame.midY
        if offset > 0 {
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.88))
            start.press(forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -offset)),
                        withVelocity: .default, thenHoldForDuration: 0.3)
        }
        score.tap()
        XCTAssertTrue(score.isHittable)
        let scores = XCTAttachment(screenshot: app.screenshot())
        scores.name = "Keep scores close"
        scores.lifetime = .keepAlways
        add(scores)

        let explore = app.buttons["Explore Connected"]
        reveal(explore)
        explore.tap()
        XCTAssertTrue(app.buttons["Sign In"].waitForExistence(timeout: 4))
        let hero = app.images["guide.ConnectedHero"]
        XCTAssertTrue(hero.exists)
        XCTAssertTrue(hero.label.contains("bass headstock"))
        hero.tap()
        XCTAssertTrue(hero.isHittable)
        let example = app.buttons["guide.ConnectedAttachmentPrivacy"]
        reveal(example, slowly: true)
        XCTAssertEqual(previews.count, 1)
        example.tap()
        let firstTake = app.buttons["Share take 1 with followers"]
        XCTAssertTrue(firstTake.waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["Next illustration"].exists)
        XCTAssertFalse(app.buttons["Previous illustration"].exists)
        app.buttons["Use take 1 as preview"].tap()
        XCTAssertTrue(app.buttons["Remove take 1 as preview"].exists)
        XCTAssertTrue(firstTake.exists, "The preview must not change who sees the recording.")
        firstTake.tap()
        XCTAssertTrue(app.buttons["Make take 1 private"].exists)
        app.buttons["Done"].tap()
        let proceed = app.buttons["Continue"]
        reveal(proceed)
        XCTAssertTrue(proceed.isHittable)
    }

    @MainActor
    func testHomeToolSpacing() throws {
        let app = launchHome(extra: [
            "-appSettings_showDroneStrip", "YES", "-appSettings_showMetronomeStrip", "YES",
            "-appSettings_showStreaksAndTotals", "NO", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryL",
            "-appSettings_showManuscript", "YES", "-appSettings_showToolLabels", "YES"
        ])
        let write = app.buttons["button.writeThought"]
        let log = app.buttons["button.logSession"]
        try XCTSkipUnless(write.exists && log.exists, "Needs an idle simulator journal.")
        let details = app.buttons["music.note"]
        let tools = [details, app.buttons["Start metronome"], app.buttons["button.timer"],
                     app.buttons["Manuscript"], write, log]
        func checkRows() {
            let boxes = tools.map(\.frame)
            for (upper, lower) in zip(boxes, boxes.dropFirst()) {
                let gap = lower.minY - upper.maxY
                if app.frame.height >= 812 && abs(upper.height - 62) < 0.5 {
                    XCTAssertEqual(gap, 43, accuracy: 1)
                } else {
                    XCTAssertGreaterThanOrEqual(gap, 29)
                }
            }
            XCTAssertTrue(log.isHittable)
        }
        if app.frame.height > app.frame.width { checkRows() }
        if min(app.frame.height, app.frame.width) >= 834 {
            let original = XCUIDevice.shared.orientation
            defer { XCUIDevice.shared.orientation = original == .unknown ? .portrait : original }
            XCUIDevice.shared.orientation = .landscapeLeft
            // The window rotates before the individual controls finish moving.
            let centred = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
                let size = app.frame
                return size.width > size.height && abs(details.frame.minY - (size.maxY - log.frame.maxY)) < 1
            }, object: nil)
            XCTAssertEqual(XCTWaiter.wait(for: [centred], timeout: 5), .completed)
            checkRows()
            let start = details.frame
            if !app.buttons["Change activity"].exists { details.tap() }
            XCTAssertEqual(app.buttons["Change activity"].frame.midY, start.midY, accuracy: 1)
            details.tap()
            XCTAssertEqual(details.frame.minY, start.minY, accuracy: 1)
        }
    }

    @MainActor
    func testAudioDotAndTriangleToggleOnePanelWithLabelsHidden() throws {
        let app = launchHome(extra: ["-appSettings_showToolLabels", "NO"])
        try XCTSkipUnless(app.buttons["button.writeThought"].exists, "Needs an idle simulator journal.")
        let audio = app.buttons["Audio"]
        XCTAssertTrue(audio.isHittable)
        let centre = audio.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        let open = app.buttons["button.openAudio"]

        centre.withOffset(CGVector(dx: -8, dy: 0)).tap()
        XCTAssertTrue(open.wait(for: \.isHittable, toEqual: true, timeout: 4))
        XCTAssertTrue(app.buttons["Start recording"].isEnabled)
        centre.withOffset(CGVector(dx: 8, dy: 0)).tap()
        XCTAssertTrue(open.waitForNonExistence(timeout: 4))
        XCTAssertFalse(app.buttons["Finish"].exists)
    }

    @MainActor
    func testOpenAudioDoesNotRequireMicrophoneOrTiming() throws {
        let app = launchHome()
        let idle = app.buttons["button.writeThought"]
        try XCTSkipUnless(idle.exists, "Needs an idle simulator journal.")
        app.buttons["Audio"].tap()
        let open = app.buttons["button.openAudio"]
        XCTAssertTrue(open.wait(for: \.isHittable, toEqual: true, timeout: 4))
        XCTAssertTrue(app.buttons["Start recording"].isEnabled)
        open.tap()
        #if DEBUG && !SYNCTEST
        if UIDevice.current.userInterfaceIdiom == .phone {
            XCTAssertTrue(app.buttons["Apple Music"].waitForExistence(timeout: 4))
            app.buttons["Files"].tap()
        }
        #endif
        let cancel = app.buttons["Cancel"].firstMatch
        // Files runs out of process and can take longer on a fresh simulator.
        XCTAssertTrue(cancel.wait(for: \.isHittable, toEqual: true, timeout: 20))
        cancel.tap()
        XCTAssertTrue(open.wait(for: \.isHittable, toEqual: true, timeout: 4))
        XCTAssertTrue(idle.exists)
        XCTAssertFalse(app.buttons["Finish"].exists)
    }

    #if DEBUG && !SYNCTEST
    @MainActor
    func testAppleMusicOpensWithoutStartingTimerAndReturnsToRecorder() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .phone, "iPhone experiment only.")
        let app = launchHome()
        try XCTSkipUnless(app.buttons["button.writeThought"].exists, "Needs an idle simulator journal.")
        app.buttons["Audio"].tap()
        let open = app.buttons["button.openAudio"]
        XCTAssertTrue(open.waitForExistence(timeout: 4))
        open.tap()
        app.buttons["Apple Music"].tap()
        let system = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        if system.alerts.firstMatch.waitForExistence(timeout: 2) {
            throw XCTSkip("Set media library permission on the test simulator first.")
        }
        let close = app.buttons["Close"].firstMatch
        XCTAssertTrue(close.waitForExistence(timeout: 6))
        if app.searchFields.firstMatch.exists {
            XCTAssertTrue(app.buttons["Catalogue"].exists)
            app.buttons["My Library"].tap()
            XCTAssertTrue(app.searchFields.firstMatch.exists)
        } else {
            XCTAssertTrue(app.staticTexts["Music access is off"].waitForExistence(timeout: 5))
        }
        close.tap()
        XCTAssertTrue(open.wait(for: \.isHittable, toEqual: true, timeout: 5))
        XCTAssertTrue(app.buttons["Start recording"].isEnabled)
        XCTAssertFalse(app.buttons["Finish"].exists)
    }
    #endif

    private func silentWAV() throws -> URL {
        let source = FileManager.default.temporaryDirectory.appendingPathComponent("Listening check \(UUID().uuidString.prefix(6)).wav")
        addTeardownBlock { try? FileManager.default.removeItem(at: source) }
        do {
            let format = try XCTUnwrap(AVAudioFormat(standardFormatWithSampleRate: 8000, channels: 1))
            let buffer = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 96000))
            buffer.frameLength = buffer.frameCapacity
            buffer.floatChannelData?[0].update(repeating: 0, count: Int(buffer.frameLength))
            try AVAudioFile(forWriting: source, settings: format.settings).write(from: buffer)
        }
        return source
    }

    @MainActor
    func testWheelOnVideoFromPhotoLibrary() throws {
        let app = launchHome()
        try XCTSkipUnless(app.buttons["button.writeThought"].exists, "Needs an idle simulator journal.")
        app.buttons["button.writeThought"].tap()
        let picker = app.buttons["photo.stack"]
        XCTAssertTrue(picker.waitForExistence(timeout: 6))
        picker.tap()
        let movie = app.images.matching(NSPredicate(format: "label BEGINSWITH[c] 'video, thirty seconds,'")).firstMatch
        try XCTSkipUnless(movie.waitForExistence(timeout: 6), "Seed the simulator with a 30-second test video.")
        app.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: movie.frame.midX, dy: movie.frame.midY)).tap()
        let poster = app.images["play.circle.fill"].firstMatch
        XCTAssertTrue(poster.waitForExistence(timeout: 6))
        poster.tap()
        let speed = app.buttons["Playback speed"]
        XCTAssertTrue(speed.waitForExistence(timeout: 6))
        speed.tap()
        app.buttons["Decrease speed"].tap()
        XCTAssertEqual(speed.value as? String, "0.95 times")
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "Video wheel"
        shot.lifetime = .keepAlways
        add(shot)
        app.buttons["Play"].tap()
        if speed.waitForNonExistence(timeout: 2) {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4)).tap()
        }
        XCTAssertTrue(speed.wait(for: \.isHittable, toEqual: true, timeout: 3))
        if !app.buttons["Decrease speed"].exists { speed.tap() }
        app.buttons["0.75×"].tap()
        XCTAssertFalse(app.buttons["Decrease speed"].waitForNonExistence(timeout: 3.4))
        app.buttons["Increase speed"].tap()
        XCTAssertEqual(speed.value as? String, "0.8 times")
        XCTAssertTrue(app.buttons["Pause"].exists)
        let original = XCUIDevice.shared.orientation
        defer { XCUIDevice.shared.orientation = original == .unknown ? .portrait : original }
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(app.buttons["1×"].wait(for: \.isHittable, toEqual: true, timeout: 4))
        app.buttons["1×"].tap()
        XCTAssertEqual(speed.value as? String, "1 times")
        let landscape = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        landscape.name = "Landscape video wheel"
        landscape.lifetime = .keepAlways
        add(landscape)
    }

    @MainActor
    func testWheelDuringPlaybackAndAcrossOneTimes() throws {
        let app = launchHome()
        let source = try silentWAV()
        app.open(source)
        let speed = app.buttons["Playback speed"]
        let wheel = app.descendants(matching: .any)["Speed wheel"].firstMatch
        XCTAssertTrue(speed.waitForExistence(timeout: 10))
        speed.tap()
        XCTAssertTrue(wheel.waitForExistence(timeout: 4))
        wheel.coordinate(withNormalizedOffset: CGVector(dx: 0.5 - 2 / 12.4, dy: 0.5)).tap()
        XCTAssertEqual(speed.value as? String, "0.9 times")
        app.buttons["0.75×"].tap()
        app.buttons["Increase speed"].tap()
        app.buttons["Increase speed"].tap()
        XCTAssertEqual(speed.value as? String, "0.85 times")
        XCTAssertTrue(app.buttons["Play"].exists, "Changing speed must not start playback")
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "Speed wheel"
        shot.lifetime = .keepAlways
        add(shot)
        app.buttons["Play"].tap()
        XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: 4))
        if !wheel.exists { speed.tap() }
        XCTAssertTrue(wheel.waitForExistence(timeout: 4))
        let centre = wheel.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        let target = centre.withOffset(CGVector(dx: -wheel.frame.width * 2 / 12.4, dy: 0))
        centre.press(forDuration: 0.12, thenDragTo: target, withVelocity: .slow, thenHoldForDuration: 0.1)
        XCTAssertEqual(speed.value as? String, "0.95 times")
        app.buttons["Increase speed"].tap()
        XCTAssertEqual(speed.value as? String, "1 times")
        app.buttons["Increase speed"].tap()
        XCTAssertEqual(speed.value as? String, "1.05 times")
        XCTAssertTrue(app.buttons["Pause"].exists)
        app.buttons["Decrease speed"].tap()
        app.buttons["Decrease speed"].tap()
        XCTAssertEqual(speed.value as? String, "0.95 times")
        speed.tap()
        XCTAssertTrue(wheel.waitForNonExistence(timeout: 3))
        app.buttons["Pause"].tap()
    }

    @MainActor
    func testOpeningAudioDocumentGoesToPausedPlayerAndUntimedEditor() throws {
        let app = launchHome()
        try XCTSkipUnless(app.buttons["button.writeThought"].exists, "Needs an idle simulator journal.")
        let source = try silentWAV()
        app.terminate()
        app.open(source)
        let keep = app.buttons["button.keepAudio"]
        XCTAssertTrue(keep.waitForExistence(timeout: 10))
        XCTAssertEqual(keep.label, "Save…")
        XCTAssertTrue(app.buttons["Play"].exists)
        XCTAssertEqual(app.buttons["Playback speed"].value as? String, "1 times")
        app.buttons["Playback speed"].tap()
        app.buttons["0.75×"].tap()
        XCTAssertEqual(app.buttons["Playback speed"].value as? String, "0.75 times")
        app.buttons["Play"].tap()
        let pause = app.buttons["Pause"]
        XCTAssertTrue(pause.waitForExistence(timeout: 4))
        pause.tap()
        let loop = app.buttons["Loop"]
        XCTAssertTrue(loop.wait(for: \.isEnabled, toEqual: true, timeout: 4))
        loop.tap()
        app.buttons["Set start"].tap()
        app.buttons["Skip forward 10 seconds"].tap()
        app.buttons["Set end"].tap()
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "Opened audio with loop"
        shot.lifetime = .keepAlways
        add(shot)
        keep.tap()
        XCTAssertTrue(app.buttons["button.saveThought"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Finish"].exists)
        app.buttons["Cancel"].firstMatch.tap()
        XCTAssertTrue(keep.wait(for: \.isHittable, toEqual: true, timeout: 5))
        XCTAssertTrue(app.buttons["Play"].exists)
        keep.tap()
        let save = app.buttons["button.saveThought"]
        XCTAssertTrue(save.wait(for: \.isEnabled, toEqual: true, timeout: 5))
        save.tap()
        let view = app.buttons["View the saved thought"]
        XCTAssertTrue(view.waitForExistence(timeout: 8))
        view.tap()
        let clip = app.buttons["Open audio clip \(source.deletingPathExtension().lastPathComponent)"]
        XCTAssertTrue(clip.waitForExistence(timeout: 5))
        clip.tap()
        let clear = app.buttons["Clear loop"]
        XCTAssertTrue(clear.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Play"].exists)
        XCTAssertEqual(app.buttons["Playback speed"].value as? String, "1 times")
        XCTAssertTrue(loop.exists)
        loop.tap()
        XCTAssertTrue(app.buttons["Looping"].exists)
        app.buttons["Playback speed"].tap()
        app.buttons["0.5×"].tap()
        if app.buttons["Play"].exists { app.buttons["Play"].tap() }
        XCTAssertTrue(pause.waitForExistence(timeout: 4))
        pause.tap()
        app.buttons["Looping"].tap()
        XCTAssertTrue(clear.isEnabled)
        clear.tap()
        app.buttons["Close attachment"].tap()
        XCTAssertTrue(clip.wait(for: \.isHittable, toEqual: true, timeout: 4))
        clip.tap()
        XCTAssertTrue(loop.wait(for: \.isEnabled, toEqual: true, timeout: 5))
        XCTAssertFalse(clear.exists)
        XCTAssertTrue(FileManager.default.fileExists(atPath: source.path))
    }

    @MainActor
    func testOpeningAudioWithPausedTimerAttachesOnceToReview() throws {
        let app = launchHome()
        try XCTSkipUnless(app.buttons["button.writeThought"].exists, "Needs an idle simulator journal.")
        let source = try silentWAV()
        app.buttons["button.timer"].tap()
        XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: 4))
        app.buttons["Pause"].tap()
        XCTAssertTrue(app.buttons["Finish"].exists)
        app.open(source)
        let keep = app.buttons["button.keepAudio"]
        XCTAssertTrue(keep.waitForExistence(timeout: 10))
        XCTAssertEqual(keep.label, "Attach")
        app.buttons["Play"].tap()
        keep.tap()
        // The button is disabled while the staging write is in flight too.
        let attached = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label CONTAINS %@", "Attached"),
                                                 object: keep)
        wait(for: [attached], timeout: 8)
        XCTAssertFalse(keep.isEnabled)
        XCTAssertTrue(app.buttons["Pause"].exists)
        app.buttons["Close recording"].tap()
        let finish = app.buttons["Finish"]
        XCTAssertTrue(finish.waitForExistence(timeout: 4))
        XCTAssertFalse(app.buttons["Pause"].exists)
        finish.tap()
        let clip = app.buttons["Open audio clip \(source.deletingPathExtension().lastPathComponent)"]
        XCTAssertTrue(clip.waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons.matching(identifier: clip.label).count, 1)
        app.buttons["button.saveSession"].tap()
        XCTAssertTrue(app.buttons["Open Home"].waitForExistence(timeout: 8))
        app.buttons["Open Home"].tap()
        XCTAssertTrue(app.buttons["button.writeThought"].waitForExistence(timeout: 5))
        XCTAssertTrue(FileManager.default.fileExists(atPath: source.path))
    }

    @MainActor
    func testStartingTimerKeepsCaptureRowInPlace() throws {
        let app = launchHome(extra: ["-appSettings_showToolLabels", "NO",
                                     "-appSettings_showMetronomeStrip", "YES"])
        let idle = app.buttons["button.writeThought"]
        try XCTSkipUnless(idle.exists, "Needs an idle simulator journal.")
        let timer = app.buttons["button.timer"]
        let before = timer.frame.midY
        timer.tap()
        XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: 5))
        XCTAssertEqual(timer.frame.midY, before, accuracy: 1)
        app.buttons["Reset"].tap()
        XCTAssertTrue(idle.waitForExistence(timeout: 5))
        XCTAssertEqual(timer.frame.midY, before, accuracy: 1)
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
    func testHomeListKeepsWritingAboveKeyboard() throws {
        let app = launchHome(extra: ["-appSettings_showTasksPad", "YES", "-appSettings_showToolLabels", "NO"])
        let show = app.buttons["Show list"]
        if show.exists { show.tap() }
        let addLine = app.buttons["Add line"]
        XCTAssertTrue(addLine.waitForExistence(timeout: 4))
        if !addLine.isHittable { app.swipeUp(velocity: .slow) }
        let keyboard = app.keyboards.firstMatch
        func insert(_ kind: String) {
            addLine.tap()
            // Include the menu subtitle to distinguish it from existing List lines.
            let choice = app.buttons[kind]
            XCTAssertTrue(choice.wait(for: \.isHittable, toEqual: true, timeout: 4))
            choice.tap()
        }
        insert("Heading or note, Organise items or add instructions")
        try XCTSkipUnless(waitForKeyboard(keyboard, in: app), "Needs the software keyboard.")
        app.typeText("Warm up")
        XCTAssertTrue(waitForKeyboard(keyboard, in: app))
        XCTAssertTrue(addLine.wait(for: \.isHittable, toEqual: true, timeout: 3))
        XCTAssertLessThan(addLine.frame.maxY, keyboard.frame.minY)

        // Keep typing without dismissing the keyboard or moving the page by hand.
        insert("Item, An item to tick off")
        XCTAssertTrue(waitForKeyboard(keyboard, in: app))
        let item = "Melodic minor scale arpeggios around the cycle, slowly at first. Quartet rehearsal on Saturday"
        let row = app.buttons.matching(identifier: "Actions for \(item)")
        let count = row.count
        app.typeText(item)
        XCTAssertTrue(waitForKeyboard(keyboard, in: app))
        XCTAssertEqual(row.count, count + 1)
        // The action row is below the entire wrapping field. A visible first
        // line alone would miss a cursor hidden by the keyboard.
        XCTAssertTrue(addLine.wait(for: \.isHittable, toEqual: true, timeout: 3))
        XCTAssertLessThan(addLine.frame.maxY, keyboard.frame.minY)
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "Wrapped item"
        shot.lifetime = .keepAlways
        add(shot)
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

    #if DEBUG && !SYNCTEST
    @MainActor
    func testYearKeepsMonthlyDetailsWithTotalsOffAndOn() {
        // Both launches read the same single session under a simulator-only owner.
        let owner = "year-visibility-\(UUID().uuidString)"
        for setting in ["NO", "YES"] {
            let app = launchHome(extra: ["-Debug.currentUserIDOverride", owner,
                                         "-appSettings_showStreaksAndTotals", setting])
            if setting == "NO" {
                app.buttons["button.logSession"].tap()
                app.buttons["picker.duration"].tap()
                app.pickerWheels.element(boundBy: 1).adjust(toPickerWheelValue: "25 min")
                app.buttons["button.collapseDetails"].tap()
                app.buttons["button.saveSession"].tap()
            } else {
                app.buttons["Open Journal"].tap()
            }
            let year = app.buttons["Year"]
            XCTAssertTrue(year.waitForExistence(timeout: 6))
            year.tap()
            let total = app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", "[0-9]{4} · 25m")).firstMatch
            XCTAssertTrue(total.waitForExistence(timeout: 5))
            let month = app.buttons.matching(NSPredicate(format: "label CONTAINS '25m' AND label CONTAINS '1 session'")).firstMatch
            XCTAssertTrue(month.waitForExistence(timeout: 5))
            month.tap()
            XCTAssertTrue(app.buttons["Month"].isSelected)
            let summary = app.staticTexts.matching(NSPredicate(format: "label ENDSWITH '25m so far'")).firstMatch
            XCTAssertEqual(summary.exists, setting == "YES")
            app.terminate()
        }
    }
    #endif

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
