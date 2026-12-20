import XCTest

final class NahUITests: XCTestCase {
    /// Two known false positives. The lane's times sit in a fixed 64pt lane and shrink to fit instead of growing, which the
    /// audit reads as clipped. A face's initial is a stand-in for a photo, so it has no Dynamic Type size of its own.
    private func audit(_ app: XCUIApplication, menuOpen: Bool = false) throws {
        try app.performAccessibilityAudit { issue in
            let label = issue.element?.label ?? ""
            // The feed behind the open menu is blurred and dimmed on purpose: only the menu's own elements are checked for contrast.
            if menuOpen, issue.auditType == .contrast, !(issue.element?.identifier.hasPrefix("plus") ?? false) { return true }
            return (issue.auditType == .textClipped && label.contains(/^\d\d:\d\d$|^\w{3} \d+ \w{3}$/))
                || (issue.auditType == .dynamicType && label.count == 1)
        }
    }

    @MainActor
    func testPlusBloomChooseAndClose() throws {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.staticTexts["Nah?"].waitForExistence(timeout: 5))
        try audit(app)

        let plus = app.buttons["plus"]
        plus.tap()  // the items always exist, hidden from accessibility until the menu is open
        XCTAssertEqual(plus.value as? String, "open")
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'plus.'")).count, 4)
        Thread.sleep(forTimeInterval: 1)  // the bloom, the dim and the labels have settled
        try audit(app, menuOpen: true)

        app.buttons["plus.voice"].tap()
        let title = app.staticTexts["sheet.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 3))
        XCTAssertEqual(title.label, "Voice")
        title.swipeDown(velocity: .fast)  // drags the sheet away; the app's own swipe would start on the feed behind it
        XCTAssertTrue(title.waitForNonExistence(timeout: 3))

        plus.tap()
        XCTAssertTrue(app.buttons["plus.text"].isHittable)
        plus.tap()  // the close mark
        XCTAssertEqual(plus.value as? String, "closed")
        XCTAssertFalse(app.buttons["plus.text"].isHittable)
    }
}
