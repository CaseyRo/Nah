import XCTest
final class Probe: XCTestCase {
    @MainActor func testProbe() {
        let app = XCUIApplication(); app.launch()
        _ = app.images["Nah?"].waitForExistence(timeout: 5)
        app.buttons["plus"].tap(); Thread.sleep(forTimeInterval: 1.5)
        var out = "plus \(app.buttons["plus"].frame) music \(app.buttons["plus.music"].frame) text \(app.buttons["plus.text"].frame)\n"
        app.buttons["plus.music"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.9)).tap()
        Thread.sleep(forTimeInterval: 2)
        out += "after: kind \(app.staticTexts["composer.kind"].exists) plusval \(app.buttons["plus"].value ?? "")\n"
        try? out.write(toFile: "/tmp/probe.txt", atomically: true, encoding: .utf8)
        try? app.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "/tmp/probe.png"))
    }
}
