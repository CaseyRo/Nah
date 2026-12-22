import XCTest

final class TmpProbe: XCTestCase {
    @MainActor
    func testProbe() {
        for x in [0.5] {
            let app = XCUIApplication()
            app.launchArguments = ["-noSplash", "YES", "-demoPlace", ""]
            app.launch()
            XCTAssertTrue(app.images["Nah?"].waitForExistence(timeout: 5))
            app.buttons["plus"].tap()
            Thread.sleep(forTimeInterval: 1)
            let item = app.buttons["plus.text"]
            let f = item.frame
            item.tap()
            print("DBG", x, f, app.staticTexts["composer.kind"].waitForExistence(timeout: 2))
        }
    }
}
