import XCTest

/// End-to-end smoke test over the seeded `-uiTesting` store. Guards against crashes on the main flow.
@MainActor
final class HereafterUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-uiTesting"]
        app.launch()
    }

    func testLockedCapsuleShowsDistanceAndDisabledOpen() throws {
        let pin = app.buttons["Locked capsule"]
        XCTAssertTrue(pin.waitForExistence(timeout: 10))
        pin.tap()

        XCTAssertTrue(app.staticTexts["To unlock"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'away'")).firstMatch.exists)
        XCTAssertFalse(app.buttons["Open capsule"].isEnabled)
        assertFitsOnScreen(app.buttons["Open capsule"])
        attachScreenshot(named: "locked-capsule")
    }

    /// Catches layout overflow, e.g. an aspect-filled image widening its container past the screen.
    private func assertFitsOnScreen(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        let screen = app.windows.firstMatch.frame
        XCTAssertGreaterThanOrEqual(element.frame.minX, screen.minX, "overflows left", file: file, line: line)
        XCTAssertLessThanOrEqual(element.frame.maxX, screen.maxX, "overflows right", file: file, line: line)
    }

    private func attachScreenshot(named name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
