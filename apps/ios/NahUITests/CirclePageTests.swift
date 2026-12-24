import XCTest

final class CirclePageTests: XCTestCase {
    @MainActor
    private func launch(_ args: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        // `-circleMoved YES`: the one move has had its turn, whatever an earlier run left behind.
        app.launchArguments = ["-noSplash", "YES", "-demoPlace", "", "-circleMoved", "YES"] + args
        app.launch()
        XCTAssertTrue(app.images["Nah?"].waitForExistence(timeout: 5))
        return app
    }

    @MainActor
    private func head(_ app: XCUIApplication) -> XCUIElement { app.descendants(matching: .any)["page.head"].firstMatch }

    @MainActor
    private func openCircle(_ app: XCUIApplication) {
        let faces = app.buttons["header.circle"]
        XCTAssertEqual(faces.label, "Your circle")
        // Right after a start on a busy machine the frame is that of an initial inside it, and a tap would miss.
        for _ in 0..<15 where faces.frame.height < 44 { Thread.sleep(forTimeInterval: 0.2) }
        XCTAssertGreaterThanOrEqual(faces.frame.height, 44)
        faces.tap()
        XCTAssertTrue(app.staticTexts["circle.title"].waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
    }

    @MainActor
    func testOpenAPersonComeBackAndGoBackToTheFeed() {
        let app = launch()
        openCircle(app)
        let sam = app.buttons["circle.2"]
        let y = sam.frame.minY
        sam.tap()
        XCTAssertTrue(head(app).waitForExistence(timeout: 3))
        XCTAssertTrue(head(app).label.hasPrefix("Sam"), head(app).label)
        Thread.sleep(forTimeInterval: 1)
        app.buttons["page.back"].tap()
        XCTAssertTrue(head(app).waitForNonExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        XCTAssertEqual(sam.frame.minY, y, accuracy: 1)
        app.buttons["circle.0"].tap()  // you, in the middle
        XCTAssertTrue(head(app).waitForExistence(timeout: 3))
        XCTAssertTrue(head(app).label.hasPrefix("You."), head(app).label)
        Thread.sleep(forTimeInterval: 1)
        app.buttons["page.back"].tap()
        XCTAssertTrue(head(app).waitForNonExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        let edge = app.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0.5)).withOffset(CGVector(dx: 2, dy: 0))
        edge.press(forDuration: 0.05, thenDragTo: edge.withOffset(CGVector(dx: 320, dy: 0)))
        XCTAssertTrue(app.staticTexts["circle.title"].waitForNonExistence(timeout: 3))
        XCTAssertTrue(app.buttons["name.1"].isHittable)
    }

    @MainActor
    func testThirteenScrollAndOpenAndFocusWorksFromThere() {
        let app = launch(["-demoCircle", "13"])
        openCircle(app)
        XCTAssertFalse(app.buttons["circle.0"].exists)  // you are not on the wall
        let sam = app.buttons["circle.2"]
        let y = sam.frame.minY
        app.swipeUp()
        Thread.sleep(forTimeInterval: 1)
        XCTAssertLessThan(sam.frame.minY, y)  // the wall scrolls
        sam.tap()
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
    func testALongPressStepsAndTheMoveEndsOnATap() {
        let app = launch(["-demoCircle", "12"])
        openCircle(app)
        XCTAssertTrue(app.buttons["circle.0"].exists)
        app.staticTexts["circle.title"].press(forDuration: 1)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertFalse(head(app).waitForExistence(timeout: 1))  // the tap finishes the move and opens nobody
        XCTAssertTrue(app.buttons["circle.0"].waitForNonExistence(timeout: 1))
        XCTAssertTrue(app.buttons["circle.100"].isHittable)  // Ada, first on the wall
    }

    @MainActor
    func testTheFeedFollowsAHundredAndBack() {
        let app = launch(["-demoCircle", "40"])
        openCircle(app)
        let title = app.staticTexts["circle.title"], back = app.buttons["page.back"]
        title.press(forDuration: 1)  // 100
        Thread.sleep(forTimeInterval: 1)
        back.tap()
        XCTAssertTrue(title.waitForNonExistence(timeout: 3))
        XCTAssertTrue(app.buttons["name.1000"].waitForExistence(timeout: 3))  // Ada, one of the extra people
        openCircle(app)
        title.press(forDuration: 1)  // 6
        Thread.sleep(forTimeInterval: 1)
        back.tap()
        XCTAssertTrue(title.waitForNonExistence(timeout: 3))
        XCTAssertTrue(app.buttons["name.1000"].waitForNonExistence(timeout: 3))
        XCTAssertTrue(app.buttons["name.1"].isHittable)  // from the top
    }

    /// A feed scrolled down, then more friends: it is read from the top again, under Reduce Motion too.
    @MainActor
    func testAFullerFeedStartsAtTheTop() { fullerFeedStartsAtTheTop([]) }
    @MainActor
    func testAFullerFeedStartsAtTheTopUnderReduceMotion() { fullerFeedStartsAtTheTop(["-reduceMotionDemo", "YES"]) }

    @MainActor
    private func fullerFeedStartsAtTheTop(_ args: [String]) {
        let app = launch(args)
        app.swipeUp()
        app.swipeUp()
        openCircle(app)
        for _ in 0..<4 { app.staticTexts["circle.title"].press(forDuration: 1) }  // 9, 12, 13, 40
        Thread.sleep(forTimeInterval: 2)
        app.buttons["page.back"].tap()
        XCTAssertTrue(app.staticTexts["circle.title"].waitForNonExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        let day = app.staticTexts.matching(identifier: "day").firstMatch  // the first day's name is the top of the feed
        XCTAssertEqual(day.frame.minY, app.buttons["header.you"].frame.maxY, accuracy: 40)
    }

    /// What VoiceOver reads, from the app's own list: you, then everyone by name, and nothing for the ring's line.
    @MainActor
    func testVoiceOverReadsByNameAndNothingHidden() throws {
        let path = NSTemporaryDirectory() + "circle-ax.txt"
        for (size, names) in [("6", ["You", "Ana", "Bram", "Jonas", "Lotte", "Maya", "Sam"]),
                              ("13", ["Ada", "Ana", "Bram", "Chidi", "Emil", "Greta", "Hanna", "Jonas", "Leila", "Lotte", "Maya", "Sam", "Thiago"])] {
            try? FileManager.default.removeItem(atPath: path)
            let app = launch(["-demoCircle", size, "-axDump", path])
            openCircle(app)
            Thread.sleep(forTimeInterval: 1)
            let read = try String(contentsOfFile: path, encoding: .utf8).split(separator: "\n").map(String.init)
            XCTAssertEqual(read, ["Back", "Your circle"] + names)
            app.terminate()
        }
    }
}
