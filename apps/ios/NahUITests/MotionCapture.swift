import XCTest

/// Drives the drags the motion review films (`apps/ios/capture.sh` records the simulator meanwhile). Skipped in a normal test run.
final class MotionCapture: XCTestCase {
    private func launch(_ extra: [String] = []) throws -> XCUIApplication {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["NAH_CAPTURE"] != nil)
        let app = XCUIApplication()
        app.launchArguments = ["-debugStrip", "YES"] + extra
        app.launch()
        XCTAssertTrue(app.images["Nah?"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1.5)
        return app
    }

    private func drag(_ app: XCUIApplication, _ dy: CGFloat, hold: TimeInterval = 0.5, velocity: XCUIGestureVelocity = .slow) {
        let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: dy < 0 ? 0.8 : 0.25))
        from.press(forDuration: 0.1, thenDragTo: from.withOffset(CGVector(dx: 0, dy: dy)), withVelocity: velocity, thenHoldForDuration: hold)
    }

    /// The slow scroll top to bottom: the same drags every time, so two runs match offset for offset.
    private func scroll(_ extra: [String]) throws {
        let app = try launch(extra)
        for _ in 0..<10 { drag(app, -300) }
        Thread.sleep(forTimeInterval: 1)
    }
    func testScroll() throws { try scroll([]) }
    func testScrollReduced() throws { try scroll(["-reduceMotionDemo", "YES"]) }
    func testScrollDark() throws { try scroll([]) }  // the script puts the simulator in dark mode first

    /// Down into a row's entrance, then back before it has finished.
    func testScrollReverse() throws {
        let app = try launch()
        for _ in 0..<2 { drag(app, -300) }  // to 580, where the music row's top reaches the bottom edge
        drag(app, -150, hold: 0.6)
        drag(app, 80, hold: 0.6)
        drag(app, -120, hold: 0.6)
        drag(app, 160, hold: 0.8)
    }

    private func pull(_ app: XCUIApplication, hold: TimeInterval = 0.3) {
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.3))
        start.press(forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 0, dy: 320)), withVelocity: .slow, thenHoldForDuration: hold)
    }

    /// First pull brings a moment, second finds nothing.
    func testRefresh() throws {
        let app = try launch()
        pull(app, hold: 1.2)
        Thread.sleep(forTimeInterval: 2.5)
        pull(app, hold: 1.2)
        Thread.sleep(forTimeInterval: 2.5)
    }

    func testRefreshReduced() throws {
        let app = try launch(["-reduceMotionDemo", "YES"])
        pull(app, hold: 0.6)
        Thread.sleep(forTimeInterval: 3)
    }

    /// Straight to the end of the feed, then wait for the sprig.
    func testSprig() throws { try sprig([]) }
    func testSprigReduced() throws { try sprig(["-reduceMotionDemo", "YES"]) }
    private func sprig(_ extra: [String]) throws {
        let app = try launch(extra)
        for _ in 0..<12 { drag(app, -500, hold: 0.1, velocity: .default) }
        Thread.sleep(forTimeInterval: 3)
    }

    /// A photo at two offsets 150pt apart: scroll to it, hold, move 150pt, hold.
    func testDrift() throws { try drift([]) }
    func testDriftReduced() throws { try drift(["-reduceMotionDemo", "YES"]) }
    private func drift(_ extra: [String]) throws {
        let app = try launch(extra)
        for _ in 0..<4 { drag(app, -300) }
        Thread.sleep(forTimeInterval: 1)
        drag(app, -160, hold: 1)
        drag(app, 160, hold: 1)
    }

    /// Reacting on Maya's moment: press, open, Wow, reopen, Love, reopen, Love again (taken back), then open and fold.
    func testReact() throws { try react([]) }
    func testReactReduced() throws { try react(["-reduceMotionDemo", "YES"]) }
    func testReactDark() throws { try react([]) }  // the script puts the simulator in dark mode first
    private func react(_ extra: [String]) throws {
        let app = try launch(extra)
        let disc = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'React'")).firstMatch
        func pick(_ name: String) -> XCUIElement? {
            app.buttons.matching(NSPredicate(format: "label == %@", name)).allElementsBoundByIndex.first { $0.isHittable }
        }
        func choose(_ name: String, wait: TimeInterval = 1.2) {
            disc.tap()
            Thread.sleep(forTimeInterval: 1.4)
            pick(name)?.tap()
            Thread.sleep(forTimeInterval: wait)
        }
        disc.press(forDuration: 0.6)  // the press, then the release that opens
        Thread.sleep(forTimeInterval: 1.4)
        pick("Wow")?.tap()
        Thread.sleep(forTimeInterval: 1.2)
        choose("Love")
        choose("Love")  // the same again: taken back
        disc.tap()
        Thread.sleep(forTimeInterval: 1.2)
        app.staticTexts["Made it home. Snow on the Ku'damm, soup on the stove."].tap()
        Thread.sleep(forTimeInterval: 1)
    }
}
