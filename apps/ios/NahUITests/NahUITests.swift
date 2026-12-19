import XCTest

final class NahUITests: XCTestCase {
    @MainActor
    func testPlusBloomChooseAndClose() throws {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.staticTexts["Nah?"].waitForExistence(timeout: 5))
        try app.performAccessibilityAudit()

        let plus = app.buttons["plus"]
        plus.tap()
        let ids = ["plus.text", "plus.voice", "plus.photo", "plus.music"]
        XCTAssertTrue(app.buttons[ids[0]].waitForExistence(timeout: 2))
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'plus.'")).count, 4)
        try app.performAccessibilityAudit()

        app.buttons["plus.voice"].tap()
        let title = app.staticTexts["sheet.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 3))
        XCTAssertEqual(title.label, "Voice")
        app.swipeDown(velocity: .fast)  // drags the sheet away
        XCTAssertTrue(title.waitForNonExistence(timeout: 3))

        plus.tap()
        XCTAssertTrue(app.buttons["plus.text"].waitForExistence(timeout: 2))
        plus.tap()  // the close mark
        XCTAssertTrue(app.buttons["plus.text"].waitForNonExistence(timeout: 2))
    }
}
