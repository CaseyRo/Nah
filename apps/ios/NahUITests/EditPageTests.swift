import XCTest

final class EditPageTests: XCTestCase {
    /// Step 8 is a finished first run: Kim, Non-binary, they/them, sexuality declined, no pictures unless named.
    @MainActor
    private func launch(_ args: [String] = [], profile: Bool = true) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-noSplash", "YES", "-demoPlace", "", "-firstRun", "YES"] + (profile ? ["-firstRunReset", "YES", "-firstRunStep", "8"] : []) + args
        app.launch()
        return app
    }

    @MainActor
    private func any(_ app: XCUIApplication, _ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    @MainActor
    private func tap(_ app: XCUIApplication, _ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let element = app.buttons[id].firstMatch
        XCTAssertTrue(element.waitForExistence(timeout: 5), id, file: file, line: line)
        Thread.sleep(forTimeInterval: 0.6)
        element.tap()
    }

    @MainActor
    private func openEdit(_ app: XCUIApplication) {
        XCTAssertTrue(app.buttons["plus"].waitForExistence(timeout: 10))
        Thread.sleep(forTimeInterval: 1.5)  // right after an installation the first tap can be lost
        tap(app, "header.you")
        tap(app, "page.edit")
        XCTAssertTrue(app.buttons["edit.done"].waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 0.8)
    }

    @MainActor
    private func keep(_ app: XCUIApplication, _ name: String) {
        Thread.sleep(forTimeInterval: 0.8)
        let shot = XCTAttachment(screenshot: app.screenshot())
        (shot.name, shot.lifetime) = (name, .keepAlways)
        add(shot)
    }

    /// Name and gender to something else, from Edit's two rows.
    @MainActor
    private func change(_ app: XCUIApplication) {
        tap(app, "edit.row.Name")
        let field = app.textFields["first.field"]
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["first.go"].exists)
        Thread.sleep(forTimeInterval: 0.8)
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 3) + "Ada")
        tap(app, "page.back")
        tap(app, "edit.row.Gender")
        XCTAssertTrue(app.buttons["Non-binary"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["Non-binary"].isSelected)
        XCTAssertFalse(app.buttons["first.go"].exists)
        tap(app, "Woman")
        tap(app, "page.back")
        XCTAssertTrue(app.buttons["Gender, Woman"].waitForExistence(timeout: 3))
    }

    @MainActor
    func testChangeCancelDoneAndRestart() {
        let app = launch()
        openEdit(app)
        change(app)
        tap(app, "edit.cancel")
        XCTAssertTrue(app.staticTexts["Discard your changes?"].waitForExistence(timeout: 3))
        keep(app, "question")
        tap(app, "edit.keep")
        XCTAssertTrue(app.buttons["Name, Ada"].exists)
        // A swipe down asks too.
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.13)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6)))
        XCTAssertTrue(app.staticTexts["Discard your changes?"].waitForExistence(timeout: 3))
        tap(app, "edit.discard")
        let head = any(app, "page.head")
        XCTAssertTrue(head.waitForExistence(timeout: 3))
        XCTAssertTrue(head.label.hasPrefix("Kim. Non-binary, they/them"), head.label)

        tap(app, "page.edit")
        change(app)
        tap(app, "edit.done")
        Thread.sleep(forTimeInterval: 1)
        XCTAssertTrue(head.label.hasPrefix("Ada. Woman, they/them"), head.label)
        keep(app, "page-after")
        tap(app, "page.back")
        tap(app, "header.circle")
        keep(app, "ring-after")
        app.terminate()

        let again = launch(["-firstRunStep", "99"], profile: false)
        tap(again, "header.you")
        let after = any(again, "page.head")
        XCTAssertTrue(after.waitForExistence(timeout: 3))
        XCTAssertTrue(after.label.hasPrefix("Ada. Woman, they/them"), after.label)
    }

    /// Cancel with nothing changed just closes, and an emptied name goes back to the old one.
    @MainActor
    func testNothingChangedClosesAtOnce() {
        let app = launch()
        openEdit(app)
        tap(app, "edit.row.Name")
        let field = app.textFields["first.field"]
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 0.8)
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 3))
        tap(app, "page.back")
        XCTAssertTrue(app.buttons["Name, Kim"].waitForExistence(timeout: 3))
        // The pronouns you already have, tapped again or come back to, are no change.
        tap(app, "edit.row.Pronouns")
        tap(app, "they/them")
        tap(app, "she/her")
        tap(app, "they/them")
        tap(app, "page.back")
        tap(app, "edit.cancel")
        XCTAssertTrue(app.buttons["page.edit"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["edit.done"].exists)
    }

    @MainActor
    func testAddAndRemoveAHeaderPhoto() {
        let app = launch(["-demoPhoto", "YES"])
        openEdit(app)
        XCTAssertEqual(app.buttons["edit.header"].label, "Add a header photo")
        keep(app, "edit-nothing")
        tap(app, "edit.header")
        XCTAssertFalse(app.buttons["Remove"].exists)
        tap(app, "Choose a photo")
        XCTAssertEqual(app.buttons["edit.header"].label, "Header photo")
        tap(app, "edit.done")
        Thread.sleep(forTimeInterval: 1)
        keep(app, "page-with-header")
        tap(app, "page.edit")
        tap(app, "edit.header")
        tap(app, "Remove")
        XCTAssertEqual(app.buttons["edit.header"].label, "Add a header photo")
        tap(app, "edit.done")
        XCTAssertTrue(app.buttons["page.edit"].waitForExistence(timeout: 3))
        keep(app, "page-without-header")
    }

    @MainActor
    func testAHeaderPhotoThatDoesNotLoadSaysSoUnderTheFace() {
        let app = launch(["-demoPick", "broken"])
        openEdit(app)
        tap(app, "edit.header")
        tap(app, "Choose a photo")
        let line = any(app, "edit.failed")
        XCTAssertTrue(line.waitForExistence(timeout: 5))
        XCTAssertGreaterThanOrEqual(line.frame.minY, app.buttons["edit.face"].frame.maxY)
        keep(app, "header-failed")
    }

    /// At a large text size the form scrolls: the swipe that brings it back to its top is not the one that closes it.
    @MainActor
    func testScrollingBackUpAtALargeSizeKeepsEditOpen() {
        let app = launch(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        openEdit(app)
        func drag(_ from: CGFloat, _ to: CGFloat) {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: from))
                .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: to)))
            Thread.sleep(forTimeInterval: 1.5)
        }
        let header = app.buttons["edit.header"]
        let top = header.frame.minY
        drag(0.6, 0.4)
        XCTAssertLessThan(header.frame.minY, top, "the form scrolled")
        drag(0.27, 0.75)
        XCTAssertTrue(app.buttons["edit.done"].exists)
        XCTAssertEqual(header.frame.minY, top, accuracy: 1)
    }

    /// Run again from a feed that was scrolled down, the face still lands at the top.
    @MainActor
    func testTheFirstRunAgainLandsFromAScrolledFeed() {
        let app = launch(["-demoFace", "face-maya"])
        XCTAssertTrue(app.buttons["plus"].waitForExistence(timeout: 10))
        app.swipeUp()
        app.swipeUp()
        openEdit(app)
        tap(app, "edit.again")
        for _ in 0..<4 { tap(app, "first.go") }  // Join, name, gender, pronouns
        tap(app, "first.go")  // sexuality
        let words = any(app, "first.words")
        XCTAssertTrue(words.waitForExistence(timeout: 12))
        Thread.sleep(forTimeInterval: 0.8)
        words.typeText("From further down.")
        tap(app, "first.go")
        tap(app, "first.photo.use")
        XCTAssertTrue(app.buttons["plus"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 2)
        XCTAssertTrue(app.staticTexts["From further down."].isHittable)
        keep(app, "landed-from-scrolled")
    }

    @MainActor
    func testTheFirstRunAgainAndItsCloseMark() {
        let app = launch(["-demoFace", "face-maya"])
        XCTAssertTrue(app.buttons["plus"].waitForExistence(timeout: 10))
        app.swipeUp()
        app.swipeUp()
        Thread.sleep(forTimeInterval: 2)
        // Whoever is in view now is where they were once the run is left.
        let name = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'name.'")).allElementsBoundByIndex.first { $0.isHittable }!
        let (id, y) = (name.identifier, name.frame.minY)
        openEdit(app)
        tap(app, "edit.again")
        XCTAssertTrue(app.staticTexts["Someone invited you to Nah?"].waitForExistence(timeout: 5))
        keep(app, "again-invited")
        tap(app, "first.close")
        XCTAssertTrue(app.buttons["plus"].waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 0.8)
        XCTAssertTrue(app.buttons["header.you"].isHittable)
        XCTAssertEqual(app.buttons[id].frame.minY, y, accuracy: 1, "the feed has not moved")
        keep(app, "again-closed")
        XCTAssertFalse(app.buttons["first.go"].exists)

        openEdit(app)
        tap(app, "edit.again")
        tap(app, "first.go")  // Join
        XCTAssertFalse(app.buttons["first.close"].exists)
        tap(app, "first.go")  // the name is there
        XCTAssertTrue(app.buttons["Non-binary"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["Non-binary"].isSelected)
        app.terminate()

        // Halfway and restarted: where it was.
        let again = launch(["-firstRunStep", "99"], profile: false)
        XCTAssertTrue(again.staticTexts["How would you describe your gender?"].waitForExistence(timeout: 5))
        tap(again, "first.go")
        tap(again, "first.go")
        tap(again, "first.go")
        let words = any(again, "first.words")
        XCTAssertTrue(words.waitForExistence(timeout: 12))
        XCTAssertEqual(words.value as? String ?? "", "")
        Thread.sleep(forTimeInterval: 0.8)
        words.typeText("Once more.")
        tap(again, "first.go")
        tap(again, "first.photo.use")
        XCTAssertTrue(again.buttons["plus"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 2)
        XCTAssertTrue(again.staticTexts["Once more."].isHittable)
        keep(again, "again-landed")
    }

    @MainActor
    func testEditIsOnYourPageAlone() {
        let app = launch(["-demoPerson", "1"])
        XCTAssertTrue(app.buttons["page.more"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["page.edit"].exists)
    }
}
