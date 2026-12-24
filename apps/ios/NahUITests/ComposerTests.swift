import XCTest

final class ComposerTests: XCTestCase {
    @MainActor
    private func launch(_ args: [String] = [], place: String = "") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-noSplash", "YES", "-demoPlace", place] + args
        app.launch()
        XCTAssertTrue(app.images["Nah?"].waitForExistence(timeout: 5))
        return app
    }

    @MainActor
    private func openComposer(_ app: XCUIApplication, _ kind: String) {
        // In the centre, as a finger does. In Xcode Cloud, at large text sizes, tap() picks a corner of its frame, outside the round button.
        app.buttons["plus"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        Thread.sleep(forTimeInterval: 1)  // the bloom has settled; a tap on an item still travelling misses it
        app.buttons["plus.\(kind)"].tap()
        XCTAssertTrue(app.buttons["composer.close"].waitForExistence(timeout: 3))
    }

    /// The new moment is above the first of the mocked feed (Maya's, from the circle).
    @MainActor
    private func assertOnTop(_ posted: XCUIElement, in app: XCUIApplication) {
        XCTAssertTrue(posted.waitForExistence(timeout: 6))
        let maya = app.staticTexts["Made it home. Snow on the Ku'damm, soup on the stove."]
        XCTAssertTrue(maya.waitForExistence(timeout: 3))
        XCTAssertLessThan(posted.frame.minY, maya.frame.minY)
    }

    /// The word, then the circle in the trailing corner. A button's children are not elements, so this reads the
    /// pixels: above the glyph the circle's fill is at the trailing end, and bare sheet is at the leading end.
    @MainActor
    func testPostReadsWordThenCircleInEveryComposer() {
        let app = launch()
        for kind in ["text", "image", "spot", "audio"] {
            openComposer(app, kind)
            let post = app.buttons["composer.post"]
            XCTAssertEqual(post.label, "Post")
            XCTAssertGreaterThanOrEqual(post.frame.height, 44)
            Thread.sleep(forTimeInterval: 1)  // the sheet has settled
            // 20pt in from the composer's edge; a part-height sheet floats inset, so the edge is found from the close mark, 12pt in.
            XCTAssertEqual(app.frame.maxX - post.frame.maxX, app.buttons["composer.close"].frame.minX + 8, accuracy: 1, kind)
            let image = post.screenshot().image
            let size = image.size
            let sheet = pixel(image, x: 1, y: 1)
            XCTAssertNotEqual(pixel(image, x: size.width - 24, y: size.height / 2 - 18), sheet, "\(kind): no circle at the trailing end")
            XCTAssertEqual(pixel(image, x: 24, y: size.height / 2 - 18), sheet, "\(kind): a circle at the leading end")
            app.buttons["composer.close"].tap()
            XCTAssertTrue(app.buttons["composer.close"].waitForNonExistence(timeout: 4))
        }
    }

    @MainActor
    func testAtTheLargestTextSizeTheWholePlaceSitsAbovePost() {
        let app = launchAtTheLargestTextSize(place: "Friedrichshain-Kreuzberg am Landwehrkanal")
        let place = element(app, "composer.place")
        let post = app.buttons["composer.post"]
        for kind in ["audio", "text"] {
            openComposer(app, kind)
            XCTAssertTrue(place.waitForExistence(timeout: 3))
            Thread.sleep(forTimeInterval: 1)  // the sheet and keyboard have settled
            XCTAssertGreaterThan(place.frame.height, 40, "\(kind): the name wraps")
            XCTAssertLessThanOrEqual(place.frame.maxY, post.frame.minY, kind)
            XCTAssertLessThanOrEqual(post.frame.maxY, app.frame.maxY, kind)
            if kind == "audio" {
                app.buttons["composer.close"].tap()
                XCTAssertTrue(app.buttons["composer.close"].waitForNonExistence(timeout: 4))
            }
        }
        assertReturnEndsThePlace(app, "Friedrichshain-Kreuzberg am Landwehrkanal")
    }

    @MainActor
    func testAtTheLargestStandardTextSizeAnOrdinaryPlaceIsWhole() {
        let app = launch(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryXXXL", "-demoPhoto", "YES"], place: "Prenzlauer Berg")
        openComposer(app, "image")
        let place = element(app, "composer.place")
        XCTAssertTrue(place.waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        let font = UIFont.preferredFont(forTextStyle: .subheadline, compatibleWith: UITraitCollection(preferredContentSizeCategory: .extraExtraExtraLarge))
        let name = ("Prenzlauer Berg" as NSString).size(withAttributes: [.font: UIFont.systemFont(ofSize: font.pointSize, weight: .medium)])
        XCTAssertGreaterThanOrEqual(place.frame.width, name.width.rounded(.up), "the name is cut")
        XCTAssertLessThanOrEqual(place.frame.maxX, app.buttons["composer.post"].frame.minX)
        keep(app, "xxxl place")
    }

    @MainActor
    func testPostWhileTheSongIsLookedUpStillPostsItsPreview() {
        let app = launch(["-demoMusic", "playing", "-demoStoreID", "slow", "-noLinks", "YES"])
        openComposer(app, "audio")
        let row = app.buttons["composer.song.apple-music"]
        XCTAssertTrue(row.waitForExistence(timeout: 3))
        row.tap()
        app.buttons["composer.post"].tap()
        XCTAssertTrue(app.buttons["composer.close"].waitForNonExistence(timeout: 6))
        let posted = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'song.' AND label CONTAINS 'Heroes'")).firstMatch
        XCTAssertTrue(posted.waitForExistence(timeout: 3))
        posted.tap()
        XCTAssertTrue(app.buttons["focus.disc"].waitForExistence(timeout: 5), "posted without its preview")
    }

    @MainActor
    func testAPhotoThatWillNotLoadSaysSo() {
        let app = launch(["-demoPick", "broken"])
        openComposer(app, "image")
        XCTAssertTrue(app.staticTexts["composer.photo.failed"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["composer.post"].isEnabled)
    }

    /// At the 60-character limit the Return's line break is the 61st character.
    @MainActor
    func testReturnEndsAFullLengthPlace() {
        let full = "Friedrichshain-Kreuzberg am Landwehrkanal hinter der Bruecke"
        let app = launchAtTheLargestTextSize(place: full)
        openComposer(app, "audio")
        assertReturnEndsThePlace(app, full)
    }

    @MainActor
    func testAtTheLargestTextSizeTheDiscardButtonsTakeALineEach() {
        let app = launchAtTheLargestTextSize(["-demoText", "Coffee."])
        openComposer(app, "text")
        Thread.sleep(forTimeInterval: 1)  // the sheet and keyboard have settled; an earlier tap misses the close mark
        app.buttons["composer.close"].tap()
        let keep = app.buttons["composer.keep"]
        XCTAssertTrue(keep.waitForExistence(timeout: 3))
        XCTAssertLessThanOrEqual(app.buttons["composer.discard"].frame.maxY, keep.frame.minY)
        XCTAssertEqual(app.buttons["composer.discard"].frame.minX, keep.frame.minX, accuracy: 1)
        XCTAssertEqual(keep.frame.minX, app.buttons["composer.close"].frame.minX + 8, accuracy: 2, "both start on the content margin")
    }

    @MainActor
    private func launchAtTheLargestTextSize(_ args: [String] = [], place: String = "") -> XCUIApplication {
        launch(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"] + args, place: place)
    }

    @MainActor
    private func assertReturnEndsThePlace(_ app: XCUIApplication, _ name: String) {
        let place = element(app, "composer.place")
        XCTAssertTrue(place.waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)  // the sheet has settled
        place.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.9)).tap()  // the caret at the end
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 3))
        place.typeText("\n")
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 3), "Return closes the keyboard")
        XCTAssertEqual(place.value as? String, name)
    }

    /// The RGB of the pixel at a point of the image.
    private func pixel(_ image: UIImage, x: CGFloat, y: CGFloat) -> [UInt8] {
        var rgba = [UInt8](repeating: 0, count: 4)
        let context = CGContext(data: &rgba, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        let at = CGPoint(x: x * image.scale, y: y * image.scale)
        context.draw(image.cgImage!, in: CGRect(x: -at.x, y: at.y + 1 - CGFloat(image.cgImage!.height), width: CGFloat(image.cgImage!.width), height: CGFloat(image.cgImage!.height)))
        return Array(rgba.prefix(3))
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
        XCTAssertTrue(app.buttons["composer.close"].waitForNonExistence(timeout: 4))
        assertOnTop(app.staticTexts["Coffee on the balcony again"], in: app)
    }

    @MainActor
    func testPostMusic() {
        let app = launch()
        openComposer(app, "audio")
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

    /// The preview streams from Apple, so this needs a network, like focus's.
    @MainActor
    func testTheChosenCoverPlaysAndPausesItsPreview() {
        let app = launch()
        openComposer(app, "audio")
        let cover = app.buttons["composer.preview"]
        XCTAssertFalse(cover.exists, "nothing chosen, nothing to hear")
        app.buttons["composer.song.cover-dreams"].tap()
        XCTAssertTrue(cover.waitForExistence(timeout: 3))
        assertLabel(cover, "Play preview of Dreams")  // loaded, and it did not start by itself
        XCTAssertGreaterThanOrEqual(cover.frame.height, 44)
        cover.tap()
        assertLabel(cover, "Pause preview")
        cover.tap()
        assertLabel(cover, "Play preview of Dreams")
        cover.tap()
        app.buttons["composer.song.cover-africa"].tap()
        assertLabel(cover, "Play preview of Africa")  // another song stops it
        cover.tap()
        assertLabel(cover, "Pause preview")
        XCUIDevice.shared.press(.home)
        app.activate()
        assertLabel(cover, "Play preview of Africa")
    }

    // MARK: Apple Music (`-demoMusic` stands in for the system player, which the simulator does not have)

    @MainActor
    func testTheSongPlayingInAppleMusicIsOfferedChosenAndPosted() {
        let app = launch(["-demoMusic", "playing"])
        openComposer(app, "audio")
        let row = app.buttons["composer.song.apple-music"]
        XCTAssertTrue(row.waitForExistence(timeout: 3))
        XCTAssertEqual(row.label, "Playing in Apple Music, Heroes, David Bowie")
        XCTAssertLessThan(row.frame.minY, app.buttons["composer.song.cover-nightswimming"].frame.minY)
        XCTAssertFalse(app.buttons["composer.post"].isEnabled, "offered, not chosen")
        row.tap()
        XCTAssertTrue(row.isSelected)
        XCTAssertFalse(app.buttons["composer.preview"].exists, "no store id, so no preview and nothing that looks like one")
        let line = element(app, "composer.line")
        XCTAssertTrue(line.waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)  // the sheet has grown
        XCTAssertTrue(line.isHittable, "the line is below the fold")
        XCTAssertLessThanOrEqual(line.frame.maxY, app.buttons["composer.post"].frame.minY)
        app.buttons["composer.post"].tap()
        assertOnTop(app.staticTexts["Heroes"], in: app)
    }

    @MainActor
    func testComingBackReadsWhatAppleMusicPlaysNow() {
        let app = launch(["-demoMusic", "changes"])
        openComposer(app, "audio")
        let row = app.buttons["composer.song.apple-music"]
        XCTAssertTrue(row.waitForExistence(timeout: 3))
        XCTAssertEqual(row.label, "Playing in Apple Music, Heroes, David Bowie")
        XCUIDevice.shared.press(.home)
        app.activate()
        assertLabel(row, "Playing in Apple Music, Changes, David Bowie")
    }

    /// The store id is looked up with Apple once the song is chosen, so this needs a network.
    @MainActor
    func testAChosenAppleMusicSongWithAStoreIdCanBeHeard() {
        let app = launch(["-demoMusic", "played", "-demoStoreID", "594061856"])
        openComposer(app, "audio")
        let row = app.buttons["composer.song.apple-music"]
        XCTAssertTrue(row.waitForExistence(timeout: 3))
        XCTAssertEqual(row.label, "Last played in Apple Music, Heroes, David Bowie")
        row.tap()
        let cover = app.buttons["composer.preview"]
        XCTAssertTrue(cover.waitForExistence(timeout: 3))
        assertLabel(cover, "Play preview of Heroes")
        cover.tap()
        assertLabel(cover, "Pause preview")
        Thread.sleep(forTimeInterval: 4)  // some of the sample has played
        let image = cover.screenshot().image
        let edge = pixel(image, x: 4, y: image.size.height - 1.5)  // the progress, along the lower edge
        XCTAssertTrue(edge[0] > 200 && edge[1] < 90 && edge[2] < 80, "no Pomegranate at the lower edge: \(edge)")
    }

    @MainActor
    func testAppleMusicIsAskedOnlyOnItsRow() {
        let app = launch(["-demoMusic", "ask"])
        openComposer(app, "audio")
        let ask = app.buttons["composer.music.ask"], row = app.buttons["composer.song.apple-music"]
        XCTAssertTrue(ask.waitForExistence(timeout: 3))
        XCTAssertFalse(row.exists)
        ask.tap()
        XCTAssertTrue(row.waitForExistence(timeout: 3))
        XCTAssertFalse(ask.exists)
    }

    @MainActor
    func testRefusedOrSilentAppleMusicShowsNoRow() {
        for (demo, song) in [("refused", "refused"), ("none", "nothing played")] {
            let app = launch(["-demoMusic", demo])
            openComposer(app, "audio")
            XCTAssertTrue(app.buttons["composer.song.cover-dreams"].waitForExistence(timeout: 3))
            XCTAssertFalse(app.buttons["composer.song.apple-music"].exists, song)
            XCTAssertFalse(app.buttons["composer.music.ask"].exists, song)
        }
    }

    @MainActor
    private func assertLabel(_ element: XCUIElement, _ label: String) {
        expectation(for: NSPredicate(format: "label == %@", label), evaluatedWith: element)
        waitForExpectations(timeout: 15)
    }

    /// `-demoPhoto YES` preselects a bundled photo: the system picker cannot be driven.
    @MainActor
    func testPostPhoto() {
        let app = launch(["-demoPhoto", "YES"])
        openComposer(app, "image")
        let post = app.buttons["composer.post"]
        XCTAssertTrue(post.isEnabled)
        post.tap()
        XCTAssertTrue(app.staticTexts["composer.kind"].waitForNonExistence(timeout: 4))
        assertOnTop(app.buttons["Photo by You"], in: app)
    }

    @MainActor
    func testCropCancelKeepsDoneAppliesAndReopeningHasTheLastCrop() {
        let app = launch(["-demoPhoto", "YES"])
        openComposer(app, "image")
        let crop = app.buttons["composer.photo.crop"], pick = app.buttons["composer.photo.pick"]
        XCTAssertTrue(crop.waitForExistence(timeout: 3))
        XCTAssertEqual(crop.label, "Crop photo")
        XCTAssertGreaterThanOrEqual(crop.frame.width, 44)
        Thread.sleep(forTimeInterval: 1)
        let whole = pick.frame
        let square = app.buttons["crop.shape.Square"], original = app.buttons["crop.shape.Original"]

        crop.tap()
        XCTAssertTrue(original.waitForExistence(timeout: 3))
        XCTAssertTrue(original.isSelected)
        square.tap()
        XCTAssertTrue(square.isSelected)
        app.buttons["crop.cancel"].tap()
        XCTAssertTrue(square.waitForNonExistence(timeout: 3))
        XCTAssertFalse(app.buttons["composer.discard"].exists)
        XCTAssertEqual(pick.frame.width / pick.frame.height, whole.width / whole.height, accuracy: 0.05)

        crop.tap()
        XCTAssertTrue(square.waitForExistence(timeout: 3))
        square.tap()
        let photo = element(app, "crop.photo")
        XCTAssertEqual(photo.value as? String, "Zoom 100 percent")
        photo.pinch(withScale: 2, velocity: 1)
        XCTAssertNotEqual(photo.value as? String, "Zoom 100 percent")
        photo.doubleTap()
        XCTAssertEqual(photo.value as? String, "Zoom 100 percent")
        photo.pinch(withScale: 2, velocity: 1)
        let zoomed = photo.value as? String
        keep(app, "cropper")
        // A long pull down is the cropper's own drag: it neither closes it nor asks to discard behind it.
        let from = photo.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.05))
        from.press(forDuration: 0.1, thenDragTo: from.withOffset(CGVector(dx: 0, dy: 300)))
        app.buttons["crop.done"].tap()
        XCTAssertTrue(square.waitForNonExistence(timeout: 3))
        XCTAssertFalse(app.buttons["composer.discard"].exists)
        Thread.sleep(forTimeInterval: 1)
        XCTAssertEqual(pick.frame.width / pick.frame.height, 1, accuracy: 0.05, "the composer shows the square")
        keep(app, "cropped")

        crop.tap()
        XCTAssertTrue(square.waitForExistence(timeout: 3))
        XCTAssertTrue(square.isSelected)
        XCTAssertEqual(photo.value as? String, zoomed)
        app.buttons["crop.done"].tap()
        XCTAssertTrue(square.waitForNonExistence(timeout: 3))
        app.buttons["composer.post"].tap()
        assertOnTop(app.buttons["Photo by You"], in: app)
    }

    @MainActor
    func testPostPhotoUnderReduceMotion() {
        let app = launch(["-demoPhoto", "YES", "-reduceMotionDemo", "YES"])
        openComposer(app, "image")
        app.buttons["composer.post"].tap()
        assertOnTop(app.buttons["Photo by You"], in: app)
    }

    @MainActor
    private func typeAndSwipeDown(_ app: XCUIApplication) {
        openComposer(app, "audio")
        app.buttons["composer.song.cover-dreams"].tap()
        Thread.sleep(forTimeInterval: 1)  // the sheet grows for the line; a drag from its old header misses
        let from = app.staticTexts["composer.kind"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        from.press(forDuration: 0.1, thenDragTo: from.withOffset(CGVector(dx: 0, dy: 400)))
        XCTAssertTrue(app.buttons["composer.discard"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["composer.keep"].exists)
    }

    @MainActor
    func testSwipeDownWithSomethingEnteredAsksToDiscardAndDiscards() {
        let app = launch()
        typeAndSwipeDown(app)
        app.buttons["composer.discard"].tap()
        XCTAssertTrue(app.staticTexts["composer.kind"].waitForNonExistence(timeout: 4))
        XCTAssertFalse(app.staticTexts["Dreams"].exists)  // nothing was posted
    }

    @MainActor
    func testKeepItKeepsTheSheetAndTheCloseMarkAsksToo() {
        let app = launch()
        typeAndSwipeDown(app)
        app.buttons["composer.keep"].tap()
        XCTAssertTrue(app.buttons["composer.song.cover-dreams"].waitForExistence(timeout: 2))
        XCTAssertFalse(app.buttons["composer.discard"].exists)
        app.buttons["composer.close"].tap()
        XCTAssertTrue(app.buttons["composer.discard"].waitForExistence(timeout: 3))
        app.buttons["composer.discard"].tap()
        XCTAssertTrue(app.staticTexts["composer.kind"].waitForNonExistence(timeout: 4))
    }

    /// Full screen: no kind label, no handle, and no drag closes it; only the close mark, through the question.
    /// The fade for scrolled lines ends above the first line: its letters are in full ink from their top edge.
    @MainActor
    func testTheFirstLineIsNotFaded() {
        let app = launch()
        openComposer(app, "text")
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 3))
        let text = app.textViews["composer.text"]
        text.typeText("HHHHHHHH")
        Thread.sleep(forTimeInterval: 1)
        let image = app.screenshot().image, scale = image.scale, f = text.frame
        let area = CGRect(x: (f.minX + 6) * scale, y: f.minY * scale, width: 60 * scale, height: 34 * scale).integral
        let (w, h) = (Int(area.width), Int(area.height))
        var grey = [UInt8](repeating: 0, count: w * h)
        CGContext(data: &grey, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: 0)!
            .draw(image.cgImage!.cropping(to: area)!, in: CGRect(x: 0, y: 0, width: w, height: h))
        let darkest = (0..<h).map { grey[($0 * w)..<(($0 + 1) * w)].min()! }
        guard let top = darkest.firstIndex(where: { $0 < 235 }), top + 4 < h else { return XCTFail("no letters found") }
        XCTAssertLessThan(darkest[top + 4], 60, "the letters' ink from the top: \(darkest[top..<min(top + 12, h)])")
    }

    @MainActor
    func testWritingFillsTheScreenAndOnlyTheCloseMarkCloses() {
        let app = launch()
        openComposer(app, "text")
        let close = app.buttons["composer.close"], text = app.textViews["composer.text"]
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 3), "the keyboard is up on arrival")
        Thread.sleep(forTimeInterval: 1)
        XCTAssertFalse(app.staticTexts["composer.kind"].exists)
        XCTAssertLessThan(close.frame.minY, 100, "not a sheet: the close mark is at the top of the screen")
        XCTAssertGreaterThan(close.frame.minY, 20, "below the status bar, which stays")
        text.typeText("Never mind")
        let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08))
        from.press(forDuration: 0.1, thenDragTo: from.withOffset(CGVector(dx: 0, dy: 500)))
        Thread.sleep(forTimeInterval: 1)
        XCTAssertTrue(text.exists)
        XCTAssertFalse(app.buttons["composer.discard"].exists)
        close.tap()
        XCTAssertTrue(app.buttons["composer.keep"].waitForExistence(timeout: 3))
        app.buttons["composer.keep"].tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 3))
        close.tap()
        app.buttons["composer.discard"].tap()
        XCTAssertTrue(close.waitForNonExistence(timeout: 4))
        XCTAssertFalse(app.staticTexts["Never mind"].exists)
    }

    @MainActor
    func testALongTextKeepsItsCaretAboveTheKeyboardAndPosts() {
        let long = String(repeating: "The long walk home, past the canal. ", count: 120)  // over four thousand characters
        let app = launch(["-demoText", long])
        openComposer(app, "text")
        let text = app.textViews["composer.text"], post = app.buttons["composer.post"], keys = app.keyboards.firstMatch
        XCTAssertTrue(keys.waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        assertWritingRoom(text, post: post, keys: keys)
        text.typeText(" Home at last.")
        assertCaretLineShows(text, post: post)
        // Writing in the middle.
        text.swipeDown(velocity: .slow)
        if !keys.exists { text.tap() }
        text.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)).tap()
        XCTAssertTrue(keys.waitForExistence(timeout: 3))
        text.typeText(" Middle.\n\nSnow.\n")
        assertCaretLineShows(text, post: post)
        keep(app, "long text")
        post.tap()
        XCTAssertTrue(post.waitForNonExistence(timeout: 4))
        assertOnTop(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'The long walk home'")).firstMatch, in: app)
    }

    @MainActor
    func testDraggingTheTextDownLowersTheKeyboard() {
        let app = launch(["-demoText", String(repeating: "One line after another.\n", count: 60)])
        openComposer(app, "text")
        let keys = app.keyboards.firstMatch
        XCTAssertTrue(keys.waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        let from = app.textViews["composer.text"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2))
        from.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.98)))
        XCTAssertTrue(keys.waitForNonExistence(timeout: 3))
        XCTAssertTrue(app.buttons["composer.post"].isHittable)
    }

    @MainActor
    func testAtTheLargestTextSizeThreeLinesStayAboveTheFootAndKeyboard() {
        let app = launchAtTheLargestTextSize(["-demoText", String(repeating: "Snow on the canal, soup on the stove, and the long walk home. ", count: 6)], place: "Friedrichshain-Kreuzberg am Landwehrkanal")
        openComposer(app, "text")
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        assertWritingRoom(app.textViews["composer.text"], post: app.buttons["composer.post"], keys: app.keyboards.firstMatch, atLeast: 190)
        keep(app, "largest text")
    }

    /// A still for the eye, kept with the test's result.
    @MainActor
    private func keep(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        (shot.name, shot.lifetime) = (name, .keepAlways)
        add(shot)
    }

    /// The writing ends above the place and Post, which end above the keyboard.
    @MainActor
    private func assertWritingRoom(_ text: XCUIElement, post: XCUIElement, keys: XCUIElement, atLeast: CGFloat = 100) {
        XCTAssertLessThanOrEqual(text.frame.maxY, post.frame.minY)
        XCTAssertLessThanOrEqual(post.frame.maxY, keys.frame.minY)
        XCTAssertTrue(post.isHittable)
        XCTAssertGreaterThanOrEqual(text.frame.height, atLeast)
    }

    /// A tap on the line just typed lands inside the visible editor: the newest character's line is found by reading the pixels
    /// for the caret's tint (the system blue) within the editor's frame.
    @MainActor
    private func assertCaretLineShows(_ text: XCUIElement, post: XCUIElement) {
        XCTAssertLessThanOrEqual(text.frame.maxY, post.frame.minY)
        let shows = (0..<8).contains { _ in
            let image = text.screenshot().image
            Thread.sleep(forTimeInterval: 0.13)  // the caret blinks
            return hasCaret(image)
        }
        XCTAssertTrue(shows, "no caret in the visible text")
    }

    private func hasCaret(_ image: UIImage) -> Bool {
        let cg = image.cgImage!
        let w = cg.width, h = cg.height
        var rgba = [UInt8](repeating: 0, count: w * h * 4)
        let context = CGContext(data: &rgba, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
        return stride(from: 0, to: rgba.count, by: 4).filter { rgba[$0 + 2] > 180 && Int(rgba[$0 + 2]) - Int(rgba[$0]) > 100 }.count > 40
    }

    @MainActor
    func testCloseWithNothingEnteredJustCloses() {
        let app = launch()
        openComposer(app, "audio")
        app.buttons["composer.close"].tap()
        XCTAssertTrue(app.staticTexts["composer.kind"].waitForNonExistence(timeout: 4))
    }

    // MARK: Place (`-demoPlace` stands in for the phone's location)

    @MainActor
    func testThePlaceIsFilledInAndPostedAndClosingAsksNothing() {
        let app = launch(place: "Kollwitzkiez")
        openComposer(app, "text")
        let place = app.textFields["composer.place"]
        expectation(for: NSPredicate(format: "value == 'Kollwitzkiez'"), evaluatedWith: place)
        waitForExpectations(timeout: 3)
        app.buttons["composer.close"].tap()  // a filled-in place alone is not something entered
        XCTAssertTrue(app.buttons["composer.close"].waitForNonExistence(timeout: 4))
        XCTAssertFalse(app.staticTexts["Kollwitzkiez"].exists)  // nothing was posted

        openComposer(app, "text")
        app.textViews["composer.text"].tap()
        app.textViews["composer.text"].typeText("Snow")
        app.buttons["composer.post"].tap()
        assertOnTop(app.staticTexts["Kollwitzkiez"], in: app)
    }

    @MainActor
    func testTheFilledInPlaceCanBeChanged() {
        let app = launch(place: "Prenzlauer Berg")
        openComposer(app, "text")
        app.textViews["composer.text"].tap()
        app.textViews["composer.text"].typeText("Snow")
        let clear = app.buttons["composer.place.clear"], place = app.textFields["composer.place"]
        XCTAssertTrue(clear.waitForExistence(timeout: 3))
        clear.tap()
        XCTAssertTrue(clear.waitForNonExistence(timeout: 2))
        place.tap()
        place.typeText("On the roof")
        app.buttons["composer.post"].tap()
        assertOnTop(app.staticTexts["On the roof"], in: app)
    }

    // MARK: Spot (`-demoSpots YES` stands in for the lookup; with `-demoPlace` nothing is found)

    @MainActor
    func testASpotPickedWithTwoPeopleStandsOnTheFeedAndOnYourPage() {
        let app = launch(["-demoSpots", "YES"])
        openComposer(app, "spot")
        let post = app.buttons["composer.post"], row = app.buttons["spot.row.Plötzensee"]
        XCTAssertFalse(post.isEnabled)
        XCTAssertFalse(element(app, "composer.place").exists, "a spot has no second place")
        XCTAssertTrue(row.waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        keep(app, "spot around")
        app.textFields["spot.search"].tap()
        app.typeText("pl")
        row.tap()
        XCTAssertTrue(post.isEnabled)
        app.textFields["spot.search"].tap()
        app.typeText("\n")  // Done keeps what was chosen
        XCTAssertTrue(row.isSelected)
        let maya = app.buttons["spot.with.Maya"], jonas = app.buttons["spot.with.Jonas"]
        XCTAssertTrue(maya.waitForExistence(timeout: 3))
        maya.tap()
        jonas.tap()
        XCTAssertTrue(maya.isSelected && jonas.isSelected)
        keep(app, "spot chosen")
        post.tap()
        XCTAssertTrue(post.waitForNonExistence(timeout: 4))
        let spot = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'You are at Plötzensee, Wedding, Berlin, with Maya and Jonas'")).firstMatch
        XCTAssertTrue(spot.waitForExistence(timeout: 6))
        Thread.sleep(forTimeInterval: 1)
        keep(app, "spot on the feed")
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'name.' AND label == 'You'")).firstMatch.tap()
        XCTAssertTrue(element(app, "page.head").waitForExistence(timeout: 3))
        XCTAssertTrue(spot.waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        keep(app, "spot on your page")
    }

    @MainActor
    func testAtTheLargestTextSizeASpotWithInitialsStandsOnTheFeed() {
        let app = launchAtTheLargestTextSize(["-demoSpots", "YES"])
        openComposer(app, "spot")
        let row = app.buttons["spot.row.Plötzensee"]
        XCTAssertTrue(row.waitForExistence(timeout: 3))
        for _ in 0..<4 where !row.isHittable { app.swipeUp() }
        row.tap()
        let ana = app.buttons["spot.with.Ana"], bram = app.buttons["spot.with.Bram"]
        XCTAssertTrue(ana.waitForExistence(timeout: 3))
        for person in [ana, bram] {
            for _ in 0..<6 where !person.isHittable { app.buttons["spot.with.Maya"].swipeLeft() }
            person.tap()
        }
        app.buttons["composer.post"].tap()
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label == 'You are at Plötzensee, Wedding, Berlin, with Ana and Bram'")).firstMatch.waitForExistence(timeout: 6))
        Thread.sleep(forTimeInterval: 1)
        keep(app, "spot initials at the largest size")
    }

    @MainActor
    func testATypedSpotWithNothingFoundCanBeShared() {
        let app = launch()
        openComposer(app, "spot")
        let field = app.textFields["spot.search"]
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        keep(app, "spot nothing around")
        Thread.sleep(forTimeInterval: 1)
        field.tap()
        field.typeText("The roof")
        let row = app.buttons["spot.row.The roof"]
        XCTAssertTrue(row.waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["composer.post"].isEnabled, "typed, not chosen")
        field.typeText(String(repeating: "a", count: 90))
        XCTAssertEqual((field.value as? String)?.count, 80, "the field shows what is shared")
        keep(app, "spot typed long")
        app.buttons["spot.search.clear"].tap()
        XCTAssertTrue(app.staticTexts["Type where you are."].waitForExistence(timeout: 3))
        field.tap()
        field.typeText("The roof")
        row.tap()
        app.buttons["composer.post"].tap()
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label == 'You are at The roof'")).firstMatch.waitForExistence(timeout: 6))
    }

    // MARK: Audio

    @MainActor
    func testAChosenSongAndARecordingPutEachOtherAside() {
        let app = launch(["-demoVoice", "YES"])
        openComposer(app, "audio")
        let record = app.buttons["voice.record"], dreams = app.buttons["composer.song.cover-dreams"]
        XCTAssertTrue(record.waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Record your voice"].exists)
        keep(app, "audio")
        dreams.tap()
        XCTAssertTrue(record.waitForNonExistence(timeout: 3))
        keep(app, "audio song")
        dreams.tap()
        XCTAssertTrue(record.waitForExistence(timeout: 3))
        record.tap()
        XCTAssertTrue(dreams.waitForNonExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 2)
        keep(app, "audio recording")
        record.tap()
        XCTAssertTrue(app.buttons["voice.again"].waitForExistence(timeout: 4))
        keep(app, "audio take")
        app.buttons["voice.again"].tap()
        XCTAssertTrue(dreams.waitForExistence(timeout: 3))
    }

    // MARK: Voice (`-demoVoice YES`: "recording" plays out from a bundled clip; the simulator's microphone does not work in tests)

    private func element(_ app: XCUIApplication, _ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    private func firstButton(_ app: XCUIApplication, _ prefix: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", prefix)).firstMatch
    }

    @MainActor
    func testRecordPostPlayAndRead() {
        let app = launch(["-demoVoice", "YES", "-noLinks", "YES", "-musicService", ""])
        openComposer(app, "audio")
        let post = app.buttons["composer.post"], record = app.buttons["voice.record"]
        XCTAssertFalse(post.isEnabled)
        record.tap()
        XCTAssertEqual(record.label, "Stop")
        let words = app.staticTexts["voice.transcript"]
        XCTAssertTrue(words.waitForExistence(timeout: 4))
        expectation(for: NSPredicate(format: "label CONTAINS 'Listen'"), evaluatedWith: words)  // the words arrive one by one
        waitForExpectations(timeout: 5)
        Thread.sleep(forTimeInterval: 3)
        XCTAssertTrue(words.label.contains("That's him"))
        XCTAssertNotEqual(element(app, "voice.time").label, "0:00 of 1:00")
        XCTAssertFalse(post.isEnabled)  // still recording
        record.tap()
        XCTAssertTrue(app.buttons["voice.play"].waitForExistence(timeout: 4))
        XCTAssertTrue(post.isEnabled)
        XCTAssertTrue(app.buttons["voice.again"].exists)
        XCTAssertTrue(words.label.contains("That's him"))  // sealed, shown before posting
        let line = element(app, "composer.line")
        line.tap()
        line.typeText("Blackbird")
        post.tap()
        XCTAssertTrue(app.staticTexts["composer.kind"].waitForNonExistence(timeout: 4))
        assertOnTop(app.staticTexts["Blackbird"], in: app)

        firstButton(app, "play.").tap()  // the posted take plays in focus
        let elapsed = app.staticTexts["focus.elapsed"]
        XCTAssertTrue(elapsed.waitForExistence(timeout: 3))
        XCTAssertEqual(app.buttons["focus.disc"].label, "Pause")
        Thread.sleep(forTimeInterval: 2)
        XCTAssertNotEqual(elapsed.label, "0:00")
        app.buttons["focus.close"].tap()
        XCTAssertTrue(elapsed.waitForNonExistence(timeout: 4))

        firstButton(app, "readit.").tap()  // and reads
        let transcript = app.staticTexts["focus.transcript"]
        XCTAssertTrue(transcript.waitForExistence(timeout: 3))
        XCTAssertTrue(transcript.label.contains("That's him"))
    }

    /// "Read it" borrows its target from above, where the disc is when there is no line.
    @MainActor
    func testWithoutALineTheFootOfTheDiscStillPlays() {
        let app = launch(["-demoVoice", "YES", "-noLinks", "YES", "-musicService", ""])
        openComposer(app, "voice")
        app.buttons["voice.record"].tap()
        Thread.sleep(forTimeInterval: 2)
        app.buttons["voice.record"].tap()
        XCTAssertTrue(app.buttons["voice.play"].waitForExistence(timeout: 4))
        app.buttons["composer.post"].tap()
        XCTAssertTrue(app.staticTexts["composer.kind"].waitForNonExistence(timeout: 4))
        Thread.sleep(forTimeInterval: 2)  // the moment arrives
        firstButton(app, "play.").coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85)).tap()
        XCTAssertTrue(app.buttons["focus.readit"].waitForExistence(timeout: 3))  // only the listening layout has it
    }

    @MainActor
    func testAtTheLargestTextSizeATakesTimeStaysOnOneLine() {
        let app = launchAtTheLargestTextSize(["-demoVoice", "YES"])
        openComposer(app, "audio")
        app.buttons["voice.record"].tap()
        Thread.sleep(forTimeInterval: 2)
        app.buttons["voice.record"].tap()
        XCTAssertTrue(app.buttons["voice.play"].waitForExistence(timeout: 4))
        Thread.sleep(forTimeInterval: 1)
        let time = element(app, "voice.time")
        XCTAssertLessThan(time.frame.height, 80, "wrapped")
        XCTAssertGreaterThan(time.frame.width, time.frame.height * 3)
        keep(app, "largest take")
    }

    @MainActor
    func testDiscardARecording() {
        let app = launch(["-demoVoice", "YES"])
        let before = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'play.'")).count
        openComposer(app, "audio")
        app.buttons["voice.record"].tap()
        XCTAssertTrue(app.staticTexts["voice.transcript"].waitForExistence(timeout: 4))
        let from = app.staticTexts["composer.kind"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        from.press(forDuration: 0.1, thenDragTo: from.withOffset(CGVector(dx: 0, dy: 400)))
        XCTAssertTrue(app.buttons["composer.discard"].waitForExistence(timeout: 3))
        app.buttons["composer.discard"].tap()
        XCTAssertTrue(app.staticTexts["composer.kind"].waitForNonExistence(timeout: 4))
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'play.'")).count, before)
        XCTAssertTrue(app.staticTexts["Made it home. Snow on the Ku'damm, soup on the stove."].exists)
    }

    @MainActor
    func testRecordAgainReplacesTheTake() {
        let app = launch(["-demoVoice", "YES"])
        openComposer(app, "audio")
        app.buttons["voice.record"].tap()
        XCTAssertTrue(app.staticTexts["voice.transcript"].waitForExistence(timeout: 4))
        Thread.sleep(forTimeInterval: 1)
        app.buttons["voice.record"].tap()
        XCTAssertTrue(app.buttons["voice.again"].waitForExistence(timeout: 4))
        app.buttons["voice.again"].tap()
        XCTAssertTrue(app.buttons["voice.record"].waitForExistence(timeout: 3))
        XCTAssertEqual(app.buttons["voice.record"].label, "Record")
        XCTAssertFalse(app.buttons["composer.post"].isEnabled)
    }
}
