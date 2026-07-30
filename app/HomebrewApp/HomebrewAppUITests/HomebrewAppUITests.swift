//
//  HomebrewAppUITests.swift
//  HomebrewAppUITests
//
//  Created by Denys S on 13.07.2026.
//

import XCTest

final class HomebrewAppUITests: XCTestCase {

    override func setUpWithError() throws {
        // Put setup code here. This method is called before the invocation of each test method in the class.

        // In UI tests it is usually best to stop immediately when a failure occurs.
        continueAfterFailure = false

        // Configure any initial state required by UI tests here before they run.
    }

    override func tearDownWithError() throws {
        // Put teardown code here. This method is called after the invocation of each test method in the class.
    }

    @MainActor
    func testExample() throws {
        // UI tests must launch the application that they test.
        let app = XCUIApplication()
        app.launch()

        // Use XCTAssert and related functions to verify your tests produce the correct results.
        // XCUIAutomation Documentation
        // https://developer.apple.com/documentation/xcuiautomation
    }

    @MainActor
    func testTapTrustPanelShowsContent() throws {
        let app = XCUIApplication()
        app.launch()

        let discoverTab = app.radioButtons["Discover"]
        XCTAssertTrue(discoverTab.waitForExistence(timeout: 10))
        discoverTab.click()

        let manageTapTrustButton = app.buttons["Manage Tap Trust"]
        XCTAssertTrue(manageTapTrustButton.waitForExistence(timeout: 30))
        manageTapTrustButton.click()

        XCTAssertTrue(app.staticTexts["Tap Trust"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Overview"].exists)
        XCTAssertTrue(app.staticTexts["Show"].exists)
        XCTAssertTrue(app.staticTexts["Installed Taps"].exists)
        XCTAssertTrue(app.buttons["Close"].exists)
    }

    @MainActor
    func testLaunchPerformance() throws {
        // This measures how long it takes to launch your application.
        measure(metrics: [XCTApplicationLaunchMetric()]) {
            XCUIApplication().launch()
        }
    }
}
