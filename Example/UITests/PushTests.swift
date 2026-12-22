import XCTest

/// The whole way in a simulator. scripts/simulator.sh runs it, and sends a push each 4 seconds with simctl.
/// BUNDLE_ID is another app with the same texts (the example of 1billion-tauri).
final class PushTests: XCTestCase {
    private let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    private lazy var app = XCUIApplication(bundleIdentifier: ProcessInfo.processInfo.environment["BUNDLE_ID"] ?? "in.clowk.onebillion.example")

    override func setUp() {
        continueAfterFailure = false
    }

    func test1RegisterGivesTheToken() {
        app.launch()

        let button = app.buttons["Register"]

        XCTAssertTrue(button.waitForExistence(timeout: 20))
        button.tap()

        let allow = springboard.alerts.buttons.element(boundBy: 1)

        if allow.waitForExistence(timeout: 10) { allow.tap() }

        wait("device ")
    }

    func test2APushWithTheAppOpen() {
        app.launch()
        wait("received Conta de luz")
    }

    func test3ATapWithTheAppInTheBackground() {
        app.launch()
        wait("received")
        XCUIDevice.shared.press(.home)
        tapTheBanner()
        wait("tapped Conta de luz")
    }

    func test4ATapThatOpensTheApp() {
        app.terminate()
        tapTheBanner()
        wait("tapped Conta de luz")
    }

    private func tapTheBanner() {
        let banner = springboard.otherElements.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Conta de luz'")).firstMatch

        XCTAssertTrue(banner.waitForExistence(timeout: 20))
        banner.tap()
    }

    private func wait(_ text: String) {
        let found = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch

        if !found.waitForExistence(timeout: 20) {
            XCTFail("no \"\(text)\" in \(app.staticTexts.allElementsBoundByIndex.map(\.label))")
        }

        print("SCREEN:", found.label)
    }
}
