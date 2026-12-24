import XCTest

/// A photo in focus: reactions at its foot, and a landscape one may be turned.
final class PhotoFocusTests: XCTestCase {
    @MainActor
    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    @MainActor
    override func tearDown() async throws { XCUIDevice.shared.orientation = .portrait }

    @MainActor
    private func launch(_ extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-noSplash", "YES", "-demoPlace", ""] + extra
        app.launch()
        XCTAssertTrue(app.images["Nah?"].waitForExistence(timeout: 5))
        return app
    }

    @MainActor
    private func open(_ app: XCUIApplication, _ id: String) -> XCUIElement {
        let row = app.buttons[id]
        for _ in 0..<12 where !row.isHittable { app.swipeUp(velocity: .slow) }
        Thread.sleep(forTimeInterval: 1)  // the scroll comes to rest
        row.tap()
        let photo = app.descendants(matching: .any)["focus.photo"].firstMatch
        XCTAssertTrue(photo.waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1.5)
        return photo
    }

    @MainActor
    private func isLandscape(_ app: XCUIApplication) -> Bool {
        let f = app.windows.firstMatch.frame
        return f.width > f.height
    }

    @MainActor
    private func turn(_ app: XCUIApplication, _ orientation: UIDeviceOrientation) {
        XCUIDevice.shared.orientation = orientation
        Thread.sleep(forTimeInterval: 2)
    }

    @MainActor
    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    @MainActor
    private func reacts(_ args: [String]) {
        let app = launch(args)
        let photo = open(app, "photo.3")
        let disc = app.buttons["React"].firstMatch
        XCTAssertTrue(disc.isHittable)
        XCTAssertGreaterThanOrEqual(disc.frame.minY, photo.frame.maxY)  // never over the photo in portrait
        shot("portrait")
        disc.tap()
        let wows = app.buttons.matching(NSPredicate(format: "label == 'Wow'"))
        for _ in 0..<30 where !wows.allElementsBoundByIndex.contains(where: \.isHittable) { Thread.sleep(forTimeInterval: 0.1) }
        Thread.sleep(forTimeInterval: 0.8)
        shot("row")
        wows.allElementsBoundByIndex.first { $0.isHittable }?.tap()
        XCTAssertTrue(app.buttons["Reacted with Wow"].waitForExistence(timeout: 3))
        XCTAssertTrue(photo.exists)
        app.buttons["focus.close"].tap()
        XCTAssertTrue(photo.waitForNonExistence(timeout: 4))
        XCTAssertTrue(app.buttons["Reacted with Wow"].waitForExistence(timeout: 3))
    }

    @MainActor
    func testReactingToAPhotoShowsOnTheFeed() { reacts([]) }

    /// Pinch and double tap still work beside the foot, and while zoomed the reactions are out of the way.
    @MainActor
    func testZoomingPutsTheReactionsAsideAndDoubleTapFits() {
        let app = launch()
        let photo = open(app, "photo.3")
        let disc = app.buttons["React"].firstMatch
        XCTAssertTrue(disc.isHittable)
        photo.pinch(withScale: 3, velocity: 2)
        Thread.sleep(forTimeInterval: 1)
        XCTAssertFalse(disc.exists && disc.isHittable)
        shot("zoomed")
        photo.doubleTap()
        Thread.sleep(forTimeInterval: 1)
        XCTAssertTrue(photo.exists)
        XCTAssertTrue(disc.isHittable)
    }

