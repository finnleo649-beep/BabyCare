import Foundation
import XCTest

final class BabyCareUITests: XCTestCase {
    private let app = XCUIApplication()

    override func setUpWithError() throws {
        continueAfterFailure = false
        app.launchArguments += ["-UIViewAnimationDragCoefficient", "100"]
        app.launch()
    }

    func testSmokeFlow() {
        waitForHome()
        attachScreenshot("01-home")

        // Add a growth record through the Home quick action.
        tapWhenReady(app.buttons["home.quick.growth"], "Growth quick action missing")
        let heightField = textField(identifier: "growth.heightField", fallbackLabel: "身高（cm）")
        typeText("63.5", into: heightField)
        dismissKeyboard()
        let weightField = textField(identifier: "growth.weightField", fallbackLabel: "体重（kg）")
        typeText("7.1", into: weightField)
        dismissKeyboard()
        let headField = textField(identifier: "growth.headField", fallbackLabel: "头围（cm）")
        typeText("41.5", into: headField)
        dismissKeyboard()
        tapWhenReady(app.buttons["保存"].firstMatch, "Growth save button missing")
        waitForDisappearance(of: heightField, "Growth form did not dismiss")

        tapWhenReady(app.tabBars.buttons["成长"], "Growth tab missing")
        require(app.staticTexts["63.5 cm"].firstMatch, "New growth record did not appear", timeout: 30)
        attachScreenshot("02-growth")

        // Add, view and delete a feeding record.
        tapWhenReady(app.tabBars.buttons["喂养"], "Feeding tab missing")
        tapWhenReady(app.buttons["添加喂养记录"], "Add feeding button missing")
        let amountField = textField(identifier: "feeding.amountField", fallbackLabel: "喂养时长（分钟）")
        typeText("18", into: amountField)
        dismissKeyboard()
        tapWhenReady(app.buttons["保存"].firstMatch, "Feeding save button missing")
        waitForDisappearance(of: amountField, "Feeding form did not dismiss")

        let addedFeeding = app.buttons
            .matching(NSPredicate(format: "label CONTAINS %@", "18 分钟"))
            .firstMatch
        require(addedFeeding, "New feeding record did not appear", timeout: 30)
        attachScreenshot("03-feeding")
        addedFeeding.tap()

        require(app.buttons["删除这条记录"], "Feeding detail did not open", timeout: 30)
        require(app.staticTexts["18 分钟"].firstMatch, "Feeding detail does not show the new amount", timeout: 10)
        attachScreenshot("04-feeding-detail")
        tapWhenReady(app.buttons["删除这条记录"], "Delete button missing")
        tapWhenReady(app.buttons["删除"].firstMatch, "Delete confirmation missing", timeout: 15)
        waitForDisappearance(of: app.buttons["删除这条记录"], "Feeding detail did not close after delete")
        waitForDisappearance(of: addedFeeding, "Deleted feeding record is still listed", timeout: 20)

        // Start sleep, relaunch the app, then end the persisted sleep.
        tapWhenReady(app.tabBars.buttons["睡眠"], "Sleep tab missing")
        tapWhenReady(app.buttons["开始睡眠"], "Start sleep button missing")
        require(app.staticTexts["正在睡眠中"], "Sleep did not start", timeout: 15)
        attachScreenshot("05-sleep-active")
        Thread.sleep(forTimeInterval: 1.0)

        app.terminate()
        app.launch()
        waitForHome()
        tapWhenReady(app.tabBars.buttons["睡眠"], "Sleep tab missing after relaunch")
        require(app.staticTexts["正在睡眠中"], "Ongoing sleep was not restored after relaunch", timeout: 30)
        tapWhenReady(app.buttons["结束睡眠"], "End sleep button missing")
        require(app.buttons["开始睡眠"], "Sleep did not end", timeout: 30)
        attachScreenshot("06-sleep-history")

        // Save the sample profile as real data, then clear only demo records.
        tapWhenReady(app.tabBars.buttons["我的"], "Profile tab missing")
        tapWhenReady(app.buttons["编辑宝宝资料"], "Edit profile button missing")
        tapWhenReady(app.buttons["保存"].firstMatch, "Profile save button missing")
        let confirmSave = app.buttons["确认保存"]
        if confirmSave.waitForExistence(timeout: 5) {
            confirmSave.tap()
        }
        require(app.buttons["编辑宝宝资料"], "Profile sheet did not close", timeout: 30)

        tapWhenReady(app.buttons["清除全部模拟记录"], "Clear demo records button missing")
        let confirmClear = app.buttons
            .matching(NSPredicate(format: "label BEGINSWITH %@", "清除 "))
            .firstMatch
        tapWhenReady(confirmClear, "Clear demo confirmation missing", timeout: 15)
        waitForDisappearance(
            of: app.buttons["清除全部模拟记录"],
            "Demo data card did not clear",
            timeout: 20
        )
        attachScreenshot("07-profile-cleared")

        tapWhenReady(app.tabBars.buttons["首页"], "Home tab missing after clear")
        let demoNotice = app.staticTexts
            .matching(NSPredicate(format: "label CONTAINS %@", "当前包含初始模拟数据"))
            .firstMatch
        XCTAssertFalse(demoNotice.waitForExistence(timeout: 2), "Demo notice is still shown after clearing demo data")

        tapWhenReady(app.tabBars.buttons["成长"], "Growth tab missing after clear")
        require(
            app.staticTexts["63.5 cm"].firstMatch,
            "User growth record was removed together with demo data",
            timeout: 30
        )
        attachScreenshot("08-growth-after-clear")
    }

