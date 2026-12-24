import XCTest

final class FirstRunTests: XCTestCase {
    @MainActor
    private func launch(_ args: [String] = [], reset: Bool = true) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-noSplash", "YES", "-demoPlace", "", "-firstRun", "YES"] + (reset ? ["-firstRunReset", "YES"] : []) + args
        app.launch()
        return app
    }

    @MainActor
    private func text(_ app: XCUIApplication, _ words: String) -> XCUIElement { app.staticTexts[words] }

    /// The primary button, once the screen it belongs to has settled.
    @MainActor
    private func goOn(_ app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        let go = app.buttons["first.go"]
        XCTAssertTrue(go.waitForExistence(timeout: 3), file: file, line: line)
        Thread.sleep(forTimeInterval: 0.6)
        XCTAssertTrue(go.isHittable, file: file, line: line)
        go.tap()
        Thread.sleep(forTimeInterval: 0.8)
    }

    @MainActor
    private func type(_ app: XCUIApplication, _ words: String) {
        let field = app.textFields["first.field"]
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 0.5)
        field.typeText(words)
    }

    @MainActor
    private func chip(_ app: XCUIApplication, _ title: String) {
        XCTAssertTrue(app.buttons[title].waitForExistence(timeout: 3), title)
        app.buttons[title].tap()
    }

    /// From the invitation to the photo screen.
    @MainActor
    private func answer(_ app: XCUIApplication, gender: String, orientation: String) {
        XCTAssertTrue(text(app, "Someone invited you to Nah?").waitForExistence(timeout: 5))
        goOn(app)
        XCTAssertFalse(app.buttons["first.go"].exists)  // no answer yet
        type(app, "Kim")
        goOn(app)
        chip(app, gender)
        goOn(app)
    }

    @MainActor
    private func share(_ app: XCUIApplication) {
        // The slow beat has no button and moves on by itself.
        XCTAssertTrue(text(app, "Hey Kim, great to have you here.").waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["first.go"].exists)
        XCTAssertFalse(app.buttons["page.back"].exists)
        app.tap()
        app.swipeLeft()
        XCTAssertTrue(text(app, "Hey Kim, great to have you here.").exists)
        let words = app.descendants(matching: .any)["first.words"].firstMatch
        XCTAssertTrue(words.waitForExistence(timeout: 8))
        Thread.sleep(forTimeInterval: 0.8)
        words.typeText("I start on Monday.")
        goOn(app)
    }

    /// The feed with your first moment on top, then your page.
    @MainActor
    private func land(_ app: XCUIApplication) -> XCUIElement {
        let mine = app.staticTexts["I start on Monday."]
        XCTAssertTrue(app.buttons["plus"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 2)
        XCTAssertTrue(mine.isHittable)
        XCTAssertLessThan(mine.frame.minY, app.staticTexts["Made it home. Snow on the Ku'damm, soup on the stove."].frame.minY)
        XCTAssertFalse(app.staticTexts["Passed. First try."].exists)  // you are new here
        app.buttons["header.you"].tap()
        let head = app.descendants(matching: .any)["page.head"].firstMatch
        XCTAssertTrue(head.waitForExistence(timeout: 3))
        return head
    }

    @MainActor
    func testAllTheWayThroughWithAnswersAndOwnWords() {
        let app = launch(["-demoFace", "face-maya"])
        answer(app, gender: "Woman", orientation: "")
        XCTAssertTrue(app.buttons["she/her"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["she/her"].isSelected)
        goOn(app)
        chip(app, "In my own words")
        XCTAssertFalse(app.buttons["first.go"].exists)
        type(app, "Whoever makes me laugh")
        goOn(app)
        share(app)
        XCTAssertTrue(app.buttons["first.photo.choose"].waitForExistence(timeout: 3))
        app.buttons["first.photo.choose"].tap()
        XCTAssertTrue(app.buttons["first.photo.use"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["first.photo.another"].exists)
        app.buttons["first.photo.use"].tap()
        let head = land(app)
        XCTAssertTrue(head.label.hasPrefix("Kim. Woman, she/her, Whoever makes me laugh"), head.label)

        // From the next start on the mock is whole again, with your name and your first moment quoted.
        app.terminate()
        let again = launch(reset: false)
        XCTAssertTrue(again.staticTexts["I start on Monday."].waitForExistence(timeout: 5))
        XCTAssertTrue(again.staticTexts["Passed. First try."].exists || again.buttons["song.2"].exists)
        again.buttons["header.you"].tap()
        let whole = again.descendants(matching: .any)["page.head"].firstMatch
        XCTAssertTrue(whole.waitForExistence(timeout: 3))
        XCTAssertTrue(whole.label.contains("I start on Monday."), whole.label)
    }

    @MainActor
    func testAllTheWayWithRatherNotTellAndNotNow() {
        let app = launch()
        answer(app, gender: "Rather not tell", orientation: "")
        XCTAssertTrue(app.buttons["she/her"].waitForExistence(timeout: 3))
        for p in ["she/her", "he/him", "they/them", "Rather not tell"] { XCTAssertFalse(app.buttons[p].isSelected, p) }
        chip(app, "Rather not tell")
        goOn(app)
        chip(app, "Rather not tell")
        goOn(app)
        share(app)
        XCTAssertTrue(app.buttons["first.photo.skip"].waitForExistence(timeout: 3))
        app.buttons["first.photo.skip"].tap()
        XCTAssertEqual(land(app).label, "Kim")  // no caption line, and no quote while it is the only moment
    }

    @MainActor
    func testGoingBackAndChangingTheGender() {
        let app = launch()
        answer(app, gender: "Woman", orientation: "")
        XCTAssertTrue(app.buttons["she/her"].waitForExistence(timeout: 3))
        app.buttons["page.back"].tap()
        chip(app, "Man")
        goOn(app)
        XCTAssertTrue(app.buttons["he/him"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["he/him"].isSelected)
        // Your own choice stays.
        chip(app, "they/them")
        app.buttons["page.back"].tap()
        chip(app, "Woman")
        goOn(app)
        XCTAssertTrue(app.buttons["they/them"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["they/them"].isSelected)
    }

    @MainActor
    func testLeavingHalfwayResumes() {
        let app = launch()
        answer(app, gender: "Man", orientation: "")
        XCTAssertTrue(app.buttons["he/him"].waitForExistence(timeout: 3))
        app.terminate()
        let again = launch(reset: false)
        XCTAssertTrue(text(again, "Which pronouns should people use for you?").waitForExistence(timeout: 5))
        XCTAssertTrue(again.buttons["he/him"].isSelected)
        goOn(again)
        chip(again, "Queer")
        goOn(again)
        XCTAssertTrue(text(again, "Hey Kim, great to have you here.").waitForExistence(timeout: 3))
        again.terminate()
        let third = launch(reset: false)  // from the slow beat on it is the real question
        XCTAssertTrue(third.descendants(matching: .any)["first.words"].firstMatch.waitForExistence(timeout: 3))
    }

    @MainActor
    func testReduceMotion() {
        let app = launch(["-reduceMotionDemo", "YES"])
        answer(app, gender: "Woman", orientation: "")
        goOn(app)
        chip(app, "Gay")
        goOn(app)
        share(app)
        app.buttons["first.photo.skip"].tap()
        _ = land(app)
    }

    /// At the largest text size every screen still has its button within reach.
    @MainActor
    func testTheButtonStaysReachableAtTheLargestTextSize() {
        let app = launch(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        goOn(app)
        type(app, "Kim")
        goOn(app)
        app.swipeUp()
        for title in ["Rather not tell"] { chip(app, title) }
        goOn(app)
    }

    /// The field for your own words stays above the button, on the screen with the most chips.
    @MainActor
    func testOwnWordsStayAboveTheButton() {
        for size in ["L", "XL", "XXXL"] {
            let app = launch(["-firstRunStep", "4", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategory" + size])
            XCTAssertTrue(app.buttons["In my own words"].waitForExistence(timeout: 5))
            Thread.sleep(forTimeInterval: 0.8)
            if !app.buttons["In my own words"].isHittable { app.swipeUp() }
            app.buttons["In my own words"].tap()
            type(app, "Whoever makes me laugh")
            Thread.sleep(forTimeInterval: 0.8)
            let field = app.textFields["first.field"].frame, go = app.buttons["first.go"].frame
            XCTAssertLessThanOrEqual(field.maxY, go.minY, size)
            let shot = XCTAttachment(screenshot: app.screenshot())
            (shot.name, shot.lifetime) = ("own-" + size, .keepAlways)
            add(shot)
            app.terminate()
        }
    }

    @MainActor
    func testTheNameStopsAtFiftyCharacters() {
        let app = launch(["-firstRunStep", "1"])
        let field = app.textFields["first.field"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 0.8)
        field.typeText(String(repeating: "x", count: 60))  // after the demo's "Kim"
        goOn(app)
        chip(app, "Woman")
        for _ in 0..<3 { goOn(app) }  // gender, pronouns, and the sexuality the demo declined
        let greeting = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Hey Kim'")).firstMatch
        XCTAssertTrue(greeting.waitForExistence(timeout: 3))
        XCTAssertEqual(greeting.label, "Hey Kim\(String(repeating: "x", count: 47)), great to have you here.")
    }

    @MainActor
    func testAPhotoThatLoadsAfterNotNowIsDropped() {
        let app = launch(["-firstRunStep", "7", "-demoPick", "late"])
        XCTAssertTrue(app.buttons["first.photo.choose"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 0.8)
        app.buttons["first.photo.choose"].tap()
        app.buttons["first.photo.skip"].tap()
        XCTAssertTrue(app.buttons["plus"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 2)
        app.terminate()
        let again = launch(reset: false)
        XCTAssertTrue(again.buttons["plus"].waitForExistence(timeout: 5))
        XCTAssertFalse(again.buttons["first.photo.skip"].exists)
        XCTAssertFalse(again.buttons["first.photo.use"].exists)
    }

    /// One, three and ten lines on the real question stay above the button; the pictures show whether the first line is whole.
    @MainActor
    func testTheWordsStayAboveTheButton() {
        for (size, lines) in [("XXXL", 1), ("XXXL", 3), ("XXXL", 10)] {
            let app = launch(["-firstRunStep", "6", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategory" + size])
            let words = app.descendants(matching: .any)["first.words"].firstMatch
            XCTAssertTrue(words.waitForExistence(timeout: 5))
            Thread.sleep(forTimeInterval: 1)
            // The demo's words are three lines; the cursor stands at their end.
            if lines == 1 { words.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 40)) }
            if lines == 10 { words.typeText(String(repeating: "\nThen more.", count: 7)) }
            if lines == 3 { words.typeText(" Yes.") }
            Thread.sleep(forTimeInterval: 1)
            XCTAssertLessThanOrEqual(words.frame.maxY, app.buttons["first.go"].frame.minY, "\(lines)")
            print("CHK words", lines, words.frame, app.buttons["first.go"].frame, app.keyboards.firstMatch.frame)
            let shot = XCTAttachment(screenshot: app.screenshot())
            (shot.name, shot.lifetime) = ("words-\(lines)", .keepAlways)
            add(shot)
            app.terminate()
        }
    }
}
