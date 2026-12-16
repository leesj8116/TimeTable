//
//  TimeTableUITests.swift
//  TimeTableUITests
//
//  Created by 이승주 on 5/5/26.
//

import XCTest

final class TimeTableUITests: XCTestCase {

    override func setUpWithError() throws {
        // Put setup code here. This method is called before the invocation of each test method in the class.

        // In UI tests it is usually best to stop immediately when a failure occurs.
        continueAfterFailure = false

        // In UI tests it’s important to set the initial state - such as interface orientation - required for your tests before they run. The setUp method is a good place to do this.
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

    // MARK: - 앱을 나갔다 돌아오면 이번 주를 보여준다

    @MainActor
    func testReturningToAppShowsCurrentWeek() throws {
        let app = launchWithSampleData()

        for button in ["이전 주", "다음 주"] {
            leaveCurrentWeek(app, with: button)
            leaveAndReturn(to: app)
            XCTAssertTrue(currentWeekAppointment(in: app).waitForExistence(timeout: 5))
        }
    }

    @MainActor
    func testReturningToAppKeepsTabAndResetsHiddenTimetable() throws {
        let app = launchWithSampleData()
        leaveCurrentWeek(app, with: "다음 주")
        app.tabBars.buttons["회원"].tap()
        XCTAssertTrue(app.navigationBars["회원"].waitForExistence(timeout: 5))

        leaveAndReturn(to: app)

        XCTAssertTrue(app.navigationBars["회원"].waitForExistence(timeout: 5))
        app.tabBars.buttons["시간표"].tap()
        // 회원 목록에도 같은 이름이 있으므로 목록이 사라진 뒤에 확인한다
        XCTAssertTrue(app.navigationBars["회원"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(currentWeekAppointment(in: app).waitForExistence(timeout: 5))
    }

    @MainActor
    func testReturningToAppKeepsUntouchedAddForm() throws {
        let app = launchWithSampleData()
        leaveCurrentWeek(app, with: "다음 주")
        app.buttons["예약 추가"].firstMatch.tap()
        let form = app.navigationBars["예약 추가"]
        XCTAssertTrue(form.waitForExistence(timeout: 5))

        leaveAndReturn(to: app)

        // 입력한 내용이 없으므로 확인 창 없이 바로 닫혀야 한다
        XCTAssertTrue(form.waitForExistence(timeout: 5))
        form.buttons["취소"].tap()
        XCTAssertTrue(form.waitForNonExistence(timeout: 5))
        XCTAssertTrue(currentWeekAppointment(in: app).waitForExistence(timeout: 5))
    }

    @MainActor
    func testReturningToAppKeepsInputAndClosesAppointmentPicker() throws {
        let app = launchWithSampleData()

        // 다음 주 같은 시간에 예약 두 개를 넣어 겹치게 한다. 첫 예약은 입력 도중 앱을 나갔다 온다
        leaveCurrentWeek(app, with: "다음 주")
        let nameField = openAddForm(in: app)
        nameField.typeText("가을1111")
        leaveAndReturn(to: app)
        XCTAssertEqual(nameField.value as? String, "가을1111")
        saveAddForm(in: app)
        XCTAssertTrue(currentWeekAppointment(in: app).waitForExistence(timeout: 5))

        leaveCurrentWeek(app, with: "다음 주")
        openAddForm(in: app).typeText("겨울2222")
        saveAddForm(in: app)

        // 예약 선택 창을 연 채 나갔다 오면, 그 주로 다시 이동해도 창이 저절로 뜨지 않아야 한다
        app.staticTexts["가을"].firstMatch.tap()
        let choice = app.buttons["가을 10:00~12:00 전체"]
        XCTAssertTrue(choice.waitForExistence(timeout: 5))
        leaveAndReturn(to: app)
        XCTAssertTrue(choice.waitForNonExistence(timeout: 5))
        XCTAssertTrue(currentWeekAppointment(in: app).waitForExistence(timeout: 5))
        leaveCurrentWeek(app, with: "다음 주")
        XCTAssertTrue(app.staticTexts["가을"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(choice.waitForExistence(timeout: 2))
    }

    @MainActor
    private func openAddForm(in app: XCUIApplication) -> XCUIElement {
        app.buttons["예약 추가"].firstMatch.tap()
        let nameField = app.textFields.firstMatch
        XCTAssertTrue(nameField.waitForExistence(timeout: 5))
        nameField.tap()
        return nameField
    }

    @MainActor
    private func saveAddForm(in app: XCUIApplication) {
        let form = app.navigationBars["예약 추가"]
        form.buttons["저장"].tap()
        XCTAssertTrue(form.waitForNonExistence(timeout: 5))
    }

    @MainActor
    private func launchWithSampleData() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["--seed-screenshot-data", "-AppleLanguages", "(ko)", "-AppleLocale", "ko_KR"]
        app.launch()
        XCTAssertTrue(currentWeekAppointment(in: app).waitForExistence(timeout: 10))
        return app
    }

    /// 샘플 데이터는 이번 주에만 있으므로 이 예약이 보이면 이번 주다
    @MainActor
    private func currentWeekAppointment(in app: XCUIApplication) -> XCUIElement {
        app.staticTexts["뽀삐"].firstMatch
    }

    @MainActor
    private func leaveCurrentWeek(_ app: XCUIApplication, with button: String) {
        app.buttons[button].tap()
        XCTAssertTrue(currentWeekAppointment(in: app).waitForNonExistence(timeout: 5))
    }

    @MainActor
    private func leaveAndReturn(to app: XCUIApplication) {
        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 10)
            || app.state == .runningBackgroundSuspended)
        app.activate()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))
    }

    @MainActor
    func testLaunchPerformance() throws {
        // This measures how long it takes to launch your application.
        measure(metrics: [XCTApplicationLaunchMetric()]) {
            XCUIApplication().launch()
        }
    }
}
