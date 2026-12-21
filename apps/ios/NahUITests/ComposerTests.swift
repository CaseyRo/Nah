import XCTest

final class ComposerTests: XCTestCase {
    @MainActor
    private func launch(_ args: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = args
        app.launch()
        XCTAssertTrue(app.images["Nah?"].waitForExistence(timeout: 5))
        return app
    }

    @MainActor
    private func openComposer(_ app: XCUIApplication, _ kind: String) {
        app.buttons["plus"].tap()
        // The disc's own centre: the label that hangs off Music's top edge is part of the button's frame.
        app.buttons["plus.\(kind)"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: kind == "music" ? 0.9 : 0.5)).tap()
        XCTAssertTrue(app.staticTexts["composer.kind"].waitForExistence(timeout: 3))
    }

    /// The new moment is above the first of the mocked feed (Maya's, from the circle).
    @MainActor
    private func assertOnTop(_ posted: XCUIElement, in app: XCUIApplication) {
        XCTAssertTrue(posted.waitForExistence(timeout: 6))
        let maya = app.staticTexts["Made it home. Snow on the Ku'damm, soup on the stove."]
        XCTAssertTrue(maya.waitForExistence(timeout: 3))
        XCTAssertLessThan(posted.frame.minY, maya.frame.minY)
    }

    @MainActor
    func testPostText() {
        let app = launch()
        openComposer(app, "text")
        let post = app.buttons["composer.post"]
        XCTAssertFalse(post.isEnabled)
        let text = app.textViews["composer.text"]
        text.tap()
        text.typeText("Coffee on the balcony again")
        XCTAssertTrue(post.isEnabled)
        post.tap()
        XCTAssertTrue(app.staticTexts["composer.kind"].waitForNonExistence(timeout: 4))
        assertOnTop(app.staticTexts["Coffee on the balcony again"], in: app)
    }

    @MainActor
    func testPostMusic() {
        let app = launch()
        openComposer(app, "music")
        let post = app.buttons["composer.post"]
        XCTAssertFalse(post.isEnabled)
        let pick = app.buttons["composer.song.cover-dreams"]
        XCTAssertTrue(pick.waitForExistence(timeout: 3))
        pick.tap()
        XCTAssertTrue(post.isEnabled)
        post.tap()
        XCTAssertTrue(app.staticTexts["composer.kind"].waitForNonExistence(timeout: 4))
        assertOnTop(app.staticTexts["Dreams"], in: app)
    }

    /// `-demoPhoto YES` preselects a bundled photo: the system picker cannot be driven.
    @MainActor
    func testPostPhoto() {
        let app = launch(["-demoPhoto", "YES"])
        openComposer(app, "photo")
        let post = app.buttons["composer.post"]
        XCTAssertTrue(post.isEnabled)
        post.tap()
        XCTAssertTrue(app.staticTexts["composer.kind"].waitForNonExistence(timeout: 4))
        assertOnTop(app.buttons["Photo by You"], in: app)
    }

    @MainActor
    func testPostPhotoUnderReduceMotion() {
        let app = launch(["-demoPhoto", "YES", "-reduceMotionDemo", "YES"])
        openComposer(app, "photo")
        app.buttons["composer.post"].tap()
        assertOnTop(app.buttons["Photo by You"], in: app)
    }

    @MainActor
    func testSwipeDownWithTextAsksToDiscardAndDiscards() {
        let app = launch()
        openComposer(app, "text")
        let text = app.textViews["composer.text"]
        text.tap()
        text.typeText("Never mind")
        let kind = app.staticTexts["composer.kind"]
        let from = kind.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        from.press(forDuration: 0.1, thenDragTo: from.withOffset(CGVector(dx: 0, dy: 400)))
        let discard = app.buttons["composer.discard"]
        XCTAssertTrue(discard.waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["composer.keep"].exists)
        app.buttons["composer.keep"].tap()  // keep writing: the sheet stays with its text
        XCTAssertTrue(app.textViews["composer.text"].waitForExistence(timeout: 2))
        XCTAssertFalse(discard.exists)
        app.buttons["composer.close"].tap()  // the close mark asks the same
        XCTAssertTrue(discard.waitForExistence(timeout: 3))
        discard.tap()
        XCTAssertTrue(kind.waitForNonExistence(timeout: 4))
        XCTAssertFalse(app.staticTexts["Never mind"].exists)
    }

    @MainActor
    func testCloseWithNothingEnteredJustCloses() {
        let app = launch()
        openComposer(app, "music")
        app.buttons["composer.close"].tap()
        XCTAssertTrue(app.staticTexts["composer.kind"].waitForNonExistence(timeout: 4))
    }
}