    @MainActor
    private func turns(_ args: [String]) {
        let app = launch(args)
        turn(app, .landscapeLeft)
        XCTAssertFalse(isLandscape(app))  // the feed does not turn
        turn(app, .portrait)
        let row = app.buttons["photo.9"]
        for _ in 0..<12 where !row.isHittable { app.swipeUp(velocity: .slow) }
        Thread.sleep(forTimeInterval: 1.5)
        let before = row.frame
        shot("feed-before")
        let photo = open(app, "photo.9")
        XCTAssertFalse(isLandscape(app))
        XCTAssertTrue(app.buttons["focus.turn"].exists)
        XCTAssertGreaterThanOrEqual(app.buttons["focus.turn"].frame.height, 44)
        // Under Reduce Motion the photo's element reports its whole area, so only the zoom path can tell.
        if args.isEmpty { XCTAssertGreaterThanOrEqual(app.buttons["focus.turn"].frame.minY, photo.frame.maxY) }  // under the photo, not on it
        turn(app, .landscapeLeft)
        XCTAssertTrue(isLandscape(app))
        XCTAssertFalse(app.buttons["focus.turn"].exists)
        let screen = app.windows.firstMatch.frame
        XCTAssertEqual(photo.frame.height, screen.height, accuracy: 1)  // as large as it can be uncropped
        XCTAssertEqual(photo.frame.midX, screen.midX, accuracy: 1)
        let disc = app.buttons["React"].firstMatch, close = app.buttons["focus.close"]
        XCTAssertTrue(disc.isHittable && close.isHittable)
        XCTAssertGreaterThanOrEqual(disc.frame.minX, 44)  // clear of the Dynamic Island on either side
        XCTAssertLessThanOrEqual(close.frame.maxX, screen.maxX - 44)
        shot("landscape")
        photo.tap()
        Thread.sleep(forTimeInterval: 1)
        XCTAssertTrue(photo.exists)  // turned, a tap does not leave
        shot("landscape-tapped")
        disc.tap()
        Thread.sleep(forTimeInterval: 1.5)
        for wow in app.buttons.matching(NSPredicate(format: "label == 'Love'")).allElementsBoundByIndex where wow.isHittable {
            XCTAssertTrue(screen.contains(wow.frame))
        }
        shot("landscape-row")
        turn(app, .portrait)
        XCTAssertFalse(isLandscape(app))
        XCTAssertTrue(photo.waitForNonExistence(timeout: 3))  // closed by itself
        XCTAssertEqual(row.frame, before)  // the feed has not lost its place
        shot("feed-after")
    }

    @MainActor
    func testTurningThePhoneTurnsOnlyALandscapePhotoAndTurningBackCloses() { turns([]) }

    @MainActor
    func testTurningUnderReduceMotion() { turns(["-reduceMotionDemo", "YES"]) }

    /// The hint turns the interface with the phone held upright; the close mark brings the feed back in portrait.
    @MainActor
    func testTheHintTurnsAndTheCloseMarkComesBack() {
        let app = launch()
        let photo = open(app, "photo.3")
        app.buttons["focus.turn"].tap()
        Thread.sleep(forTimeInterval: 3)
        XCTAssertTrue(isLandscape(app))
        shot("button-landscape")
        app.buttons["focus.close"].tap()
        XCTAssertTrue(photo.waitForNonExistence(timeout: 4))
        Thread.sleep(forTimeInterval: 1)
        XCTAssertFalse(isLandscape(app))
        XCTAssertTrue(app.buttons["photo.3"].isHittable)
    }

    /// Leaving the app brings the scene back upright; that is not the phone being turned back.
    @MainActor
    private func staysAfterLeaving(_ args: [String]) {
        let app = launch(args)
        let photo = open(app, "photo.3")
        app.buttons["focus.turn"].tap()
        Thread.sleep(forTimeInterval: 3)
        XCTAssertTrue(isLandscape(app))
        XCUIDevice.shared.press(.home)
        Thread.sleep(forTimeInterval: 3)
        app.activate()
        Thread.sleep(forTimeInterval: 3)
        shot("returned")
        XCTAssertTrue(photo.exists)
        app.buttons["focus.close"].tap()
        XCTAssertTrue(photo.waitForNonExistence(timeout: 4))
    }

    @MainActor
    func testATurnedPhotoIsStillThereAfterLeavingTheApp() { staysAfterLeaving([]) }

    @MainActor
    func testATurnedPhotoIsStillThereAfterLeavingUnderReduceMotion() { staysAfterLeaving(["-reduceMotionDemo", "YES"]) }

