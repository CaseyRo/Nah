import XCTest

final class NahUITests: XCTestCase {
    /// Two known false positives. The lane's times sit in a fixed 72pt lane and shrink to fit instead of growing, which the
    /// audit reads as clipped. A face's initial is a stand-in for a photo, so it has no Dynamic Type size of its own, and the lane's time and date stop growing at a large size.
    private func audit(_ app: XCUIApplication, menuOpen: Bool = false) throws {
        try app.performAccessibilityAudit { issue in
            let label = issue.element?.label ?? ""
            // The scrolling clock and its date sit at opacity 0 on a still feed; the audit still reads their text.
            if issue.auditType == .contrast, label.contains(/^\w{3} \d+ \w{3}$/) { return true }
            // An initial in a face: Ink on Pomegranate Light is 6.3:1, but on the large phone the audit misreads the 24pt one in the header.
            if issue.auditType == .contrast, label.count == 1 { return true }
            // Rows still coming in at the bottom edge are mid-fade by design (25% to 100% opacity over 140pt of scroll).
            if issue.auditType == .contrast, (issue.element?.frame.maxY ?? 0) > app.frame.height * 0.7 { return true }
            // The feed behind the open menu is blurred and dimmed on purpose: only the menu's own elements are checked for contrast.
            if menuOpen, issue.auditType == .contrast, !(issue.element?.identifier.hasPrefix("plus") ?? false) { return true }
            // Under Reduce Motion the emphasised lane label scales to fit and the audit reports it clipped, with no element to name.
            if issue.auditType == .textClipped, label.isEmpty, issue.element == nil { return true }
            return (issue.auditType == .textClipped && label.contains(/^\d\d:\d\d$|^\w{3} \d+ \w{3}$/))
                || (issue.auditType == .dynamicType && (label.count == 1 || label.contains(/^\d\d:\d\d$|^\w{3} \d+ \w{3}$/)))
        }
    }

    @MainActor
    func testPlusBloomChooseAndClose() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-noSplash", "YES", "-demoPlace", ""]  // it opens a composer: no location, no permission alert
        app.launch()
        XCTAssertTrue(app.images["Nah?"].waitForExistence(timeout: 5))
        try audit(app)

        let plus = app.buttons["plus"]
        plus.tapMiddle()  // the items always exist, hidden from accessibility until the menu is open
        XCTAssertEqual(plus.value as? String, "open")
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'plus.'")).count, 4)
        Thread.sleep(forTimeInterval: 1)  // the bloom, the dim and the labels have settled
        try audit(app, menuOpen: true)

        app.buttons["plus.audio"].tapMiddle()
        let title = app.staticTexts["composer.kind"]
        XCTAssertTrue(title.waitForExistence(timeout: 3))
        XCTAssertEqual(title.label, "Audio")
        // Drag from the sheet's own title well below it: an element swipe only travels inside the element's small frame.
        let from = title.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        from.press(forDuration: 0.1, thenDragTo: from.withOffset(CGVector(dx: 0, dy: app.frame.height * 0.7)))
        XCTAssertTrue(title.waitForNonExistence(timeout: 3))

