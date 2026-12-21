import XCTest
final class Probe: XCTestCase {
    @MainActor func testProbe() {
        let app = XCUIApplication(); app.launch()
        _ = app.images["Nah?"].waitForExistence(timeout: 5)
        app.buttons["plus"].tap(); Thread.sleep(forTimeInterval: 1)
        app.buttons["plus.text"].tap()
        _ = app.staticTexts["composer.kind"].waitForExistence(timeout: 3)
        let text = app.textViews["composer.text"]; text.tap(); text.typeText("Never mind")
        let kind = app.staticTexts["composer.kind"]
        var out = "kind \(kind.frame)\n"
        func tryIt(_ name: String, _ f: () -> Void) {
            f(); Thread.sleep(forTimeInterval: 1.5)
            out += "\(name): discard \(app.buttons["composer.discard"].exists)\n"
            if app.buttons["composer.keep"].exists { app.buttons["composer.keep"].tap(); Thread.sleep(forTimeInterval: 0.5) }
        }
        let from = kind.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        let bottom = app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.98))
        tryIt("toBottom") { from.press(forDuration: 0.1, thenDragTo: bottom) }
        tryIt("toBottomFast") { from.press(forDuration: 0.05, thenDragTo: bottom, withVelocity: .fast, thenHoldForDuration: 0.1) }
        tryIt("toBottomSlow") { from.press(forDuration: 0.1, thenDragTo: bottom, withVelocity: .slow, thenHoldForDuration: 0.3) }
        try? out.write(toFile: "/tmp/probe.txt", atomically: true, encoding: .utf8)
        try? app.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "/tmp/probe.png"))
    }
}
