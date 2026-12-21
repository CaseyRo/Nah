import XCTest

final class NahUITests: XCTestCase {
    /// Two known false positives. The lane's times sit in a fixed 72pt lane and shrink to fit instead of growing, which the
    /// audit reads as clipped. A face's initial is a stand-in for a photo, so it has no Dynamic Type size of its own, and the lane's time stops growing at a large size.
    private func audit(_ app: XCUIApplication, menuOpen: Bool = false) throws {
        try app.performAccessibilityAudit { issue in
            let label = issue.element?.label ?? ""
            // The scrolling clock and its date sit at opacity 0 on a still feed; the audit still reads their text.
            if issue.auditType == .contrast, label.contains(/^\w{3} \d+ \w{3}$/) { return true }
            // Rows still coming in at the bottom edge are mid-fade by design (25% to 100% opacity over 140pt of scroll).
            if issue.auditType == .contrast, (issue.element?.frame.maxY ?? 0) > app.frame.height * 0.7 { return true }
            // The feed behind the open menu is blurred and dimmed on purpose: only the menu's own elements are checked for contrast.
            if menuOpen, issue.auditType == .contrast, !(issue.element?.identifier.hasPrefix("plus") ?? false) { return true }
            return (issue.auditType == .textClipped && label.contains(/^\d\d:\d\d$|^\w{3} \d+ \w{3}$/))
                || (issue.auditType == .dynamicType && (label.count == 1 || label.contains(/^\d\d:\d\d$/)))
        }
    }

    @MainActor
    func testPlusBloomChooseAndClose() throws {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.images["Nah?"].waitForExistence(timeout: 5))
        try audit(app)

        let plus = app.buttons["plus"]
        plus.tap()  // the items always exist, hidden from accessibility until the menu is open
        XCTAssertEqual(plus.value as? String, "open")
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'plus.'")).count, 4)
        Thread.sleep(forTimeInterval: 1)  // the bloom, the dim and the labels have settled
        try audit(app, menuOpen: true)

        app.buttons["plus.voice"].tap()
        let title = app.staticTexts["sheet.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 3))
        XCTAssertEqual(title.label, "Voice")
        // Drag from the sheet's own title well below it: an element swipe only travels inside the element's small frame.
        let from = title.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        from.press(forDuration: 0.1, thenDragTo: from.withOffset(CGVector(dx: 0, dy: 400)))
        XCTAssertTrue(title.waitForNonExistence(timeout: 3))

        plus.tap()
        XCTAssertTrue(app.buttons["plus.text"].isHittable)
        plus.tap()  // the close mark
        XCTAssertEqual(plus.value as? String, "closed")
        XCTAssertFalse(app.buttons["plus.text"].isHittable)
    }

    @MainActor
    func testPullBringsOneMomentThenNothing() { pullBringsOneMomentThenNothing([]) }

    /// Reduce Motion: the system spinner and a crossfade, same result.
    @MainActor
    func testPullUnderReduceMotion() { pullBringsOneMomentThenNothing(["-reduceMotionDemo", "YES"]) }

    @MainActor
    private func pullBringsOneMomentThenNothing(_ args: [String]) {
        let app = XCUIApplication()
        app.launchArguments = args
        app.launch()
        XCTAssertTrue(app.images["Nah?"].waitForExistence(timeout: 5))
        let kettle = app.staticTexts["Kettle's on. Anyone still up?"]
        func pull() {
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.3))
            start.press(forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 0, dy: 320)), withVelocity: .slow, thenHoldForDuration: 0.3)  // far enough for the system spinner's threshold too
        }
        XCTAssertFalse(kettle.exists)
        pull()
        XCTAssertTrue(kettle.waitForExistence(timeout: 6))
        Thread.sleep(forTimeInterval: 1.5)
        pull()
        Thread.sleep(forTimeInterval: 3)
        XCTAssertEqual(app.staticTexts.matching(identifier: "Kettle's on. Anyone still up?").count, 1)
    }

    /// Maya's moment is the first on the feed: open the row, choose, change, take back, and fold by tapping elsewhere.
    @MainActor
    func testReactChangeTakeBackAndFold() throws {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.images["Nah?"].waitForExistence(timeout: 5))
        // Every row's reactions exist, folded and out of reach; only the open row's can be hit.
        func pick(_ name: String) -> XCUIElement { app.buttons.matching(NSPredicate(format: "label == %@ AND isHittable == true", name)).firstMatch }
        let disc = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'React'")).firstMatch
        func expect(_ label: String) {
            XCTAssertTrue(NSPredicate(format: "label == %@", label).evaluate(with: disc) || disc.waitForLabel(label), "disc says \(disc.label), not \(label)")
        }
        XCTAssertEqual(disc.label, "React")

        disc.tap()
        XCTAssertTrue(pick("Wow").waitForExistence(timeout: 2))
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "label IN {'Smile','Wink','Sad','Wow','Love'} AND isHittable == true")).count, 5)
        Thread.sleep(forTimeInterval: 1)  // the bloom has settled
        try audit(app, menuOpen: true)
        pick("Wow").tap()
        expect("Reacted with Wow")

        disc.tap()  // the same row, the current one marked
        XCTAssertTrue(pick("Love").waitForExistence(timeout: 2))
        XCTAssertTrue(pick("Wow").isSelected)
        pick("Love").tap()
        expect("Reacted with Love")

        disc.tap()
        pick("Love").tap()  // the same again takes it back
        expect("React")

        disc.tap()
        XCTAssertTrue(pick("Smile").waitForExistence(timeout: 2))
        app.staticTexts["Made it home. Snow on the Ku'damm, soup on the stove."].tap()  // outside: nothing chosen
        XCTAssertTrue(pick("Smile").waitForNonExistence(timeout: 2))
        XCTAssertEqual(disc.label, "React")
    }
}

private extension XCUIElement {
    func waitForLabel(_ label: String, timeout: TimeInterval = 3) -> Bool {
        let done = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@", label), object: self)
        return XCTWaiter().wait(for: [done], timeout: timeout) == .completed
    }
}
