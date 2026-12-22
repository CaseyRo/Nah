import XCTest

final class PersonPageTests: XCTestCase {
    @MainActor
    private func launch(_ args: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-noSplash", "YES", "-demoPlace", ""] + args
        app.launch()
        XCTAssertTrue(app.images["Nah?"].waitForExistence(timeout: 5))
        return app
    }

    @MainActor
    private func head(_ app: XCUIApplication) -> XCUIElement { app.descendants(matching: .any)["page.head"].firstMatch }

    /// By the name and by the face; back by the control and by the swipe from the edge, to the feed where it was.
    @MainActor
    func testOpenFromANameAndGoBackToTheSamePlace() {
        let app = launch()
        app.swipeUp(velocity: .slow)
        Thread.sleep(forTimeInterval: 1.5)
        let name = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'name.'")).allElementsBoundByIndex.first { $0.isHittable }!
        let (id, who, y) = (name.identifier, name.label, name.frame.minY)
        XCTAssertGreaterThanOrEqual(name.frame.height, 44)
        for bySwipe in [false, true] {
            if bySwipe {  // this time by the face, on the rail left of the name
                app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 72, dy: app.buttons[id].frame.midY + 3)).tap()
            } else {
                app.buttons[id].tap()
            }
            XCTAssertTrue(head(app).waitForExistence(timeout: 3), "by swipe: \(bySwipe)")
            XCTAssertTrue(head(app).label.hasPrefix(who), head(app).label)
            XCTAssertFalse(app.buttons["plus"].isHittable)
            Thread.sleep(forTimeInterval: 1)
            if bySwipe {
                let edge = app.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0.5)).withOffset(CGVector(dx: 2, dy: 0))
                edge.press(forDuration: 0.05, thenDragTo: edge.withOffset(CGVector(dx: 320, dy: 0)))
            } else {
                XCTAssertGreaterThanOrEqual(app.buttons["page.back"].frame.height, 44)
                app.buttons["page.back"].tap()
            }
            XCTAssertTrue(head(app).waitForNonExistence(timeout: 3), "by swipe: \(bySwipe)")
            Thread.sleep(forTimeInterval: 1)
            XCTAssertEqual(app.buttons[id].frame.minY, y, accuracy: 1)
        }
    }

    @MainActor
    func testEarlierMomentsComeOnlyWhenAsked() {
        let app = launch()
        app.buttons["name.1"].tap()
        XCTAssertTrue(head(app).waitForExistence(timeout: 3))
        let oldest = app.staticTexts["That we finally found a flat with a balcony"]
        let earlier = app.buttons["page.earlier"]
        for _ in 0..<8 where !earlier.isHittable { app.swipeUp() }
        app.swipeUp()
        Thread.sleep(forTimeInterval: 1)
        XCTAssertFalse(oldest.exists)  // scrolling alone loads nothing
        XCTAssertGreaterThanOrEqual(earlier.frame.height, 44)
        let above = app.buttons["song.103"].exists ? app.buttons["song.103"] : app.staticTexts["Walked until the city stopped."]
        let y = above.frame.minY
        earlier.tap()
        XCTAssertTrue(oldest.waitForExistence(timeout: 3))
        XCTAssertEqual(above.frame.minY, y, accuracy: 1)
        XCTAssertFalse(earlier.exists)
    }

    @MainActor
    func testAPhotoOpensInFocusFromThePageAndCloses() { photoFromThePage([]) }

    @MainActor
    func testAPhotoOpensInFocusFromThePageUnderReduceMotion() { photoFromThePage(["-reduceMotionDemo", "YES"]) }

    @MainActor
    private func photoFromThePage(_ args: [String]) {
        let app = launch(args)
        app.buttons["name.3"].tap()  // Sam's
        XCTAssertTrue(head(app).waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        app.buttons["photo.3"].firstMatch.tap()
        XCTAssertTrue(app.buttons["focus.close"].waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        app.buttons["focus.close"].tap()
        XCTAssertTrue(app.buttons["focus.close"].waitForNonExistence(timeout: 3))
        XCTAssertTrue(head(app).exists)
    }

    @MainActor
    func testAReactionOnThePageShowsOnTheFeed() {
        let app = launch()
        app.buttons["name.1"].tap()
        XCTAssertTrue(head(app).waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        let react = app.buttons.matching(NSPredicate(format: "label == 'React'")).allElementsBoundByIndex.first { $0.isHittable }!
        react.tap()
        Thread.sleep(forTimeInterval: 1)
        app.buttons.matching(NSPredicate(format: "label == 'Wow'")).allElementsBoundByIndex.first { $0.isHittable }!.tap()
        XCTAssertTrue(app.buttons["Reacted with Wow"].waitForExistence(timeout: 3))
        app.buttons["page.back"].tap()
        XCTAssertTrue(head(app).waitForNonExistence(timeout: 3))
        XCTAssertTrue(app.buttons["Reacted with Wow"].waitForExistence(timeout: 3))  // Maya's, the first on the feed
        XCTAssertTrue(app.buttons["Reacted with Wow"].isHittable)
    }

    @MainActor
    func testYourOwnPageStartsWithWhatYouJustPosted() {
        let app = launch(["-demoPosted", "YES"])
        XCTAssertTrue(app.staticTexts["Coffee on the balcony again."].waitForExistence(timeout: 6))
        Thread.sleep(forTimeInterval: 1)
        let you = app.buttons["header.you"]
        XCTAssertEqual(you.label, "You")
        you.tap()
        XCTAssertTrue(head(app).waitForExistence(timeout: 3))
        XCTAssertTrue(head(app).label.hasPrefix("You. Man, he/him."), head(app).label)
        Thread.sleep(forTimeInterval: 1)
        let posted = app.staticTexts["Coffee on the balcony again."]
        XCTAssertTrue(posted.isHittable)
        XCTAssertLessThan(posted.frame.minY, app.buttons["song.2"].frame.minY)
        // The day is heard with its time, and a row of one line makes room for the date under it.
        let times = app.staticTexts.matching(NSPredicate(format: "label MATCHES '[0-9]{2}:[0-9]{2}.*'")).allElementsBoundByIndex
            .filter { $0.isHittable }.sorted { $0.frame.minY < $1.frame.minY }
        let next = times.first { $0.frame.minY > times[0].frame.maxY }!
        XCTAssertNotNil(times[0].label.range(of: "^\\d\\d:\\d\\d, \\w{3} \\d{1,2} \\w{3}$", options: .regularExpression), times[0].label)
        XCTAssertGreaterThanOrEqual(next.frame.minY - times[0].frame.minY, 75)
        XCTAssertFalse(app.buttons["plus"].isHittable)
    }
}