    // MARK: - Helpers

    private func waitForHome(timeout: TimeInterval = 90) {
        XCTAssertTrue(
            app.wait(for: .runningForeground, timeout: timeout),
            "App did not reach the foreground"
        )
        // The hosted simulator can take a while to finish its first launch and
        // expose a stable accessibility tree; let the UI settle before querying.
        Thread.sleep(forTimeInterval: 10)
        require(
            app.buttons["home.quick.growth"],
            "Home did not finish loading",
            timeout: timeout
        )
    }

    @discardableResult
    private func require(
        _ element: XCUIElement,
        _ message: String,
        timeout: TimeInterval = 30,
        file: StaticString = #filePath,
        line: UInt = #line
    ) -> XCUIElement {
        XCTAssertTrue(element.waitForExistence(timeout: timeout), message, file: file, line: line)
        return element
    }

    private func tapWhenReady(
        _ element: XCUIElement,
        _ message: String,
        timeout: TimeInterval = 30,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        XCTAssertTrue(element.waitForExistence(timeout: timeout), message, file: file, line: line)
        element.tap()
    }

    private func waitForDisappearance(
        of element: XCUIElement,
        _ message: String,
        timeout: TimeInterval = 15,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let predicate = NSPredicate(format: "exists == false")
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        let result = XCTWaiter().wait(for: [expectation], timeout: timeout)
        XCTAssertTrue(result == .completed, message, file: file, line: line)
    }

    private func textField(
        identifier: String,
        fallbackLabel: String,
        timeout: TimeInterval = 30,
        file: StaticString = #filePath,
        line: UInt = #line
    ) -> XCUIElement {
        let byIdentifier = app.textFields[identifier]
        if byIdentifier.waitForExistence(timeout: timeout) {
            return byIdentifier
        }
        let byLabel = app.textFields[fallbackLabel]
        XCTAssertTrue(
            byLabel.waitForExistence(timeout: 10),
            "Missing text field \(identifier) / \(fallbackLabel)",
            file: file,
            line: line
        )
        return byLabel
    }

    private func typeText(_ text: String, into field: XCUIElement) {
        field.tap()
        field.typeText(text)
    }

    private func dismissKeyboard() {
        let done = app.buttons["完成"].firstMatch
        if done.waitForExistence(timeout: 1.5) {
            done.tap()
        }
    }

    private func attachScreenshot(_ name: String) {
        let screenshot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