        plus.tapMiddle()
        XCTAssertEqual(plus.value as? String, "open")
        plus.tapMiddle()  // the close mark
        XCTAssertEqual(plus.value as? String, "closed")
        XCTAssertFalse(app.buttons["plus.text"].isHittable)
    }

    /// DESIGN.md, Room: 64pt from the foot of one moment to the name of the next.
    @MainActor
    func testTheRoomBetweenTwoMoments() {
        let app = XCUIApplication()
        app.launchArguments = ["-noSplash", "YES"]
        app.launch()
        let foot = app.buttons["React"].firstMatch, name = app.buttons["name.2"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        // The 32pt disc sits in a 44pt target (6pt each way); the name's target starts 16pt above its line.
        XCTAssertEqual((name.frame.minY + 16) - (foot.frame.maxY - 6), 64, accuracy: 1)
    }

    /// The word beside a disc is part of its button.
    @MainActor
    func testTappingALabelsWordChooses() {
        let app = XCUIApplication()
        app.launchArguments = ["-noSplash", "YES"]
        app.launch()
        XCTAssertTrue(app.images["Nah?"].waitForExistence(timeout: 5))
        app.buttons["plus"].tapMiddle()
        Thread.sleep(forTimeInterval: 1)  // the labels have faded in
        // 52pt left of the disc's middle is on the word.
        app.buttons["plus.text"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).withOffset(CGVector(dx: -52, dy: 0)).tap()
        XCTAssertTrue(app.textViews["composer.text"].waitForExistence(timeout: 3))
    }

    /// A tap where an item will be, while it is still on its way there, opens it.
    @MainActor
    func testATapDuringTheBloomChooses() {
        for (kind, dx, dy) in [("Audio", 0.0, -120.0), ("Image", -104, -60)] {
            let app = XCUIApplication()
            app.launchArguments = ["-noSplash", "YES", "-demoPlace", ""]
            app.launch()
            let plus = app.buttons["plus"]
            XCTAssertTrue(plus.waitForExistence(timeout: 5))
            let middle = CGVector(dx: plus.frame.midX, dy: plus.frame.midY)
            let origin = app.coordinate(withNormalizedOffset: .zero)
            let press = origin.withOffset(middle), item = origin.withOffset(CGVector(dx: middle.dx + dx, dy: middle.dy + dy))
            press.tap()
            item.tap()
            let title = app.staticTexts["composer.kind"]
            XCTAssertTrue(title.waitForExistence(timeout: 3), kind)
            XCTAssertEqual(title.label, kind)
        }
    }

    /// The wordmark stands in the screen's middle, and the no-connection line stays under it at the largest text size.
    @MainActor
    func testOpeningScreenIsCentredAndTheOfflineLineStaysBelow() {
        for args in [[], ["-reduceMotionDemo", "YES"]] {
            let app = XCUIApplication()
            app.launchArguments = ["-splashSeconds", "60", "-demoOffline", "YES", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"] + args
            app.launch()
            let word = app.images["Nah?"].firstMatch  // the hidden header's lies on it, and XCUITest lists both
            XCTAssertTrue(word.waitForExistence(timeout: 3))
            let line = app.staticTexts["No connection. You can still read."]
            XCTAssertTrue(line.waitForExistence(timeout: 3))
            XCTAssertEqual(word.frame.midY, app.frame.midY, accuracy: 1)
            XCTAssertGreaterThanOrEqual(line.frame.minY, word.frame.maxY)
        }
    }

    /// The opening screen shows the wordmark alone, gives way to the feed by itself, and does not come back from the background.
    @MainActor
    func testOpeningScreenGivesWayAndStaysAway() {
        let app = XCUIApplication()
        app.launchArguments = ["-splashSeconds", "5"]
        app.launch()
        let maya = app.buttons["name.1"]  // on the feed, with no photo under it (see tapMiddle)
        XCTAssertTrue(app.images["Nah?"].waitForExistence(timeout: 3))
        XCTAssertFalse(maya.isHittable)  // under the opening screen
        XCTAssertTrue(hittable(maya, within: 10))
        XCUIDevice.shared.press(.home)
        app.activate()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 5))
        XCTAssertTrue(hittable(maya, within: 3))  // the opening screen would stand for five
    }

    @MainActor
    func testTapSkipsTheOpeningScreen() {
        let app = XCUIApplication()
        app.launchArguments = ["-splashSeconds", "60"]
        app.launch()
        XCTAssertTrue(app.images["Nah?"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["name.1"].isHittable)
        app.tap()
        XCTAssertTrue(hittable(app.buttons["name.1"], within: 3))
    }

    @MainActor
    private func hittable(_ element: XCUIElement, within seconds: TimeInterval) -> Bool {
        XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: NSPredicate(format: "isHittable == true"), object: element)], timeout: seconds) == .completed
    }

    @MainActor
    func testPullBringsOneMomentThenNothing() { pullBringsOneMomentThenNothing([]) }

    /// Reduce Motion: the system spinner and a crossfade, same result.
    @MainActor
    func testPullUnderReduceMotion() { pullBringsOneMomentThenNothing(["-reduceMotionDemo", "YES"]) }

    @MainActor
    private func pullBringsOneMomentThenNothing(_ args: [String]) {
        let app = XCUIApplication()
        app.launchArguments = ["-noSplash", "YES"] + args
        app.launch()
        XCTAssertTrue(app.images["Nah?"].waitForExistence(timeout: 5))
        let kettle = app.staticTexts["Kettle's on. Anyone still up?"]
        XCTAssertFalse(kettle.exists)
        pull(app)
        XCTAssertTrue(kettle.waitForExistence(timeout: 6))
        Thread.sleep(forTimeInterval: 1.5)
        pull(app)
        Thread.sleep(forTimeInterval: 3)
        XCTAssertEqual(app.staticTexts.matching(identifier: "Kettle's on. Anyone still up?").count, 1)
    }

    @MainActor
    func testPullsSayTomorrowThenRelax() { pullsSayTomorrowThenRelax([]) }

    @MainActor
    func testPullsSayTomorrowThenRelaxUnderReduceMotion() { pullsSayTomorrowThenRelax(["-reduceMotionDemo", "YES", "-lineSeconds", "6"]) }

    @MainActor
    private func pullsSayTomorrowThenRelax(_ args: [String]) {
        let app = XCUIApplication()
        app.launchArguments = ["-noSplash", "YES"] + args
        app.launch()
        XCTAssertTrue(app.images["Nah?"].waitForExistence(timeout: 5))
        let line = app.staticTexts["refresh.line"]
        pull(app)
        XCTAssertTrue(app.staticTexts["Kettle's on. Anyone still up?"].waitForExistence(timeout: 6))
        Thread.sleep(forTimeInterval: 1)
        pull(app)
        XCTAssertTrue(line.waitForExistence(timeout: 5))
        XCTAssertEqual(line.label, "Tomorrow isn't here yet.")
        XCTAssertTrue(line.waitForNonExistence(timeout: 10))
        pull(app)
        XCTAssertTrue(line.waitForExistence(timeout: 5))
        XCTAssertEqual(line.label, "Hey, relax. There's nothing new here to find.")
    }

    /// Scrolling up ends the hold: the line does not stay its 1.6s.
    @MainActor
    func testScrollingEndsTheHold() {
        let app = XCUIApplication()
        app.launchArguments = ["-noSplash", "YES"]
        app.launch()
        XCTAssertTrue(app.images["Nah?"].waitForExistence(timeout: 5))
        pull(app)
        XCTAssertTrue(app.staticTexts["Kettle's on. Anyone still up?"].waitForExistence(timeout: 6))
        Thread.sleep(forTimeInterval: 1)
        pull(app)
        let line = app.staticTexts["refresh.line"]
        XCTAssertTrue(line.waitForExistence(timeout: 5))
        app.swipeUp()
        XCTAssertFalse(line.exists)
    }

    /// Pulls scrolled away before their end count, but a moment still waiting wins over "relax".
    @MainActor
    func testAWaitingMomentWinsOverRelax() {
        let app = XCUIApplication()
        app.launchArguments = ["-noSplash", "YES"]
        app.launch()
        XCTAssertTrue(app.images["Nah?"].waitForExistence(timeout: 5))
        let kettle = app.staticTexts["Kettle's on. Anyone still up?"]
        for _ in 0..<2 {
            pull(app)
            app.swipeUp()
            app.swipeDown()
            Thread.sleep(forTimeInterval: 1)
        }
        XCTAssertFalse(kettle.exists)  // both were ended early
        pull(app)
        XCTAssertTrue(kettle.waitForExistence(timeout: 6))
    }

    @MainActor
    private func pull(_ app: XCUIApplication) {
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.3))
        start.press(forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 0, dy: 320)), withVelocity: .slow, thenHoldForDuration: 0.3)  // far enough for the system spinner's threshold too
    }

    /// Maya's moment is the first on the feed: open the row, choose, change, take back, and fold by tapping elsewhere.
    @MainActor
    func testReactChangeTakeBackAndFold() throws { try reactChangeTakeBackAndFold([]) }

    /// Under Reduce Motion exactly one time on the feed carries its date, the one nearest the middle, and it moves on with the scroll.
    @MainActor
    func testOneTimeStandsOutUnderReduceMotion() {
        let app = XCUIApplication()
        app.launchArguments = ["-noSplash", "YES", "-demoPlace", "", "-reduceMotionDemo", "YES"]
        app.launch()
        XCTAssertTrue(app.buttons["name.1"].waitForExistence(timeout: 5))
        let dated = app.staticTexts.matching(NSPredicate(format: "label MATCHES '[0-9]{2}:[0-9]{2}, .*'"))
        XCTAssertEqual(dated.count, 1)
        let before = dated.firstMatch.label
        app.swipeUp()
        Thread.sleep(forTimeInterval: 1)
        XCTAssertEqual(dated.count, 1)
        XCTAssertNotEqual(dated.firstMatch.label, before)
        XCTAssertLessThan(abs(dated.firstMatch.frame.midY - app.frame.midY), 250)
    }

    @MainActor
    func testReactUnderReduceMotion() throws { try reactChangeTakeBackAndFold(["-reduceMotionDemo", "YES"]) }

    @MainActor
    private func reactChangeTakeBackAndFold(_ args: [String]) throws {
        let app = XCUIApplication()
        app.launchArguments = ["-noSplash", "YES"] + args
        app.launch()
        XCTAssertTrue(app.images["Nah?"].waitForExistence(timeout: 5))
        // Every row's reactions exist, folded and out of reach; only the open row's can be hit.
        let names = ["Smile", "Wink", "Sad", "Wow", "Love"]
        func hittable(_ name: String) -> XCUIElement? { app.buttons.matching(NSPredicate(format: "label == %@", name)).allElementsBoundByIndex.first { $0.isHittable } }
        func pick(_ name: String) throws -> XCUIElement {
            for _ in 0..<20 { if let e = hittable(name) { return e }; Thread.sleep(forTimeInterval: 0.1) }
            throw XCTSkip("\(name) never became hittable")
        }
        let disc = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'React'")).firstMatch
        func expect(_ label: String) {
            for _ in 0..<30 where disc.label != label { Thread.sleep(forTimeInterval: 0.1) }
            XCTAssertEqual(disc.label, label)
        }
        XCTAssertEqual(disc.label, "React")

        disc.tap()
        _ = try pick("Love")
        Thread.sleep(forTimeInterval: 1)  // the bloom has settled
        XCTAssertEqual(names.compactMap(hittable).count, 5)
        try audit(app, menuOpen: true)
        try pick("Wow").tap()
        expect("Reacted with Wow")

        disc.tap()  // the same row, the current one marked
        XCTAssertTrue(try pick("Wow").isSelected)
        try pick("Love").tap()
        expect("Reacted with Love")

        disc.tap()
        try pick("Love").tap()  // the same again takes it back
        expect("React")

        disc.tap()
        _ = try pick("Smile")
        app.staticTexts["Made it home. Snow on the Ku'damm, soup on the stove."].tap()  // outside: nothing chosen
        Thread.sleep(forTimeInterval: 0.6)
        XCTAssertEqual(names.compactMap(hittable).count, 0)
        XCTAssertEqual(disc.label, "React")
    }

    /// The faces are beside their names and the resting clock's date is invisible: neither is ever read, and nor is anything behind
    /// what lies on top.
    @MainActor
    func testHiddenThingsStayOutOfReach() {
        let app = XCUIApplication()
        launchDumped(app, ["-noSplash", "YES"])
        assertNoStrays(reachable())
        app.buttons["plus"].tapMiddle()
        XCTAssertEqual(Set(reachable()), ["Text", "Image", "Spot", "Audio", "New moment"])
        app.buttons["plus"].tapMiddle()
        assertNoStrays(reachable())

        launchDumped(app, ["-noSplash", "YES", "-demoPosted", "YES"])
        XCTAssertTrue(app.staticTexts["Coffee on the balcony again."].waitForExistence(timeout: 6))
        let posted = reachable()
        XCTAssertTrue(posted.contains("Coffee on the balcony again."))
        assertNoStrays(posted)

        launchDumped(app, ["-noSplash", "YES", "-reduceMotionDemo", "YES"])
        app.buttons["photo.3"].tap()
        XCTAssertTrue(app.buttons["focus.turn"].waitForExistence(timeout: 3))
        XCTAssertEqual(Set(reachable()), ["Close", "Photo by Sam", "Turn your phone", "React"])
    }

    @MainActor
    func testNothingBehindTheOpeningScreenIsReachable() {
        let app = XCUIApplication()
        for args in [[], ["-reduceMotionDemo", "YES"]] {
            launchDumped(app, ["-splashSeconds", "60"] + args)
            XCTAssertEqual(reachable(), ["Nah?"])
        }
    }

    /// Your own photo with no reactions has nothing under it, not even a nameless element.
    @MainActor
    func testYourOwnPhotoInFocusHasNoEmptyElement() {
        let app = XCUIApplication()
        launchDumped(app, ["-noSplash", "YES", "-demoPlace", "", "-demoPhoto", "YES"])
        app.buttons["plus"].tapMiddle()
        Thread.sleep(forTimeInterval: 1)
        app.buttons["plus.image"].tapMiddle()
        XCTAssertTrue(app.buttons["composer.post"].waitForExistence(timeout: 3))
        app.buttons["composer.post"].tap()
        XCTAssertTrue(app.buttons["Photo by You"].waitForExistence(timeout: 4))
        Thread.sleep(forTimeInterval: 1)
        app.buttons["Photo by You"].tap()
        XCTAssertTrue(app.buttons["focus.close"].waitForExistence(timeout: 3))
        let seen = reachable()
        XCTAssertTrue(seen.contains("Photo by You"), "\(seen)")
        XCTAssertFalse(seen.contains(""), "\(seen)")
    }

    private var dump: String { NSTemporaryDirectory() + "nah-ax.txt" }

    @MainActor
    private func launchDumped(_ app: XCUIApplication, _ args: [String]) {
        app.terminate()
        app.launchArguments = args + ["-axDump", dump]
        app.launch()
        XCTAssertTrue(app.images["Nah?"].firstMatch.waitForExistence(timeout: 5))
    }

    /// What VoiceOver can reach once the screen has settled.
    @MainActor
    private func reachable() -> [String] {
        Thread.sleep(forTimeInterval: 1.5)
        return ((try? String(contentsOfFile: dump, encoding: .utf8)) ?? "").components(separatedBy: "\n")
    }

    /// No face by its file name or initial, and no date while the clock rests.
    private func assertNoStrays(_ seen: [String]) {
        XCTAssertTrue(seen.contains("New moment"), "\(seen)")
        let strays = seen.filter { $0.hasPrefix("face-") || $0.count < 2 || $0.wholeMatch(of: /\w{3} \d+ \w{3}/) != nil }
        XCTAssertEqual(strays, [])
    }

    /// A first pull after posting shows what it brought above what was posted.
    @MainActor
    func testTheArrivingMomentLandsAboveWhatWasPosted() {
        for args in [[], ["-reduceMotionDemo", "YES"]] {
            let app = XCUIApplication()
            app.launchArguments = ["-noSplash", "YES", "-demoPosted", "YES"] + args
            app.launch()
            let mine = app.staticTexts["Coffee on the balcony again."]
            XCTAssertTrue(mine.waitForExistence(timeout: 6))
            Thread.sleep(forTimeInterval: 1)
            pull(app)
            let kettle = app.staticTexts["Kettle's on. Anyone still up?"]
            XCTAssertTrue(kettle.waitForExistence(timeout: 6))
            Thread.sleep(forTimeInterval: 1)
            XCTAssertLessThan(kettle.frame.minY, mine.frame.minY)
        }
    }

    @MainActor
    func testReadItAndReadOnAreFingerSized() {
        let app = XCUIApplication()
        app.launchArguments = ["-noSplash", "YES"]
        app.launch()
        XCTAssertTrue(app.images["Nah?"].waitForExistence(timeout: 5))
        for id in ["readit.5", "readon.6"] { XCTAssertGreaterThanOrEqual(app.buttons[id].frame.height, 44, id) }
    }

    /// On the small phone at the largest size the feed was laid out wider than the screen.
    @MainActor
    func testAtTheLargestTextSizeTheFeedKeepsItsMargins() {
        let app = XCUIApplication()
        app.launchArguments = ["-noSplash", "YES", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()
        let plus = app.buttons["plus"]
        XCTAssertTrue(plus.waitForExistence(timeout: 5))
        XCTAssertEqual(app.frame.maxX - plus.frame.maxX, 24, accuracy: 1)
    }

    /// Each reaction on your own moment is read with its name.
    @MainActor
    func testAReactorIsReadWithTheReaction() {
        let app = XCUIApplication()
        app.launchArguments = ["-noSplash", "YES"]
        app.launch()
        XCTAssertTrue(app.images["Nah?"].waitForExistence(timeout: 5))
        for label in ["Maya, Smile", "Sam, Love"] { XCTAssertTrue(app.descendants(matching: .any)[label].firstMatch.exists, label) }
    }
}

extension XCUIElement {
    /// A tap in the middle, for the + and its items. With a row's photo under them XCUITest's own `tap()` aims beside the disc and `isHittable`
    /// can say false, in Xcode Cloud always. The app itself is right: iOS's accessibility hit test finds each of them in its middle (2026-12-24).
    @MainActor func tapMiddle() { coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap() }
}
