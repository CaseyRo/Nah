import XCTest

final class TmpProbe: XCTestCase {
    @MainActor
    func testProbe() {
        for x in [0.3, 0.42, 0.5, 0.6, 0.75] {
            let app = XCUIApplication()
            app.launchArguments = ["-noSplash", "YES", "-demoPlace", ""]
            app.launch()
            XCTAssertTrue(app.images["Nah?"].waitForExistence(timeout: 5))
            app.buttons["plus"].tap()
            Thread.sleep(forTimeInterval: 1)
            let item = app.buttons["plus.text"]
            let f = item.frame
            item.coordinate(withNormalizedOffset: CGVector(dx: x, dy: 0.5)).tap()
            print("DBG", x, f, app.staticTexts["composer.kind"].waitForExistence(timeout: 2))
        }
    }
}
