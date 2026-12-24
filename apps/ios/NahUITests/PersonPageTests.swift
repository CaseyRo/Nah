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
        // Only times with a date: XCUITest also lists the unseen copy that holds the row open, at the same place.
        let times = app.staticTexts.matching(NSPredicate(format: "label MATCHES '[0-9]{2}:[0-9]{2}, .*'")).allElementsBoundByIndex
            .filter { $0.isHittable }.sorted { $0.frame.minY < $1.frame.minY }
        XCTAssertLessThan(times[0].frame.minY, posted.frame.maxY)  // the posted row's own
        let next = times.first { $0.frame.minY > times[0].frame.maxY }!
        XCTAssertNotNil(times[0].label.range(of: "^\\d\\d:\\d\\d, \\w{3} \\d{1,2} \\w{3}$", options: .regularExpression), times[0].label)
        XCTAssertGreaterThanOrEqual(next.frame.minY - times[0].frame.minY, 66)
        XCTAssertFalse(app.buttons["plus"].isHittable)
    }

    @MainActor
    private func keep(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        (shot.name, shot.lifetime) = (name, .keepAlways)
        add(shot)
    }

    /// From the name on the feed to the question, by the menu.
    @MainActor
    private func ask(_ app: XCUIApplication, from name: String) {
        app.buttons[name].tap()
        XCTAssertTrue(head(app).waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        let more = app.buttons["page.more"]
        XCTAssertEqual(more.label, "More")
        XCTAssertEqual(more.frame.height, 44, accuracy: 1)
        XCTAssertEqual(more.frame.midY, app.buttons["page.back"].frame.midY, accuracy: 1)
        more.tap()
        XCTAssertTrue(app.buttons["End connection"].waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        keep(app, "menu")
        app.buttons["End connection"].tap()
        XCTAssertTrue(app.buttons["page.stay"].waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        keep(app, "question")
    }

    @MainActor
    private func end(_ app: XCUIApplication) {
        app.buttons["page.end"].tap()
        XCTAssertTrue(head(app).waitForNonExistence(timeout: 4))
        Thread.sleep(forTimeInterval: 1.5)
    }

    /// Scrolled past two of Sam's rows: their rows and reactions go, and what was on screen stays where it was.
    @MainActor
    func testEndingWithSamTakesEverythingOfTheirsAndKeepsThePlace() { endWithSam([]) }

    @MainActor
    func testEndingWithSamUnderReduceMotion() { endWithSam(["-reduceMotionDemo", "YES"]) }

    @MainActor
    private func endWithSam(_ args: [String]) {
        let app = launch(args + ["-demoScrollTo", "11"])
        Thread.sleep(forTimeInterval: 3)
        let name = app.buttons["name.11"], below = app.buttons["name.12"]
        XCTAssertTrue(name.isHittable)
        ask(app, from: "name.11")
        app.buttons["page.stay"].tap()
        app.buttons["page.back"].tap()
        XCTAssertTrue(head(app).waitForNonExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        let y = below.frame.minY, gone = name.frame.minY
        keep(app, "feed before")
        ask(app, from: "name.11")
        end(app)
        keep(app, "feed after")
        XCTAssertFalse(app.buttons["name.11"].exists)
        XCTAssertFalse(app.buttons["name.3"].exists)
        XCTAssertFalse(app.staticTexts["Last light on the pier."].exists)
        XCTAssertFalse(app.descendants(matching: .any)["Sam, Love"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["Maya, Smile"].exists)
        // The row under Sam's takes its place or stays put; the feed is nowhere near the top.
        XCTAssertGreaterThanOrEqual(below.frame.minY, gone - 30)
        XCTAssertLessThanOrEqual(below.frame.minY, y + 30)
        XCTAssertFalse(app.buttons["name.1"].isHittable)
    }

    /// From deep in a hundred's feed: Chidi's rows above go, and the one under theirs stays where it was.
    @MainActor
    func testEndingWithAnExtraFromTheFullerFeedKeepsThePlace() {
        let app = launch(["-demoCircle", "100", "-demoScrollTo", "1006"])
        Thread.sleep(forTimeInterval: 3)
        let name = app.buttons["name.1006"]
        XCTAssertTrue(name.isHittable)
        let gone = name.frame.minY
        let below = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'name.'")).allElementsBoundByIndex
            .first { $0.frame.minY > gone + 20 && $0.label != "Chidi" }!
        let id = below.identifier
        keep(app, "hundred before")
        ask(app, from: "name.1006")
        app.buttons["page.stay"].tap()
        app.buttons["page.back"].tap()
        XCTAssertTrue(head(app).waitForNonExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        let y = app.buttons[id].frame.minY
        ask(app, from: "name.1006")
        end(app)
        keep(app, "hundred after")
        for i in 1002...1007 { XCTAssertFalse(app.buttons["name.\(i)"].exists) }
        XCTAssertGreaterThanOrEqual(app.buttons[id].frame.minY, gone - 30)
        XCTAssertLessThanOrEqual(app.buttons[id].frame.minY, y + 30)
    }

    /// A spot you shared since opening the app names them no longer either.
    @MainActor
    func testEndingTakesTheirNameOutOfASpotYouJustShared() {
        let app = launch(["-demoSpots", "YES", "-demoComposer", "spot"])
        let row = app.buttons["spot.row.Westhafen"]
        XCTAssertTrue(row.waitForExistence(timeout: 6))
        Thread.sleep(forTimeInterval: 1)
        row.tap()
        for name in ["Jonas", "Maya"] {
            let person = app.buttons["spot.with.\(name)"]
            XCTAssertTrue(person.waitForExistence(timeout: 3))
            person.tap()
        }
        app.buttons["composer.post"].tap()
        func spot(_ with: String) -> XCUIElement { app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "You are at Westhafen, Moabit, Berlin, with \(with)")).firstMatch }
        XCTAssertTrue(spot("Jonas and Maya").waitForExistence(timeout: 6))
        Thread.sleep(forTimeInterval: 1)
        ask(app, from: "name.1")
        end(app)
        XCTAssertTrue(spot("Jonas").waitForExistence(timeout: 6))
    }

    /// Their row still fades on the feed for a moment: a tap there opens neither their voice nor their page.
    @MainActor
    func testNothingOfTheirsOpensWhileItLeaves() {
        let app = launch(["-demoScrollTo", "11"])
        Thread.sleep(forTimeInterval: 3)
        let voice = app.buttons["play.11"].frame, name = app.buttons["name.11"].frame
        func point(_ f: CGRect) -> XCUICoordinate { app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: f.midX, dy: f.midY)) }
        ask(app, from: "name.11")
        app.buttons["page.end"].tap()
        for f in [voice, name, voice, name] { point(f).tap() }
        Thread.sleep(forTimeInterval: 1)
        keep(app, "after late taps")
        // On a busy machine the row under theirs may have moved up and been opened instead; theirs never.
        XCTAssertFalse(app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Voice from Sam'")).firstMatch.exists)
        XCTAssertFalse(head(app).exists && head(app).label.hasPrefix("Sam"))
    }

    /// Ended from the circle, you are back on the circle, a face fewer, and the feed has lost them too.
    @MainActor
    func testEndingFromTheCircleComesBackToTheCircle() {
        let app = launch(["-circleMoved", "YES"])
        app.buttons["header.circle"].tap()
        XCTAssertTrue(app.buttons["circle.2"].waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        ask(app, from: "circle.2")
        end(app)
        keep(app, "circle without Sam")
        XCTAssertTrue(app.staticTexts["circle.title"].isHittable)
        XCTAssertFalse(app.buttons["circle.2"].exists)
        XCTAssertFalse(app.buttons["circle.100"].exists)  // nobody takes the empty place
        XCTAssertTrue(app.buttons["circle.1"].isHittable)
        app.buttons["page.back"].tap()
        XCTAssertTrue(app.staticTexts["circle.title"].waitForNonExistence(timeout: 3))
        keep(app, "feed after the circle")
        XCTAssertTrue(app.buttons["name.1"].isHittable)
        XCTAssertFalse(app.buttons["name.3"].exists)
    }

    @MainActor
    func testAfterEndingWithSamThePullFindsNothingNew() {
        let app = launch(["-lineSeconds", "6"])
        ask(app, from: "name.3")
        end(app)
        keep(app, "feed without Sam")
        XCTAssertFalse(app.buttons["name.3"].exists)
        let top = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3))
        top.press(forDuration: 0.05, thenDragTo: top.withOffset(CGVector(dx: 0, dy: 450)))
        let line = app.staticTexts["refresh.line"]
        XCTAssertTrue(line.waitForExistence(timeout: 6))
        XCTAssertEqual(line.label, "Tomorrow isn't here yet.")
        XCTAssertFalse(app.staticTexts["Kettle's on. Anyone still up?"].exists)
    }

    @MainActor
    func testStayingConnectedChangesNothing() {
        let app = launch()
        let y = app.buttons["name.3"].frame.minY
        ask(app, from: "name.3")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "End your connection with Sam?")).firstMatch.exists)
        app.buttons["page.stay"].tap()
        XCTAssertTrue(app.buttons["page.stay"].waitForNonExistence(timeout: 3))
        // A swipe down, then a tap outside.
        for swipe in [true, false] {
            Thread.sleep(forTimeInterval: 1)
            app.buttons["page.more"].tap()
            app.buttons["End connection"].tap()
            XCTAssertTrue(app.buttons["page.stay"].waitForExistence(timeout: 3))
            Thread.sleep(forTimeInterval: 1)
            if swipe {
                let from = app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'End your connection'")).firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2))
                from.press(forDuration: 0.1, thenDragTo: from.withOffset(CGVector(dx: 0, dy: 400)))
            } else {
                app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.25)).tap()
            }
            XCTAssertTrue(app.buttons["page.stay"].waitForNonExistence(timeout: 3), "swipe: \(swipe)")
            XCTAssertTrue(head(app).exists)
        }
        app.buttons["page.back"].tap()
        XCTAssertTrue(head(app).waitForNonExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        XCTAssertEqual(app.buttons["name.3"].frame.minY, y, accuracy: 1)
    }

    @MainActor
    func testYourOwnPageHasNoMore() {
        let app = launch()
        app.buttons["header.you"].tap()
        XCTAssertTrue(head(app).waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["page.more"].exists)
    }

    /// The question at the largest text: the buttons take a line each and can be reached.
    @MainActor
    func testTheQuestionAtTheLargestTextSize() {
        let app = launch(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        app.buttons["name.3"].tap()
        XCTAssertTrue(head(app).waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        app.buttons["page.more"].tap()
        app.buttons["End connection"].tap()
        let stay = app.buttons["page.stay"], end = app.buttons["page.end"]
        XCTAssertTrue(stay.waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        keep(app, "question largest")
        app.swipeUp()
        Thread.sleep(forTimeInterval: 1)
        keep(app, "question largest, scrolled")
        XCTAssertLessThanOrEqual(end.frame.maxY, stay.frame.minY)
        XCTAssertTrue(stay.isHittable)
    }

    @MainActor
    func testTheQuestionStill() {
        let app = launch()
        app.buttons["name.3"].tap()
        XCTAssertTrue(head(app).waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        app.buttons["page.more"].tap()
        app.buttons["End connection"].tap()
        XCTAssertTrue(app.buttons["page.stay"].waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        keep(app, "question still")
    }
}

/// A page with a header photo (DESIGN.md, Header photo).
final class HeaderPhotoTests: XCTestCase {
    @MainActor
    private func keep(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        (shot.name, shot.lifetime) = (name, .keepAlways)
        add(shot)
    }

    /// Opens, pulls down, scrolls halfway and past the head, and goes back three ways to the feed as it was.
    @MainActor
    func testOpenScrollAndGoBackLeavesTheFeedAsItWas() {
        let app = XCUIApplication()
        app.launchArguments = ["-noSplash", "YES", "-demoPlace", ""]
        app.launch()
        let name = app.buttons["name.1"], head = app.descendants(matching: .any)["page.head"].firstMatch
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        let y = name.frame.minY
        keep(app, "feed before")
        let edge = app.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0.5)).withOffset(CGVector(dx: 2, dy: 0))
        for way in ["control", "half", "swipe"] {
            name.tap()
            XCTAssertTrue(head.waitForExistence(timeout: 3))
            Thread.sleep(forTimeInterval: 1)
            XCTAssertGreaterThanOrEqual(head.frame.maxY, 400 - 1)
            XCTAssertGreaterThanOrEqual(app.buttons["page.back"].frame.height, 44)
            XCTAssertGreaterThanOrEqual(head.frame.minX, 0)  // the head, not the uncropped picture
            XCTAssertLessThanOrEqual(head.frame.maxX, app.frame.maxX)
            keep(app, "\(way) open")
            if way == "control" {
                let top = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3))
                top.press(forDuration: 0.05, thenDragTo: top.withOffset(CGVector(dx: 0, dy: 400)), withVelocity: .slow, thenHoldForDuration: 1.5)
                Thread.sleep(forTimeInterval: 1)
                // "foot" leaves about 20pt of photo under the controls, where the lane's ground must start below it.
                for (step, d) in [("halfway", -200.0), ("foot", -128.0), ("past", -350.0)] {
                    top.press(forDuration: 0.05, thenDragTo: top.withOffset(CGVector(dx: 0, dy: d)), withVelocity: .slow, thenHoldForDuration: 0.3)
                    Thread.sleep(forTimeInterval: 1)
                    keep(app, step)
                }
                app.buttons["page.back"].tap()
            } else if way == "half" {
                edge.press(forDuration: 0.05, thenDragTo: edge.withOffset(CGVector(dx: 90, dy: 0)), withVelocity: .slow, thenHoldForDuration: 0.5)
                Thread.sleep(forTimeInterval: 1)
                XCTAssertTrue(head.exists)
                keep(app, "half let go")
                app.buttons["page.back"].tap()
            } else {
                edge.press(forDuration: 0.05, thenDragTo: edge.withOffset(CGVector(dx: 320, dy: 0)))
            }
            XCTAssertTrue(head.waitForNonExistence(timeout: 3), way)
            Thread.sleep(forTimeInterval: 1)
            XCTAssertEqual(name.frame.minY, y, accuracy: 1, way)
            keep(app, "\(way) back")
        }
    }
}
