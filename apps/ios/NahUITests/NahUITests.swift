import XCTest

final class NahUITests: XCTestCase {
    func testFeedOpens() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.staticTexts["Nah?"].waitForExistence(timeout: 5))
    }
}
