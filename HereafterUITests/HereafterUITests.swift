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

    func testDebugLocationOverrideUnlocksCapsule() throws {
        app.launch()
        let settings = app.buttons["Settings"]
        XCTAssertTrue(settings.waitForExistence(timeout: 10))
        settings.tap()

        XCTAssertTrue(app.switches["Override location"].waitForExistence(timeout: 5))
        app.buttons["Jump to a capsule"].tap()
        let menuItem = app.buttons["UI test capsule"]
        XCTAssertTrue(menuItem.waitForExistence(timeout: 5))
        menuItem.tap()
        attachScreenshot(named: "settings")
        app.navigationBars.buttons.firstMatch.tap()

        openSeededCapsule()
        let open = app.buttons["Open capsule"]
        XCTAssertTrue(open.waitForExistence(timeout: 5))
        XCTAssertTrue(open.isEnabled, "jumping to the capsule should satisfy the 50 m condition")
    }

    func testDeletingASealedCapsuleRemovesItsPin() throws {
        app.launch()
        openSeededCapsule()

        let delete = app.buttons["Delete capsule"]
        XCTAssertTrue(delete.waitForExistence(timeout: 5))
        delete.tap()
        let confirm = app.buttons["Delete"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5), "deleting should ask for confirmation")
        attachScreenshot(named: "delete-confirmation")
        confirm.tap()

        XCTAssertTrue(app.buttons["Bury here"].waitForExistence(timeout: 5), "should return to the map")
        let pin = app.buttons["Locked capsule"]
        XCTAssertTrue(pin.waitForNonExistence(timeout: 5), "deleted capsule's pin should be gone")
    }

    /// Drives the real system PhotosPicker; needs at least one photo in the simulator's library
    /// (`xcrun simctl addmedia booted some.jpg`). Skips rather than fails when the positional tap doesn't
    /// land on a thumbnail, since the picker's layout varies across iOS versions.
    func testBuryingACapsuleAddsAPin() throws {
        app.launch()
        let bury = app.buttons["Bury here"]
        XCTAssertTrue(bury.waitForExistence(timeout: 10))
        bury.tap()

        app.buttons["Choose a photo"].tap()
        // The system picker is out-of-process and its grid isn't reliably queryable, so wait for it to
        // finish loading and tap the first thumbnail by position (top-left cell, under the header).
        sleep(6)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.16, dy: 0.43)).tap()

        try XCTSkipUnless(
            app.buttons["Choose a different photo"].waitForExistence(timeout: 20),
            "Couldn't pick a photo from the system picker on this simulator")
        let note = app.textFields["Dear future me…"]
        note.tap()
        note.typeText("Bench by the lake")
        app.buttons["Done"].tap()
        app.buttons["Next visit"].tap()
        attachScreenshot(named: "create-capsule")

        let save = app.buttons["Bury it here"]
        XCTAssertTrue(save.isEnabled)
        save.tap()

        XCTAssertTrue(bury.waitForExistence(timeout: 5), "sheet should dismiss")
        let pins = app.buttons.matching(identifier: "Locked capsule")
        XCTAssertEqual(pins.count, 2, "seeded capsule + the one just buried")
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
