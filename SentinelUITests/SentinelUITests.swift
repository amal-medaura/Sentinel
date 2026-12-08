import XCTest

final class SentinelUITests: XCTestCase {
    func testOnboardingCanReachDashboard() {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)"]
        app.launch()

        if app.buttons["Skip introduction"].waitForExistence(timeout: 2) {
            app.buttons["Skip introduction"].tap()
        }

        XCTAssertTrue(app.tabBars.buttons["Home"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.buttons["Start Smart Scan"].exists)
        XCTAssertTrue(app.buttons["Emergency Exit"].exists)
    }

    func testScannerNavigation() {
        let app = XCUIApplication()
        app.launch()
        if app.buttons["Skip introduction"].waitForExistence(timeout: 1) {
            app.buttons["Skip introduction"].tap()
        }
        app.tabBars.buttons["Scan"].tap()
        XCTAssertTrue(app.staticTexts["Network Scanner"].waitForExistence(timeout: 2))
        app.staticTexts["Network Scanner"].tap()
        XCTAssertTrue(app.navigationBars["Network Scanner"].exists)
    }
}
