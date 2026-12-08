import XCTest

@MainActor
final class SentinelUITests: XCTestCase {
    func testOnboardingCanReachDashboard() {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)"]
        app.launch()

        if app.buttons["Skip introduction"].waitForExistence(timeout: 2) {
            app.buttons["Skip introduction"].tap()
        }

        let homeExists = app.tabBars.buttons["Home"].waitForExistence(timeout: 2)
        let smartScanExists = app.buttons["Start Smart Scan"].exists
        let emergencyExitExists = app.buttons["Emergency Exit"].exists
        XCTAssertTrue(homeExists)
        XCTAssertTrue(smartScanExists)
        XCTAssertTrue(emergencyExitExists)
    }

    func testScannerNavigation() {
        let app = XCUIApplication()
        app.launch()
        if app.buttons["Skip introduction"].waitForExistence(timeout: 1) {
            app.buttons["Skip introduction"].tap()
        }
        app.tabBars.buttons["Scan"].tap()
        let scannerExists = app.staticTexts["Network Scanner"].waitForExistence(timeout: 2)
        XCTAssertTrue(scannerExists)
        app.staticTexts["Network Scanner"].tap()
        let navigationExists = app.navigationBars["Network Scanner"].exists
        XCTAssertTrue(navigationExists)
    }
}
