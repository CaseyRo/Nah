import XCTest

final class DaysTests: XCTestCase {
    @MainActor
    private func launch(_ args: [String] = [], zone: TimeZone? = nil) -> XCUIApplication {
        let app = XCUIApplication()
        if let zone { app.launchEnvironment["TZ"] = zone.identifier }
        app.launchArguments = ["-noSplash", "YES", "-demoPlace", "", "-circleMoved", "YES"] + args
        app.launch()
        XCTAssertTrue(app.images["Nah?"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        return app
    }

    /// What the days are called, from the top of the feed down.
    @MainActor
    private func days(_ app: XCUIApplication) -> [String] {
        app.descendants(matching: .any).matching(identifier: "day").allElementsBoundByIndex.sorted { $0.frame.minY < $1.frame.minY }.map(\.label)
    }

    /// The mock's days are 0, 1, 2 and 6 days before the latest day with nothing in the future: today from 22:00, else yesterday.
    private var mock: [String] {
        let cal = Calendar.current
        let back = cal.component(.hour, from: .now) >= 22 ? 0 : 1
        let format = DateFormatter()
        format.locale = Locale(identifier: "en_US")
        return [0, 1, 2, 6].map { offset in
            let ago = back + offset, date = cal.date(byAdding: .day, value: -ago, to: .now)!
            format.dateFormat = "EEEE d MMMM"
            let full = format.string(from: date)
            return ago == 0 ? "Today, \(full)" : ago == 1 ? "Yesterday, \(full)" : full
        }
    }

    private var today: String {
        let format = DateFormatter()
        format.locale = Locale(identifier: "en_US")
        format.dateFormat = "EEEE d MMMM"
        return "Today, " + format.string(from: .now)
    }

    @MainActor
    func testTheDaysStandInOrderEachBeforeItsMoments() {
        let app = launch()
        XCTAssertEqual(days(app), mock)
        let second = app.descendants(matching: .any)[mock[1]].firstMatch
        XCTAssertLessThan(app.buttons["name.7"].frame.minY, second.frame.minY)
        XCTAssertLessThan(second.frame.maxY, app.buttons["name.8"].frame.minY + 16)
    }

    @MainActor
    func testPostingBringsToday() {
        let app = launch(["-demoPosted", "YES"])
        let mine = app.staticTexts["Coffee on the balcony again."]
        XCTAssertTrue(mine.waitForExistence(timeout: 6))
        Thread.sleep(forTimeInterval: 1)
        XCTAssertEqual(days(app), mock[0] == today ? mock : [today] + mock)
        XCTAssertLessThan(app.descendants(matching: .any)[today].firstMatch.frame.minY, mine.frame.minY)
    }

    /// In a zone where it is past 22:00 the mock's newest day is already Today, whenever the test runs: its name stays.
    @MainActor
    func testPostingOrPullingOnATodayThatStandsKeepsItsName() {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = .gmt
        var east = 22 - utc.component(.hour, from: .now)
        if east > 12 { east -= 24 }
        let zone = TimeZone(identifier: "Etc/GMT" + (east > 0 ? "-\(east)" : "+\(-east)"))!  // the Etc names count the other way
        let format = DateFormatter()
        format.locale = Locale(identifier: "en_US")
        format.timeZone = zone
        format.dateFormat = "EEEE d MMMM"
        let name = "Today, " + format.string(from: .now)
        let app = launch(["-demoPosted", "YES"], zone: zone)
        let mine = app.staticTexts["Coffee on the balcony again."]
        XCTAssertTrue(mine.waitForExistence(timeout: 6))
        Thread.sleep(forTimeInterval: 1)
        XCTAssertEqual(days(app).first, name)
        keep(app, "posted on today")
        let pulled = launch(zone: zone)
        pull(pulled)
        XCTAssertEqual(days(pulled).first, name)
        keep(pulled, "pulled on today")
    }

    @MainActor
    func testThePullBringsToday() {
        for args in [[], ["-reduceMotionDemo", "YES"]] {
            let app = launch(args)
            pull(app)
            XCTAssertEqual(days(app), mock[0] == today ? mock : [today] + mock)
        }
    }

    @MainActor
    private func pull(_ app: XCUIApplication) {
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.3))
        start.press(forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 0, dy: 320)), withVelocity: .slow, thenHoldForDuration: 0.3)
        XCTAssertTrue(app.staticTexts["Kettle's on. Anyone still up?"].waitForExistence(timeout: 6))
        Thread.sleep(forTimeInterval: 1.5)
    }

    /// Maya and Lotte are all there is two days back. Ending the second of them from the bottom of the feed takes the day along,
    /// far above the screen, and what is on screen stays. The large text keeps the day's rows out of sight.
    @MainActor
    func testEndingWithTheLastPersonOfADayTakesTheDayAndNothingJumps() {
        let app = launch(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"])
        end(app, "circle.1")  // Maya, from the top
        for _ in 0..<12 { app.swipeUp(velocity: .fast) }
        Thread.sleep(forTimeInterval: 2)
        let ana = app.buttons["name.15"], jonas = app.buttons["name.14"]
        let before = (ana.frame.minY, jonas.frame.minY)
        XCTAssertEqual(days(app).count, 4)
        keep(app, "before")
        end(app, "circle.5")  // Lotte
        keep(app, "after")
        XCTAssertEqual(days(app), [mock[0], mock[1], mock[3]])
        XCTAssertEqual(ana.frame.minY, before.0, accuracy: 2)
        XCTAssertEqual(jonas.frame.minY, before.1, accuracy: 2)
    }

    @MainActor
    private func end(_ app: XCUIApplication, _ face: String) {
        let faces = app.buttons["header.circle"]
        for _ in 0..<15 where faces.frame.height < 44 { Thread.sleep(forTimeInterval: 0.2) }
        faces.tap()
        XCTAssertTrue(app.buttons[face].waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        app.buttons[face].tap()
        XCTAssertTrue(app.buttons["page.more"].waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        app.buttons["page.more"].tap()
        app.buttons["End connection"].tap()
        XCTAssertTrue(app.buttons["page.end"].waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        app.buttons["page.end"].tap()
        XCTAssertTrue(app.staticTexts["circle.title"].waitForExistence(timeout: 4))
        Thread.sleep(forTimeInterval: 1)
        app.buttons["page.back"].tap()
        XCTAssertTrue(app.staticTexts["circle.title"].waitForNonExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1.5)
    }

    @MainActor
    private func keep(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        (shot.name, shot.lifetime) = (name, .keepAlways)
        add(shot)
    }
}
