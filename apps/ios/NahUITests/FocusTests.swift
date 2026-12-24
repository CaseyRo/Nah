import XCTest

/// A moment on its own: the photo, a voice moment playing and read, a long text, and a song's choice of service.
final class FocusTests: XCTestCase {
    private func launch(_ extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-noSplash", "YES", "-noLinks", "YES", "-musicService", ""] + extra
        app.launch()
        XCTAssertTrue(app.images["Nah?"].waitForExistence(timeout: 5))
        return app
    }

    private func element(_ app: XCUIApplication, _ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    /// Scrolls the feed until the row's control can be hit, then taps it.
    private func tap(_ app: XCUIApplication, _ id: String) {
        let e = app.buttons[id]
        for _ in 0..<12 where !e.isHittable { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(e.isHittable, id)
        e.tap()
    }

    /// `reachable`: under Reduce Motion the feed stays behind focus, which is modal. The audit ignores that trait, so only
    /// issues on what VoiceOver can reach count there (the app's own list, `AXDump`).
    private func audit(_ app: XCUIApplication, reachable: String? = nil) throws {
        let seen = try reachable.map { Set(try String(contentsOfFile: $0, encoding: .utf8).components(separatedBy: "\n")) }
        // A face's initial has no Dynamic Type size of its own.
        try app.performAccessibilityAudit { issue in
            // The covered lane's time can read the same as the caption in focus: the lane ends at x 72.
            if let seen, !seen.contains(issue.element?.label ?? "") || (issue.element?.frame.maxX ?? 0) <= 72 { return true }
            return issue.auditType == .dynamicType && (issue.element?.label.count ?? 0) == 1
        }
    }

    @MainActor
    func testPhotoOpensAndLeavesByDragDown() throws {
        let app = launch()
        tap(app, "photo.3")
        let photo = element(app, "focus.photo")
        XCTAssertTrue(photo.waitForExistence(timeout: 3))
        XCTAssertEqual(photo.label, "Photo by Sam")
        Thread.sleep(forTimeInterval: 0.6)
        try audit(app)
        let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        from.press(forDuration: 0.1, thenDragTo: from.withOffset(CGVector(dx: 0, dy: 400)), withVelocity: .default, thenHoldForDuration: 0)
        XCTAssertTrue(photo.waitForNonExistence(timeout: 4))
        XCTAssertTrue(app.buttons["photo.3"].isHittable)
    }

    /// The photo bleeds into the screen edge with square corners: the zoom's source clip once rounded them on the phone.
    @MainActor
    func testPhotoKeepsSquareCornersAtTheScreenEdge() throws {
        let app = launch()
        tap(app, "photo.3")
        XCTAssertTrue(element(app, "focus.photo").waitForExistence(timeout: 3))
        app.buttons["focus.close"].tap()
        let photo = app.buttons["photo.3"]
        XCTAssertTrue(element(app, "focus.photo").waitForNonExistence(timeout: 4))
        Thread.sleep(forTimeInterval: 0.5)
        let shot = app.screenshot()
        add(XCTAttachment(screenshot: shot))
        // The element's frame includes the image's cropped overflow, so the photo's edges are read off the screen instead.
        let image = try XCTUnwrap(shot.image.cgImage), scale = CGFloat(image.width) / app.frame.width
        var rgba = [UInt8](repeating: 0, count: 4)
        let context = try XCTUnwrap(CGContext(data: &rgba, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                                              space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        func colour(_ x: CGFloat, _ y: CGFloat) -> [Int] {
            guard let dot = image.cropping(to: CGRect(x: floor(x * scale), y: floor(y * scale), width: 1, height: 1)) else { return [] }
            context.draw(dot, in: CGRect(x: 0, y: 0, width: 1, height: 1))
            return rgba.prefix(3).map(Int.init)
        }
        // Read once: every `frame` is a fresh UI query, far too slow for a per-pixel loop.
        let screen = app.frame, middle = photo.frame.midY, ground = colour(2, middle)
        /// Walks from the photo's middle towards an edge until three pixels in a row are the bare ground.
        func edge(_ x: CGFloat, _ step: CGFloat) -> CGFloat {
            var y = middle, run = 0
            while run < 3, y > 0, y < screen.height {
                y += step / scale
                run = zip(colour(x, y), ground).allSatisfy { abs($0 - $1) <= 1 } ? run + 1 : 0
            }
            return y
        }
        for step: CGFloat in [-1, 1] {
            let corner = edge(screen.width - 0.5, step), along = edge(screen.width - 12, step)
            XCTAssertEqual(corner, along, accuracy: 1.5, "the photo's right corner is cut")
        }
    }

    @MainActor
    func testVoiceFromTheDiscPlaysAndPauses() throws {
        let app = launch()
        tap(app, "play.5")
        let disc = app.buttons["focus.disc"], elapsed = app.staticTexts["focus.elapsed"]
        XCTAssertTrue(disc.waitForExistence(timeout: 3))
        XCTAssertEqual(disc.label, "Pause")
        Thread.sleep(forTimeInterval: 2.5)
        XCTAssertNotEqual(elapsed.label, "0:00")
        try audit(app)
        disc.tap()
        XCTAssertEqual(disc.label, "Play")
        let paused = elapsed.label
        Thread.sleep(forTimeInterval: 1.5)
        XCTAssertEqual(elapsed.label, paused)
        XCTAssertFalse(app.staticTexts["focus.transcript"].exists)
        disc.tap()  // playing again, then reading while it plays
        Thread.sleep(forTimeInterval: 1.2)
        app.buttons["focus.readit"].tap()
        XCTAssertTrue(app.staticTexts["focus.transcript"].waitForExistence(timeout: 2))
        Thread.sleep(forTimeInterval: 0.6)
        XCTAssertEqual(app.buttons["focus.disc"].label, "Pause")  // still playing, on the compact row
        let reading = elapsed.label
        Thread.sleep(forTimeInterval: 2)
        XCTAssertNotEqual(elapsed.label, reading)
        try audit(app)
    }

    @MainActor
    func testReadItShowsTheTranscriptAndNothingPlays() throws {
        let app = launch()
        tap(app, "readit.11")
        let transcript = app.staticTexts["focus.transcript"]
        XCTAssertTrue(transcript.waitForExistence(timeout: 3))
        XCTAssertTrue(transcript.label.contains("a blackbird sings"))
        XCTAssertEqual(app.buttons["focus.disc"].label, "Play")
        Thread.sleep(forTimeInterval: 2)
        XCTAssertEqual(app.staticTexts["focus.elapsed"].label, "0:00")
        XCTAssertFalse(app.buttons["focus.readit"].exists)
        try audit(app)
        app.buttons["focus.disc"].tap()  // the compact row plays here
        Thread.sleep(forTimeInterval: 1.5)
        XCTAssertEqual(app.buttons["focus.disc"].label, "Pause")
        XCTAssertNotEqual(app.staticTexts["focus.elapsed"].label, "0:00")
    }

    /// Reduce Motion: focus is a crossfade in place, a tap leaves, and the audit passes in both layouts.
    @MainActor
    func testFocusUnderReduceMotion() throws {
        let dump = NSTemporaryDirectory() + "nah-ax-focus.txt"
        let app = launch(["-reduceMotionDemo", "YES", "-axDump", dump])
        tap(app, "photo.3")
        let photo = element(app, "focus.photo")
        XCTAssertTrue(photo.waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 0.6)
        try audit(app, reachable: dump)
        photo.tap()
        XCTAssertTrue(photo.waitForNonExistence(timeout: 3))
        tap(app, "readit.11")
        XCTAssertTrue(app.staticTexts["focus.transcript"].waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 0.6)
        try audit(app, reachable: dump)
        let disc = app.buttons["focus.disc"]
        disc.tap()
        Thread.sleep(forTimeInterval: 1.2)
        XCTAssertEqual(disc.label, "Pause")
    }

    @MainActor
    func testReadOnOpensALongTextAndAShortOneDoesNot() throws {
        let app = launch()
        app.staticTexts["Made it home. Snow on the Ku'damm, soup on the stove."].tap()
        Thread.sleep(forTimeInterval: 1)
        XCTAssertFalse(element(app, "focus").exists)
        tap(app, "readon.6")
        XCTAssertTrue(app.staticTexts["Ten years in this flat"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Jonas"].exists)
        XCTAssertFalse(app.buttons["focus.disc"].exists)  // no player
        Thread.sleep(forTimeInterval: 0.6)
        try audit(app)
    }

    @MainActor
    func testSongAsksForAServiceOnceAndRemembersIt() throws {
        let app = launch()
        tap(app, "song.8")
        let listen = app.buttons["focus.listen"]
        XCTAssertTrue(listen.waitForExistence(timeout: 3))
        XCTAssertEqual(listen.label, "Listen in Apple Music")
        Thread.sleep(forTimeInterval: 1)
        try audit(app)
        listen.tap()
        let spotify = app.buttons["Spotify"]
        XCTAssertTrue(spotify.waitForExistence(timeout: 3))
        spotify.tap()
        for _ in 0..<30 where listen.label != "Listen in Spotify" { Thread.sleep(forTimeInterval: 0.1) }
        XCTAssertEqual(listen.label, "Listen in Spotify")
        XCTAssertFalse(app.buttons["Change"].exists)
        app.terminate()
        // Again without the launch argument, which outranks what is stored, so a later choice would only show by chance.
        app.launchArguments = ["-noSplash", "YES", "-noLinks", "YES"]
        app.launch()
        XCTAssertTrue(app.images["Nah?"].waitForExistence(timeout: 5))
        tap(app, "song.8")
        XCTAssertTrue(listen.waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        if app.buttons["focus.disc"].label == "Pause" { app.buttons["focus.disc"].tap() }  // nothing else redraws the pill
        for service in ["Tidal", "Spotify"] {
            listen.press(forDuration: 1.2)  // the services again
            let choice = app.buttons[service]
            XCTAssertTrue(choice.waitForExistence(timeout: 3))
            choice.tap()
            for _ in 0..<30 where listen.label != "Listen in \(service)" { Thread.sleep(forTimeInterval: 0.1) }
            XCTAssertEqual(listen.label, "Listen in \(service)")
            Thread.sleep(forTimeInterval: 1)
        }
    }

    /// The cover has exactly the upper half; the two actions are one size, at the foot, clear of the home indicator.
    @MainActor
    func testSongInHalvesWithBothActionsAtTheFoot() throws {
        let app = launch()
        tap(app, "song.8")
        let cover = app.images["Cover of Harvest Moon"], react = app.buttons["focus.react"], listen = app.buttons["focus.listen"]
        XCTAssertTrue(listen.waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        let screen = app.windows.firstMatch.frame
        XCTAssertEqual(cover.frame.height, screen.height / 2, accuracy: 0.5)
        XCTAssertEqual(react.frame.width, listen.frame.width, accuracy: 0.5)
        XCTAssertEqual(react.frame.height, 56, accuracy: 0.5)
        XCTAssertEqual(listen.frame.height, 56, accuracy: 0.5)
        XCTAssertEqual(react.frame.minY, listen.frame.minY, accuracy: 0.5)
        XCTAssertEqual(listen.frame.minX - react.frame.maxX, 12, accuracy: 0.5)
        XCTAssertEqual(listen.frame.maxY, screen.maxY - 34 - 16, accuracy: 0.5)  // 34pt of home indicator
        XCTAssertLessThan(app.buttons["focus.disc"].frame.maxY, listen.frame.minY)
    }

    /// Stacked at the largest text size the React pill grows, and the open row covers all of it.
    @MainActor
    func testTheOpenRowCoversTheTallPillAtTheLargestSize() throws {
        let app = launch(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        tap(app, "song.8")
        let react = app.buttons["focus.react"]
        XCTAssertTrue(react.waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        for _ in 0..<6 where !react.isHittable { app.swipeUp(velocity: .slow) }
        Thread.sleep(forTimeInterval: 1)
        let pill = react.frame.height
        XCTAssertGreaterThan(pill, 56)
        react.tap()
        Thread.sleep(forTimeInterval: 1)
        let rows = app.otherElements.matching(identifier: "Reactions").allElementsBoundByIndex
        XCTAssertGreaterThanOrEqual(rows.map(\.frame.height).max() ?? 0, pill - 0.5)
    }

    /// A song of your own with no sample and nobody's reaction yet: the cover keeps its half and the one action takes the width.
    @MainActor
    func testYourOwnSongWithNoSampleAndNoReactions() throws {
        let app = launch(["-demoMusic", "playing", "-demoPlace", ""])
        app.buttons["plus"].tapMiddle()
        let music = app.buttons["plus.audio"]
        XCTAssertTrue(music.waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        music.tapMiddle()
        let row = app.buttons["composer.song.apple-music"]
        XCTAssertTrue(row.waitForExistence(timeout: 3))
        row.tap()
        app.buttons["composer.post"].tap()
        XCTAssertTrue(app.buttons["composer.close"].waitForNonExistence(timeout: 6))
        let posted = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'song.' AND label CONTAINS 'Heroes'")).firstMatch
        XCTAssertTrue(posted.waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        posted.tap()
        let listen = app.buttons["focus.listen"]
        XCTAssertTrue(listen.waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        let screen = app.windows.firstMatch.frame
        XCTAssertFalse(app.buttons["focus.disc"].exists)
        XCTAssertFalse(app.buttons["focus.react"].exists)
        XCTAssertEqual(listen.frame.width, screen.width - 48, accuracy: 0.5)
        XCTAssertEqual(app.images["Cover of Heroes"].frame.height, screen.height / 2, accuracy: 0.5)
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "no-sample"
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// With one to three reactors your song's left pill shows them and opens the sheet too.
    @MainActor
    func testYourSongWithTwoReactorsOpensEveryone() throws {
        let app = launch()
        tap(app, "song.2")
        let line = app.buttons["reactors.2"], listen = app.buttons["focus.listen"]
        XCTAssertTrue(listen.waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        XCTAssertEqual(line.label, "Reactions from Maya, smile, Sam, love")
        XCTAssertEqual(line.frame.width, listen.frame.width, accuracy: 0.5)
        XCTAssertEqual(line.frame.height, listen.frame.height, accuracy: 0.5)
        line.tap()
        XCTAssertTrue(app.descendants(matching: .any)["Maya, smile"].firstMatch.waitForExistence(timeout: 3))
    }

    /// The cover fills the width from the top edge; the status bar is away until a tap on the cover, and another puts it back.
    @MainActor
    func testSongCoverIsFullBleedAndTheStatusBarStepsAside() throws {
        let app = launch()
        let bar = XCUIApplication(bundleIdentifier: "com.apple.springboard").statusBars.firstMatch
        tap(app, "song.8")
        let cover = app.images["Cover of Harvest Moon"], close = app.buttons["focus.close"]
        XCTAssertTrue(cover.waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        let screen = app.windows.firstMatch.frame
        XCTAssertEqual(cover.frame.minX, 0, accuracy: 0.5)
        XCTAssertEqual(cover.frame.minY, 0, accuracy: 0.5)
        XCTAssertEqual(cover.frame.width, screen.width, accuracy: 0.5)
        XCTAssertEqual(cover.frame.height, screen.height / 2, accuracy: 0.5)
        XCTAssertFalse(bar.exists)
        let mark = close.frame
        XCTAssertGreaterThanOrEqual(mark.height, 44)
        XCTAssertGreaterThanOrEqual(mark.minY, 44)  // clear of the Dynamic Island and notch
        cover.tap()
        XCTAssertTrue(bar.waitForExistence(timeout: 3))
        XCTAssertEqual(close.frame, mark)  // nothing jumps
        XCTAssertEqual(cover.frame.minY, 0, accuracy: 0.5)
        cover.tap()
        XCTAssertTrue(bar.waitForNonExistence(timeout: 3))
        close.tap()
        XCTAssertTrue(bar.waitForExistence(timeout: 4))  // always back on the feed
    }

    /// With the reaction row open, a tap on the cover only folds it; the next one shows the status bar.
    @MainActor
    func testTapThatFoldsTheRowLeavesTheStatusBarAway() throws {
        let app = launch()
        let bar = XCUIApplication(bundleIdentifier: "com.apple.springboard").statusBars.firstMatch
        tap(app, "song.8")
        let cover = app.images["Cover of Harvest Moon"]
        XCTAssertTrue(cover.waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'React'")).firstMatch.tap()
        // Folded rows exist too; only the open row's reactions can be hit.
        let wows = app.buttons.matching(NSPredicate(format: "label == 'Wow'"))
        func open() -> Bool { wows.allElementsBoundByIndex.contains(where: \.isHittable) }
        for _ in 0..<30 where !open() { Thread.sleep(forTimeInterval: 0.1) }
        XCTAssertTrue(open())
        Thread.sleep(forTimeInterval: 1)
        cover.tap()
        for _ in 0..<30 where open() { Thread.sleep(forTimeInterval: 0.1) }
        XCTAssertFalse(open())
        XCTAssertFalse(bar.waitForExistence(timeout: 1))
        cover.tap()
        XCTAssertTrue(bar.waitForExistence(timeout: 3))
    }

    @MainActor
    func testListeningHidesTheStatusBarAndReadingShowsIt() throws {
        let app = launch()
        let bar = XCUIApplication(bundleIdentifier: "com.apple.springboard").statusBars.firstMatch
        tap(app, "play.5")
        XCTAssertTrue(app.buttons["focus.readit"].waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        XCTAssertFalse(bar.exists)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.08, dy: 0.2)).tap()  // the bare ground
        XCTAssertTrue(bar.waitForExistence(timeout: 3))
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.08, dy: 0.2)).tap()
        XCTAssertTrue(bar.waitForNonExistence(timeout: 3))
        app.buttons["focus.readit"].tap()
        XCTAssertTrue(bar.waitForExistence(timeout: 3))
    }

    /// Music, a long text and both voice layouts each close by the mark and by a drag down from the top.
    @MainActor
    func testEveryFocusClosesByTheMarkAndByDrag() throws { try closes([]) }

    @MainActor
    func testEveryFocusClosesUnderReduceMotion() throws { try closes(["-reduceMotionDemo", "YES"]) }

    @MainActor
    private func closes(_ args: [String]) throws {
        let app = launch(args)
        let close = app.buttons["focus.close"]
        for id in ["play.5", "readon.6", "song.8", "readit.11"] {
            for byDrag in [false, true] {
                tap(app, id)
                XCTAssertTrue(close.waitForExistence(timeout: 3), id)
                Thread.sleep(forTimeInterval: 0.8)
                if byDrag {
                    let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3))
                    from.press(forDuration: 0.1, thenDragTo: from.withOffset(CGVector(dx: 0, dy: 400)), withVelocity: .default, thenHoldForDuration: 0)
                } else {
                    close.tap()
                }
                XCTAssertTrue(close.waitForNonExistence(timeout: 4), "\(id) byDrag \(byDrag)")
                Thread.sleep(forTimeInterval: 0.5)
            }
        }
    }

    /// A reaction made in focus is the feed's: the row shows it once focus has closed.
    @MainActor
    func testReactingInFocusShowsOnTheFeedRow() throws {
        let app = launch()
        tap(app, "song.8")
        let disc = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'React'")).firstMatch
        XCTAssertTrue(disc.waitForExistence(timeout: 3))
        XCTAssertEqual(disc.label, "React")
        disc.tap()
        let wow = app.buttons.matching(NSPredicate(format: "label == 'Wow'")).allElementsBoundByIndex
        for _ in 0..<30 where !wow.contains(where: \.isHittable) { Thread.sleep(forTimeInterval: 0.1) }
        Thread.sleep(forTimeInterval: 0.8)
        wow.first { $0.isHittable }?.tap()
        for _ in 0..<30 where disc.label != "Reacted with Wow" { Thread.sleep(forTimeInterval: 0.1) }
        XCTAssertEqual(disc.label, "Reacted with Wow")
        app.buttons["focus.close"].tap()
        XCTAssertTrue(app.buttons["focus.close"].waitForNonExistence(timeout: 4))
        XCTAssertTrue(app.buttons["Reacted with Wow"].waitForExistence(timeout: 3))
    }

}

/// Listening and reading a voice moment at the largest text size.
final class VoiceAtLargestSizeTests: XCTestCase {
    @MainActor
    private func open(_ id: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-noSplash", "YES", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()
        let row = app.buttons[id]
        XCTAssertTrue(app.images["Nah?"].waitForExistence(timeout: 5))
        for _ in 0..<12 where !row.isHittable { app.swipeUp(velocity: .slow) }
        Thread.sleep(forTimeInterval: 1)
        row.tap()
        XCTAssertTrue(app.buttons["focus.close"].waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        return app
    }

    @MainActor
    func testListeningScrollsToTheBottomEdge() {
        let app = open("play.5")
        let scroll = app.scrollViews.containing(.staticText, identifier: "focus.elapsed").firstMatch
        XCTAssertGreaterThan(scroll.frame.maxY, app.frame.maxY - 40)  // the home indicator's room, not 24pt more
    }

    @MainActor
    func testTheReadingTimeStaysOnOneLine() {
        let app = open("readit.5")
        let elapsed = app.staticTexts["focus.elapsed"]
        XCTAssertGreaterThan(elapsed.frame.width, elapsed.frame.height)
        XCTAssertLessThan(elapsed.frame.height, 80)  // one line at this size is about 55pt, two over 100
    }
}

/// From the fourth reactor on, your own moment's reactions are one line that opens everyone.
final class ReactorSheetTests: XCTestCase {
    private func launch(_ extra: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-noSplash", "YES", "-noLinks", "YES", "-musicService", ""] + extra
        app.launch()
        if !extra.contains("-demoPerson") { XCTAssertTrue(app.images["Nah?"].waitForExistence(timeout: 5)) }
        return app
    }

    @MainActor override func tearDown() async throws { XCUIDevice.shared.orientation = .portrait }

    @MainActor private func hittable(_ app: XCUIApplication, _ id: String) -> XCUIElement? {
        app.buttons.matching(identifier: id).allElementsBoundByIndex.first { $0.isHittable }
    }

    @MainActor private func scroll(_ app: XCUIApplication, to id: String) -> XCUIElement {
        for _ in 0..<60 where hittable(app, id) == nil { app.swipeUp(velocity: .slow) }
        Thread.sleep(forTimeInterval: 1)
        return app.buttons[id]
    }

    @MainActor private func row(_ app: XCUIApplication, _ label: String) -> XCUIElement { app.descendants(matching: .any)[label].firstMatch }

    private func keep(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())  // the app's own is cropped when turned
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// Pulls the sheet down by its head until it has gone.
    @MainActor private func dragAway(_ app: XCUIApplication) {
        let title = app.staticTexts["reactors.title"]
        let from = title.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        from.press(forDuration: 0.1, thenDragTo: from.withOffset(CGVector(dx: 0, dy: 600)), withVelocity: .fast, thenHoldForDuration: 0)
        XCTAssertTrue(title.waitForNonExistence(timeout: 4))
    }

    @MainActor
    func testAtAHundredTheLineOpensEveryoneAndTheFeedStays() {
        let app = launch(["-demoCircle", "100", "-demoScrollTo", "10"])
        let line = scroll(app, to: "reactors.10")
        XCTAssertEqual(line.label, "Reactions from Ana, Jonas, Lotte and others")
        XCTAssertGreaterThanOrEqual(line.frame.height, 44)
        XCTAssertLessThan(line.frame.height, 60)  // one line
        let before = line.frame
        keep(app, "line")
        line.tap()
        XCTAssertTrue(row(app, "Ana, wow").waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        keep(app, "sheet-half")
        let last = row(app, "Freya, love")
        for _ in 0..<12 where !last.isHittable { app.swipeUp() }
        XCTAssertTrue(last.isHittable)
        keep(app, "sheet-end")
        last.tap()
        XCTAssertTrue(app.staticTexts["reactors.title"].exists)  // a row does nothing
        app.buttons["reactors.close"].tap()
        XCTAssertTrue(app.staticTexts["reactors.title"].waitForNonExistence(timeout: 4))
        Thread.sleep(forTimeInterval: 1)
        XCTAssertEqual(line.frame.minY, before.minY, accuracy: 1)
    }

    @MainActor
    private func fromYourSong(_ args: [String]) {
        let app = launch(["-demoCircle", "100", "-demoScrollTo", "2"] + args)
        let song = app.buttons["song.2"]
        Thread.sleep(forTimeInterval: 2)
        Thread.sleep(forTimeInterval: 1)
        song.tap()
        XCTAssertTrue(app.buttons["focus.close"].waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        _ = scroll(app, to: "reactors.2")
        keep(app, "focus-song")
        hittable(app, "reactors.2")?.tap()
        XCTAssertTrue(row(app, "Maya, smile").waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        keep(app, "focus-song-sheet")
        dragAway(app)
        XCTAssertTrue(app.buttons["focus.close"].isHittable)  // the drag closed the sheet, not focus
    }

    @MainActor
    func testFocusOnYourSongOpensEveryone() { fromYourSong([]) }

    @MainActor
    func testFocusOnYourSongOpensEveryoneUnderReduceMotion() { fromYourSong(["-reduceMotionDemo", "YES"]) }

    @MainActor
    func testAVoiceKeepsPlayingUnderTheSheet() {
        let app = launch(["-demoReacted", "112", "-demoPerson", "0", "-demoScrollTo", "112"])
        Thread.sleep(forTimeInterval: 2)
        let play = app.buttons["play.112"]
        XCTAssertTrue(play.waitForExistence(timeout: 4))
        play.tap()
        XCTAssertTrue(app.buttons["focus.close"].waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        hittable(app, "reactors.112")?.tap()
        XCTAssertTrue(app.staticTexts["reactors.title"].waitForExistence(timeout: 3))
        let elapsed = app.staticTexts["focus.elapsed"]
        let then = elapsed.label
        Thread.sleep(forTimeInterval: 3)
        XCTAssertNotEqual(elapsed.label, then)
        app.buttons["reactors.close"].tap()
        XCTAssertTrue(app.staticTexts["reactors.title"].waitForNonExistence(timeout: 4))
        XCTAssertTrue(app.buttons["focus.close"].isHittable)
    }

    @MainActor
    func testOverATurnedPhotoTheSheetOpensAndCloses() {
        let app = launch(["-demoReacted", "105", "-demoPerson", "0", "-demoScrollTo", "105"])
        Thread.sleep(forTimeInterval: 2)
        app.buttons["photo.105"].tap()
        XCTAssertTrue(app.buttons["focus.close"].waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        keep(app, "focus-photo")
        XCUIDevice.shared.orientation = .landscapeLeft
        Thread.sleep(forTimeInterval: 2)
        keep(app, "landscape-line")
        hittable(app, "reactors.105")?.tap()
        XCTAssertTrue(row(app, "Maya, smile").waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        keep(app, "landscape-sheet")
        let close = app.buttons["reactors.close"]
        XCTAssertTrue(close.isHittable)
        close.tap()
        XCTAssertTrue(app.staticTexts["reactors.title"].waitForNonExistence(timeout: 4))
        XCTAssertTrue(app.buttons["focus.close"].isHittable)
    }
}
