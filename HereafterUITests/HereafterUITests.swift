import XCTest

/// End-to-end smoke test over the seeded `-uiTesting` store. Guards against crashes on the main flow.
@MainActor
final class HereafterUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-uiTesting"]
    }

    private func openSeededCapsule() {
        let pin = app.buttons["Locked capsule"]
        XCTAssertTrue(pin.waitForExistence(timeout: 10))
        pin.tap()
    }

    func testLockedCapsuleShowsDistanceAndDisabledOpen() throws {
        app.launch()
        openSeededCapsule()

        XCTAssertTrue(app.staticTexts["To unlock"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'away'")).firstMatch.exists)
        XCTAssertFalse(app.buttons["Open capsule"].isEnabled)
        assertFitsOnScreen(app.buttons["Open capsule"])
        attachScreenshot(named: "locked-capsule")
    }

    func testOpeningNearbyCapsuleShowsThenVsNow() throws {
        app.launchArguments.append("-uiTestingNearby")
        app.launch()
        openSeededCapsule()

        let open = app.buttons["Open capsule"]
        XCTAssertTrue(open.waitForExistence(timeout: 5))
        XCTAssertTrue(open.isEnabled)
        open.tap()

        XCTAssertTrue(app.buttons["Add a photo from today"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'Dear future me'")).firstMatch.exists)
        assertFitsOnScreen(app.buttons["Add a photo from today"])
        attachScreenshot(named: "then-vs-now")

        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.buttons["Opened capsule"].waitForExistence(timeout: 5), "pin should flip to opened")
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
