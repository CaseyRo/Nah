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
        let from = kind.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        from.press(forDuration: 0.1, thenDragTo: from.withOffset(CGVector(dx: 0, dy: 400)))
        Thread.sleep(forTimeInterval: 2)
        out += "after: kind \(kind.exists) discard \(app.buttons["composer.discard"].exists) text \(app.textViews["composer.text"].exists)\n"
        try? out.write(toFile: "/tmp/probe.txt", atomically: true, encoding: .utf8)
        try? app.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "/tmp/probe.png"))
    }
}
