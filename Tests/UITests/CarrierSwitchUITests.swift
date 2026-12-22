import XCTest

final class CarrierSwitchUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func scrollUntilHittable(_ element: XCUIElement, in app: XCUIApplication) -> Bool {
        for _ in 0..<14 {
            if element.exists && element.isHittable { return true }
            app.swipeUp()
            Thread.sleep(forTimeInterval: 0.35)
        }
        return element.exists && element.isHittable
    }

    func testSwitchFlowWithDemoData() {
        let app = XCUIApplication()
        app.launchArguments = ["--demo-ready"]
        app.launch()

        XCTAssertTrue(app.staticTexts["双通道就绪：worse_query 优先 · hotd0g 回退"].waitForExistence(timeout: 8))
        let cmcc = app.buttons["target-cmcc"]
        XCTAssertTrue(cmcc.waitForExistence(timeout: 8))
        cmcc.tap()

        let switchButton = app.buttons["switch-button"]
        XCTAssertTrue(switchButton.waitForExistence(timeout: 3))
        XCTAssertTrue(switchButton.label.contains("CMCC"), "button should reflect the selected target")
        XCTAssertTrue(scrollUntilHittable(switchButton, in: app), "switch button should be reachable")
        switchButton.tap()

        let alert = app.alerts["确认切换？"]
        XCTAssertTrue(alert.waitForExistence(timeout: 3))
        alert.buttons["备份并切换"].tap()

        XCTAssertTrue(app.staticTexts["切换完成"].waitForExistence(timeout: 6))
        XCTAssertTrue(app.staticTexts["中国移动 · 46000"].exists)
        XCTAssertTrue(app.staticTexts["CMHK · 45412"].exists)

        app.buttons["完成"].tap()
        XCTAssertTrue(app.buttons["switch-button"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["switch-button"].label.contains("当前已是此配置"))
    }

    func testSlotAndCarrierChoices() {
        let app = XCUIApplication()
        app.launchArguments = ["--demo-ready"]
        app.launch()

        XCTAssertTrue(app.buttons["slot-1"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.buttons["slot-2"].exists)
        XCTAssertTrue(app.buttons["target-cmhk"].exists)
        XCTAssertTrue(app.buttons["target-ctm"].exists)

        app.buttons["slot-2"].tap()
        XCTAssertTrue(app.staticTexts["卡2 · 当前指向"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["slot-2"].isSelected)

        let cmhk = app.buttons["target-cmhk"]
        XCTAssertTrue(scrollUntilHittable(cmhk, in: app))
        cmhk.tap()

        let switchButton = app.buttons["switch-button"]
        XCTAssertTrue(switchButton.waitForExistence(timeout: 3))

        for identifier in ["check-slot", "check-data", "check-restart"] {
            let row = app.buttons[identifier]
            XCTAssertTrue(scrollUntilHittable(row, in: app), "missing checklist row: \(identifier)")
            row.tap()
        }

        XCTAssertTrue(scrollUntilHittable(switchButton, in: app))
        XCTAssertTrue(switchButton.label.contains("CMHK"))
        XCTAssertTrue(switchButton.isEnabled)
        switchButton.tap()

        let alert = app.alerts["确认切换？"]
        XCTAssertTrue(alert.waitForExistence(timeout: 3))
        alert.buttons["备份并切换"].tap()

        XCTAssertTrue(app.staticTexts["切换完成"].waitForExistence(timeout: 6))
        XCTAssertTrue(app.staticTexts["CMHK · 45412"].exists)
        XCTAssertTrue(app.staticTexts["CTM · 45501"].exists)

        app.buttons["完成"].tap()
        XCTAssertTrue(app.buttons["switch-button"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["switch-button"].label.contains("当前已是此配置"))
    }

    func testAutoDetectsCurrentDataCard() {
        let app = XCUIApplication()
        app.launchArguments = ["--demo-ready", "--demo-auto-data-slot2"]
        app.launch()

        XCTAssertTrue(app.staticTexts["当前蜂窝数据卡：卡2 · CTM（自动识别）"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["卡2 · 当前指向"].exists)
        XCTAssertTrue(app.buttons["slot-2"].isSelected)

        app.buttons["slot-1"].tap()
        XCTAssertTrue(app.staticTexts["卡1 · 当前指向"].waitForExistence(timeout: 3))
        let useDataSlot = app.buttons["use-data-slot"]
        XCTAssertTrue(useDataSlot.waitForExistence(timeout: 3))
        useDataSlot.tap()
        XCTAssertTrue(app.staticTexts["卡2 · 当前指向"].waitForExistence(timeout: 3))
    }

    func testNeedsAccessAndDiagnostics() {
        let app = XCUIApplication()
        app.launchArguments = ["--demo-needs-access"]
        app.launch()

        XCTAssertTrue(app.staticTexts["尚未取得文件访问权限"].waitForExistence(timeout: 8))
        let diagnosticsButton = app.buttons["diagnostics-button"]
        XCTAssertTrue(diagnosticsButton.waitForExistence(timeout: 3))
        XCTAssertTrue(scrollUntilHittable(diagnosticsButton, in: app))
        diagnosticsButton.tap()
        XCTAssertTrue(app.staticTexts["当前环境"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.navigationBars["信息与诊断"].exists)
        XCTAssertTrue(app.staticTexts["文件访问"].exists)
        app.buttons["关闭"].tap()
        XCTAssertTrue(app.staticTexts["尚未取得文件访问权限"].waitForExistence(timeout: 3))
    }

    func testAllBackupsAndRestoreFlow() {
        let app = XCUIApplication()
        app.launchArguments = ["--demo-ready", "--demo-with-backup"]
        app.launch()

        let allBackups = app.buttons["all-backups-button"]
        XCTAssertTrue(allBackups.waitForExistence(timeout: 8))
        XCTAssertTrue(scrollUntilHittable(allBackups, in: app))
        allBackups.tap()

        XCTAssertTrue(app.navigationBars["全部历史备份"].waitForExistence(timeout: 4))
        let restore = app.buttons["restore-backup-button"]
        XCTAssertTrue(restore.waitForExistence(timeout: 3))
        restore.tap()

        let alert = app.alerts["恢复这个备份？"]
        XCTAssertTrue(alert.waitForExistence(timeout: 3))
        alert.buttons["恢复"].tap()

        XCTAssertTrue(app.staticTexts["已恢复备份"].waitForExistence(timeout: 6))
        XCTAssertTrue(app.staticTexts["CMHK · 45412"].exists)
        app.buttons["完成"].tap()
        XCTAssertTrue(app.buttons["all-backups-button"].waitForExistence(timeout: 3))
    }

    func testDeleteOldAndSingleBackups() {
        let app = XCUIApplication()
        app.launchArguments = ["--demo-ready", "--demo-with-backup", "--demo-old-backups"]
        app.launch()

        let allBackups = app.buttons["all-backups-button"]
        XCTAssertTrue(allBackups.waitForExistence(timeout: 8))
        XCTAssertTrue(scrollUntilHittable(allBackups, in: app))
        allBackups.tap()

        let deleteButtons = app.buttons.matching(identifier: "delete-backup-button")
        let cleanUp = app.buttons["delete-old-backups-button"]
        XCTAssertTrue(cleanUp.waitForExistence(timeout: 4))
        XCTAssertEqual(deleteButtons.count, 3)

        // Cancelling changes nothing; confirming keeps the newest and the manual one.
        cleanUp.tap()
        let cleanUpAlert = app.alerts["删除 1 份旧的自动备份？"]
        XCTAssertTrue(cleanUpAlert.waitForExistence(timeout: 3))
        cleanUpAlert.buttons["取消"].tap()
        XCTAssertEqual(deleteButtons.count, 3)
        cleanUp.tap()
        XCTAssertTrue(cleanUpAlert.waitForExistence(timeout: 3))
        cleanUpAlert.buttons["删除"].tap()
        expectation(for: NSPredicate(format: "count == 2"), evaluatedWith: deleteButtons)
        waitForExpectations(timeout: 3)
        XCTAssertFalse(cleanUp.exists)
        XCTAssertTrue(app.staticTexts["手工备份"].exists)

        for remaining in [1, 0] {
            deleteButtons.element(boundBy: 0).tap()
            let alert = app.alerts["删除这个备份？"]
            XCTAssertTrue(alert.waitForExistence(timeout: 3))
            alert.buttons["删除"].tap()
            expectation(for: NSPredicate(format: "count == \(remaining)"), evaluatedWith: deleteButtons)
            waitForExpectations(timeout: 3)
        }
        XCTAssertTrue(app.staticTexts["还没有历史备份"].waitForExistence(timeout: 3))
    }

    func testManualBundleLinksLockToggle() {
        let app = XCUIApplication()
        app.launchArguments = ["--demo-ready"]
        app.launch()

        XCTAssertTrue(app.staticTexts["双通道就绪：worse_query 优先 · hotd0g 回退"].waitForExistence(timeout: 8))
        let toggle = app.switches["bundlelinks-lock-toggle"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 3))
        XCTAssertEqual(toggle.value as? String, "1")

        let cmcc = app.buttons["target-cmcc"]
        XCTAssertTrue(scrollUntilHittable(cmcc, in: app))
        cmcc.tap()

        let autoLock = app.switches["lock-after-switch-toggle"]
        XCTAssertTrue(scrollUntilHittable(autoLock, in: app))
        if (autoLock.value as? String) == "0" {
            autoLock.tap()
            let enabled = NSPredicate(format: "value == '1'")
            expectation(for: enabled, evaluatedWith: autoLock)
            waitForExpectations(timeout: 3)
        }

        for _ in 0..<14 {
            if toggle.isHittable { break }
            app.swipeDown()
            Thread.sleep(forTimeInterval: 0.2)
        }
        XCTAssertTrue(toggle.isHittable)

        toggle.tap()
        let locked = NSPredicate(format: "value == '0'")
        expectation(for: locked, evaluatedWith: toggle)
        waitForExpectations(timeout: 3)
        XCTAssertTrue(app.staticTexts["已锁定 0555 · 打开后才能开始切卡"].exists)
        XCTAssertTrue(app.buttons["switch-button"].waitForExistence(timeout: 3))
        XCTAssertEqual(app.buttons["switch-button"].label, "请先打开上方总开关")
        XCTAssertFalse(app.buttons["switch-button"].isEnabled)

        toggle.tap()
        let unlocked = NSPredicate(format: "value == '1'")
        expectation(for: unlocked, evaluatedWith: toggle)
        waitForExpectations(timeout: 3)
        XCTAssertTrue(app.staticTexts["已解锁 0755 · 可以开始切卡"].exists)

        let switchButton = app.buttons["switch-button"]
        XCTAssertTrue(scrollUntilHittable(switchButton, in: app))
        XCTAssertTrue(switchButton.isEnabled)
        switchButton.tap()
        let alert = app.alerts["确认切换？"]
        XCTAssertTrue(alert.waitForExistence(timeout: 3))
        alert.buttons["备份并切换"].tap()

        XCTAssertTrue(app.staticTexts["切换完成"].waitForExistence(timeout: 6))
        app.buttons["完成"].tap()
        XCTAssertTrue(app.buttons["switch-button"].waitForExistence(timeout: 3))
        XCTAssertEqual(app.switches["bundlelinks-lock-toggle"].value as? String, "0")
    }
}