    /// Turned with the button, so the phone itself is upright: the system turns the interface back after Notification Centre.
    @MainActor
    func testATurnedPhotoIsStillThereAfterNotificationCentre() {
        let app = launch()
        let photo = open(app, "photo.3")
        app.buttons["focus.turn"].tap()
        Thread.sleep(forTimeInterval: 3)
        XCTAssertTrue(isLandscape(app))
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0)).press(forDuration: 0.1, thenDragTo: springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.9)))
        Thread.sleep(forTimeInterval: 1.5)
        shot("notification-centre")
        springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.99)).press(forDuration: 0.1, thenDragTo: springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.1)))
        Thread.sleep(forTimeInterval: 3)
        shot("back-from-notification-centre")
        XCTAssertTrue(photo.exists)
    }

    /// The phone tips sideways again while the photo is still closing: the feed must not turn with it.
    @MainActor
    func testAWobbleWhileClosingNeverTurnsTheFeed() {
        let app = launch()
        let photo = open(app, "photo.3")
        turn(app, .landscapeLeft)
        XCTAssertTrue(isLandscape(app))
        XCUIDevice.shared.orientation = .portrait
        Thread.sleep(forTimeInterval: 0.1)
        XCUIDevice.shared.orientation = .landscapeLeft
        Thread.sleep(forTimeInterval: 1)
        XCTAssertFalse(isLandscape(app))
        XCTAssertTrue(photo.waitForNonExistence(timeout: 4))
        XCTAssertFalse(isLandscape(app))
    }

    @MainActor
    func testADragDownWhileTurnedClosesToAPortraitFeed() {
        let app = launch()
        let photo = open(app, "photo.3")
        turn(app, .landscapeRight)
        XCTAssertTrue(isLandscape(app))
        let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2))
        from.press(forDuration: 0.1, thenDragTo: from.withOffset(CGVector(dx: 0, dy: 250)))
        XCTAssertTrue(photo.waitForNonExistence(timeout: 4))
        Thread.sleep(forTimeInterval: 1)
        XCTAssertFalse(isLandscape(app))
        XCTAssertTrue(app.buttons["photo.3"].isHittable)
    }

    @MainActor
    func testAPortraitPhotoDoesNotTurnAndShowsNoHint() {
        let app = launch(["-demoPhoto", "portrait"])
        app.buttons["plus"].tapMiddle()
        Thread.sleep(forTimeInterval: 1)
        app.buttons["plus.image"].tapMiddle()
        let post = app.buttons["composer.post"]
        XCTAssertTrue(post.waitForExistence(timeout: 3))
        post.tap()
        let mine = app.buttons["Photo by You"]
        XCTAssertTrue(mine.waitForExistence(timeout: 4))
        Thread.sleep(forTimeInterval: 1)
        XCTAssertEqual(mine.frame.height, mine.frame.width * 206 / 310, accuracy: 4, "only what shows takes taps")
        mine.tap()
        let photo = app.descendants(matching: .any)["focus.photo"].firstMatch
        XCTAssertTrue(photo.waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1.5)
        XCTAssertGreaterThan(photo.frame.height, photo.frame.width)
        XCTAssertFalse(app.buttons["focus.turn"].exists)
        shot("portrait-photo")
        turn(app, .landscapeLeft)
        XCTAssertFalse(isLandscape(app))
        XCTAssertTrue(photo.exists)
    }

    /// Zoomed, the close mark gets its solid disc: it is the only control left, and the photo lies under it.
    @MainActor
    func testTheCloseMarkIsBackedWhileZoomed() throws {
        let app = launch()
        let photo = open(app, "photo.3")
        photo.pinch(withScale: 3, velocity: 2)
        Thread.sleep(forTimeInterval: 1)
        let image = try XCTUnwrap(app.buttons["focus.close"].screenshot().image.cgImage)
        var rgba = [UInt8](repeating: 0, count: 4)
        let context = try XCTUnwrap(CGContext(data: &rgba, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                                              space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        // 12pt left of the mark's middle: inside the 32pt disc, clear of the glyph.
        let dot = try XCTUnwrap(image.cropping(to: CGRect(x: image.width * 10 / 44, y: image.height / 2, width: 1, height: 1)))
        context.draw(dot, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        let surface1 = [[255, 255, 255], [32, 30, 28]]  // light, dark
        XCTAssertTrue(surface1.contains { zip($0, rgba).allSatisfy { abs($0 - Int($1)) <= 2 } }, "\(rgba)")
    }

    @MainActor
    func testAtTheLargestTextSizeTheTurnHintStaysOnScreen() {
        let app = launch(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        _ = open(app, "photo.3")
        let turn = app.buttons["focus.turn"]
        XCTAssertTrue(turn.waitForExistence(timeout: 3))
        XCTAssertGreaterThanOrEqual(turn.frame.minX, app.frame.minX)
        XCTAssertLessThanOrEqual(turn.frame.maxX, app.frame.maxX)
        shot("turn-hint-xxxl")
    }
}
