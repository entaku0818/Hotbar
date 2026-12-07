import XCTest

final class LauncherUITests: XCTestCase {
    func testAddPersistAndFailedAppLaunch() {
        let app = XCUIApplication()
        app.launch()
        app.buttons["add-destination"].tap()
        let name = "Missing-\(UUID().uuidString.prefix(6))"
        app.textFields["destination-name"].tap()
        app.textFields["destination-name"].typeText(name)
        app.textFields["destination-url"].tap()
        app.textFields["destination-url"].typeText("hotbar-test-missing-app://open")
        app.buttons["save-destination"].tap()
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", name)).firstMatch.waitForExistence(timeout: 5))
        app.terminate()
        app.launch()
        let tile = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", name)).firstMatch
        XCTAssertTrue(tile.waitForExistence(timeout: 5))
        tile.tap()
        XCTAssertTrue(app.alerts["起動できませんでした"].waitForExistence(timeout: 5))
        app.alerts.buttons["閉じる"].tap()
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "Hotbar iPhone grid"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testInvalidURLCannotBeSavedAndPresetDoesNotLaunch() {
        let app = XCUIApplication()
        app.launch()
        app.buttons["add-destination"].tap()
        XCTAssertFalse(app.buttons["save-destination"].isEnabled)
        app.textFields["destination-name"].tap()
        app.textFields["destination-name"].typeText("Invalid")
        app.textFields["destination-url"].tap()
        app.textFields["destination-url"].typeText("https://example.com/?prompt=test")
        XCTAssertFalse(app.buttons["save-destination"].isEnabled)
        app.buttons["Claude"].tap()
        XCTAssertEqual(app.textFields["destination-name"].value as? String, "Claude")
        XCTAssertTrue(app.buttons["save-destination"].isEnabled)
        app.buttons["キャンセル"].tap()
        XCTAssertTrue(app.buttons["add-destination"].exists)
    }
}
