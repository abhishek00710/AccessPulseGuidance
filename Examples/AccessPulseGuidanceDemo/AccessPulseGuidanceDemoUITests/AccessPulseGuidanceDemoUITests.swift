import XCTest

final class AccessPulseGuidanceDemoUITests: XCTestCase {
    func testLaunchesToPrototype() {
        let app = XCUIApplication()
        app.launchEnvironment["ACCESSPULSE_VOICE"] = "0"
        app.launchEnvironment["ACCESSPULSE_HAPTICS"] = "0"
        app.launch()

        XCTAssertTrue(app.navigationBars["AccessPulse Guidance"].exists)
        XCTAssertTrue(app.buttons["Read full context"].exists)
    }

    func testLaunchConfigurationPrefillsForm() {
        let app = XCUIApplication()
        app.launchEnvironment["ACCESSPULSE_VOICE"] = "0"
        app.launchEnvironment["ACCESSPULSE_HAPTICS"] = "0"
        app.launchEnvironment["ACCESSPULSE_RECIPIENT"] = "Jordan Lee"
        app.launchEnvironment["ACCESSPULSE_ACCOUNT"] = "99887766"
        app.launchEnvironment["ACCESSPULSE_AMOUNT"] = "500.25"
        app.launchEnvironment["ACCESSPULSE_NOTE"] = "Rent payment"
        app.launchEnvironment["ACCESSPULSE_ACKNOWLEDGED"] = "1"
        app.launch()

        XCTAssertTrue(app.staticTexts["5 of 5 steps complete"].exists)
        XCTAssertTrue(app.buttons["Review transfer"].exists)
    }
}
