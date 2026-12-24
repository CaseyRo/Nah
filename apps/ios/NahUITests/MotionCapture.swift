import XCTest

/// Drives the drags the motion review films (`apps/ios/capture.sh` records the simulator meanwhile). Skipped in a normal test run.
final class MotionCapture: XCTestCase {
    private func launch(_ extra: [String] = []) throws -> XCUIApplication {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["NAH_CAPTURE"] != nil)
        let app = XCUIApplication()
        app.launchArguments = ["-noSplash", "YES", "-debugStrip", "YES", "-demoPlace", ""] + extra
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

    /// Ending with Sam, scrolled past one of their rows: the row above the one on screen must hold still.
    func testEndConnection() throws {
        let app = try focus(11)
        app.buttons["name.11"].tap()
        Thread.sleep(forTimeInterval: 1.5)
        app.buttons["page.more"].tap()
        app.buttons["End connection"].tap()
        Thread.sleep(forTimeInterval: 1.5)
        app.buttons["page.end"].tap()
        Thread.sleep(forTimeInterval: 3)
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

    /// Focus: scroll the moment to the middle, then drive what the board shows. `-demoScrollTo` does the scroll before the film's first beat.
    private func focus(_ id: Int, _ extra: [String] = []) throws -> XCUIApplication {
        let app = try launch(["-demoScrollTo", "\(id)", "-noLinks", "YES", "-musicService", ""] + extra)
        Thread.sleep(forTimeInterval: 2)
        return app
    }

    private func leave(_ app: XCUIApplication, hold: TimeInterval = 2) {
        let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35))
        from.press(forDuration: 0.1, thenDragTo: from.withOffset(CGVector(dx: 0, dy: 420)), withVelocity: .slow, thenHoldForDuration: 0)
        Thread.sleep(forTimeInterval: hold)
    }

    /// Sam's photo turned to landscape and back: the way back closes it onto the feed.
    private func turnBack(_ extra: [String]) throws {
        let app = try launch(extra)
        XCUIDevice.shared.orientation = .portrait
        app.buttons["photo.3"].tap()
        Thread.sleep(forTimeInterval: 2)
        XCUIDevice.shared.orientation = .landscapeLeft
        Thread.sleep(forTimeInterval: 2.5)
        XCUIDevice.shared.orientation = .portrait
        Thread.sleep(forTimeInterval: 2.5)
    }
    func testTurnBack() throws { try turnBack([]) }
    func testTurnBackReduced() throws { try turnBack(["-reduceMotionDemo", "YES"]) }

    /// Turned with the button, closed by the mark: the same way back.
    func testTurnBackMark() throws {
        let app = try launch()
        XCUIDevice.shared.orientation = .portrait
        app.buttons["photo.3"].tap()
        Thread.sleep(forTimeInterval: 2)
        app.buttons["focus.turn"].tap()
        Thread.sleep(forTimeInterval: 2.5)
        app.buttons["focus.close"].tap()
        Thread.sleep(forTimeInterval: 2.5)
    }

    /// Sam's photo: grow, pinch closer, double tap to fit, drag down to leave.
    func testFocusPhoto() throws { try focusPhoto([]) }
    func testFocusPhotoReduced() throws { try focusPhoto(["-reduceMotionDemo", "YES"]) }
    private func focusPhoto(_ extra: [String]) throws {
        let app = try focus(3, extra)
        app.buttons["photo.3"].tap()
        Thread.sleep(forTimeInterval: 2)
        let photo = app.descendants(matching: .any)["focus.photo"].firstMatch
        if extra.isEmpty {
            photo.pinch(withScale: 2.5, velocity: 1.5)
            Thread.sleep(forTimeInterval: 1)
            photo.doubleTap()
            Thread.sleep(forTimeInterval: 1.5)
        }
        if extra.isEmpty { leave(app) } else { app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap(); Thread.sleep(forTimeInterval: 2) }
    }

    /// The photo's right corners: at rest, held down, into focus and back. Then the same for one posted from the composer.
    @MainActor
    func testPhotoCorners() throws {
        let app = try focus(3)
        app.buttons["photo.3"].press(forDuration: 2)
        Thread.sleep(forTimeInterval: 2)
        app.buttons["focus.close"].tap()
        Thread.sleep(forTimeInterval: 2)
        app.terminate()
        let posting = try launch(["-demoComposer", "image", "-demoPhoto", "YES"])
        XCTAssertTrue(posting.buttons["composer.post"].waitForExistence(timeout: 8))
        posting.buttons["composer.post"].tap()
        Thread.sleep(forTimeInterval: 3)
    }

    /// Ana's voice moment: opens playing, pauses, plays on, leaves.
    func testFocusVoice() throws { try focusVoice([]) }
    func testFocusVoiceReduced() throws { try focusVoice(["-reduceMotionDemo", "YES"]) }
    private func focusVoice(_ extra: [String]) throws {
        let app = try focus(5, extra)
        app.buttons["play.5"].tap()
        Thread.sleep(forTimeInterval: 4)
        if extra.isEmpty {
            app.buttons["focus.disc"].tap()
            Thread.sleep(forTimeInterval: 1.5)
            app.buttons["focus.disc"].tap()
            Thread.sleep(forTimeInterval: 2)
        }
        leave(app)
    }

    /// Ana's voice moment: playing, then "Read it" swaps the layout while it plays on.
    func testFocusSwitch() throws {
        let app = try focus(5)
        app.buttons["play.5"].tap()
        Thread.sleep(forTimeInterval: 4)
        app.buttons["focus.readit"].tap()
        Thread.sleep(forTimeInterval: 3)
    }

    /// Sam's voice moment from "Read it": the transcript, nothing playing.
    func testFocusReadIt() throws {
        let app = try focus(11)
        app.buttons["readit.11"].tap()
        Thread.sleep(forTimeInterval: 3)
        app.buttons["focus.disc"].tap()  // the compact row plays here
        Thread.sleep(forTimeInterval: 3)
    }

    func testFocusLongText() throws {
        let app = try focus(6)
        app.buttons["readon.6"].tap()
        Thread.sleep(forTimeInterval: 4)
    }

    /// A song: the preview plays under the waveform, the first tap on "Listen in" asks for a service, the pill then names it.
    func testFocusSong() throws { try focusSong() }
    func testFocusSongDark() throws { try focusSong() }  // the script puts the simulator in dark mode first
    private func focusSong() throws {
        let app = try focus(8)
        app.buttons["song.8"].tap()
        Thread.sleep(forTimeInterval: 5)
        let cover = app.images["Cover of Harvest Moon"]
        cover.tap()  // the status bar comes back
        Thread.sleep(forTimeInterval: 2)
        cover.tap()
        Thread.sleep(forTimeInterval: 1)
        app.buttons["focus.listen"].tap()
        Thread.sleep(forTimeInterval: 1.5)
        app.buttons["Spotify"].tap()
        Thread.sleep(forTimeInterval: 2)
        leave(app, hold: 2)
    }

    private let reduced = ["-reduceMotionDemo", "YES"]

    /// Your circle: the ring opens with six, back to the feed.
    func testCircleOpen() throws {
        let app = try launch(["-circleMoved", "YES"])
        app.buttons["header.circle"].tap()
        Thread.sleep(forTimeInterval: 2.5)
        app.buttons["page.back"].tap()
        Thread.sleep(forTimeInterval: 1.5)
    }

    /// The one move as it really comes: a ring of twelve was the last shown, and now there are thirteen.
    func testCircleMove() throws { try circleMove([]) }
    func testCircleMoveReduced() throws { try circleMove(reduced) }
    private func circleMove(_ extra: [String]) throws {
        let before = try launch(["-circleMoved", "NO", "-demoCircle", "12"] + extra)
        before.buttons["header.circle"].tap()
        Thread.sleep(forTimeInterval: 1.5)
        before.terminate()
        let app = try launch(["-circleMoved", "NO", "-demoCircle", "13"] + extra)
        app.buttons["header.circle"].tap()
        Thread.sleep(forTimeInterval: 4)
    }

    private func openComposer(_ app: XCUIApplication, _ kind: String) {
        app.buttons["plus"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        Thread.sleep(forTimeInterval: 1.2)
        app.buttons["plus.\(kind)"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(app.buttons["composer.close"].waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
    }

    /// Posting text: the sheet leaves, the new moment lands at the top of the feed.
    func testPostText() throws { try postText([]) }
    func testPostTextReduced() throws { try postText(reduced) }
    private func postText(_ extra: [String]) throws {
        let app = try launch(extra)
        openComposer(app, "text")
        let text = app.textViews["composer.text"]
        text.tap()
        Thread.sleep(forTimeInterval: 0.5)
        text.typeText("Coffee on the balcony again")
        Thread.sleep(forTimeInterval: 1)
        app.buttons["composer.post"].tap()
        Thread.sleep(forTimeInterval: 2.5)
    }

    /// Posting a take: record (played out from the clip), stop, post.
    func testPostVoice() throws { try postVoice([]) }
    func testPostVoiceReduced() throws { try postVoice(reduced) }
    private func postVoice(_ extra: [String]) throws {
        let app = try launch(["-demoVoice", "YES", "-noLinks", "YES", "-musicService", ""] + extra)
        openComposer(app, "audio")
        let record = app.buttons["voice.record"]
        record.tap()
        Thread.sleep(forTimeInterval: 5)
        record.tap()
        XCTAssertTrue(app.buttons["voice.play"].waitForExistence(timeout: 4))
        Thread.sleep(forTimeInterval: 1)
        app.buttons["composer.post"].tap()
        Thread.sleep(forTimeInterval: 2.5)
    }

    /// Bram's song focus, closed by the mark.
    func testFocusCloseMark() throws { try focusCloseMark([]) }
    func testFocusCloseMarkReduced() throws { try focusCloseMark(reduced) }
    private func focusCloseMark(_ extra: [String]) throws {
        let app = try focus(8, extra)
        app.buttons["song.8"].tap()
        XCTAssertTrue(app.buttons["focus.close"].waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1.5)
        app.buttons["focus.close"].tap()
        Thread.sleep(forTimeInterval: 2.5)
    }

    /// A long text focus, closed by a slow drag down from the top of the column (300pt in about 0.5 s).
    func testFocusCloseDrag() throws { try focusCloseDrag([]) }
    func testFocusCloseDragReduced() throws { try focusCloseDrag(reduced) }
    private func focusCloseDrag(_ extra: [String]) throws {
        let app = try focus(6, extra)
        app.buttons["readon.6"].tap()
        XCTAssertTrue(app.buttons["focus.close"].waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1.5)
        let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2))
        from.press(forDuration: 0.1, thenDragTo: from.withOffset(CGVector(dx: 0, dy: 300)), withVelocity: XCUIGestureVelocity(600), thenHoldForDuration: 0)
        Thread.sleep(forTimeInterval: 2.5)
    }

    /// Someone else's song focus: react at the foot with Love (the fifth, the one furthest from the disc), close, hold on the feed row.
    func testFocusReact() throws { try focusReact([]) }
    func testFocusReactReduced() throws { try focusReact(reduced) }
    private func focusReact(_ extra: [String]) throws {
        let app = try focus(8, extra)
        app.buttons["song.8"].tap()
        XCTAssertTrue(app.buttons["focus.close"].waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1.5)
        try reactWithLove(app)
        app.buttons["focus.close"].tap()
        Thread.sleep(forTimeInterval: 2.5)
    }

    /// Jonas's long text: scroll to its foot, react with Love there, close by the mark, hold on the feed row.
    func testFocusReactText() throws { try focusReactText([]) }
    func testFocusReactTextReduced() throws { try focusReactText(reduced) }
    private func focusReactText(_ extra: [String]) throws {
        let app = try focus(6, extra)
        app.buttons["readon.6"].tap()
        XCTAssertTrue(app.buttons["focus.close"].waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1.5)
        for _ in 0..<4 { drag(app, -400, hold: 0.3) }
        Thread.sleep(forTimeInterval: 1)
        try reactWithLove(app)
        app.buttons["focus.close"].tap()
        Thread.sleep(forTimeInterval: 2.5)
    }

    private func reactWithLove(_ app: XCUIApplication) throws {
        let discs = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'React'"))
        let disc = discs.allElementsBoundByIndex.first { $0.isHittable } ?? discs.firstMatch
        disc.tap()
        let love = app.buttons.matching(NSPredicate(format: "label == 'Love'")).allElementsBoundByIndex
        for _ in 0..<30 where !love.contains(where: { $0.isHittable }) { Thread.sleep(forTimeInterval: 0.1) }
        XCTAssertTrue(love.contains { $0.isHittable }, "Love is on screen")
        Thread.sleep(forTimeInterval: 0.8)
        love.first { $0.isHittable }?.tap()
        for _ in 0..<30 where disc.label != "Reacted with Love" { Thread.sleep(forTimeInterval: 0.1) }
        XCTAssertEqual(disc.label, "Reacted with Love")
        Thread.sleep(forTimeInterval: 1)
    }
}
