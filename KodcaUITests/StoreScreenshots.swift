import XCTest

/// App Store görsellerini çeker. Normal testlerde çalışmaz; scripts/store-screenshots.sh başlatır.
@MainActor
final class StoreScreenshots: XCTestCase {
    private let app = XCUIApplication()

    func testCapture() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["KODCA_SCREENSHOTS"] == "1")
        continueAfterFailure = false
        app.launchArguments = ["-demo", "-reminderOn", "NO"]
        app.launch()

        XCTAssert(app.buttons["today-word"].waitForExistence(timeout: 10))
        capture("1-bugun")

        app.openTab("Sözlük")
        XCTAssert(app.searchFields.firstMatch.waitForExistence(timeout: 3))
        capture("2-sozluk")

        app.searchFields.firstMatch.tap()
        app.searchFields.firstMatch.typeText("nodejs ne demek")
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Node.js,'")).firstMatch
        XCTAssert(row.waitForExistence(timeout: 3))
        capture("3-arama")
        row.tap()
        XCTAssert(app.staticTexts["term-name"].waitForExistence(timeout: 3))
        capture("4-terim")

        app.openTab("Bugün")
        app.swipeUp()
        capture("5-ilerleme")
        app.buttons["start-quiz"].tap()
        let option = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'quiz-option-'")).firstMatch
        XCTAssert(option.waitForExistence(timeout: 3))
        option.tap()
        XCTAssert(app.buttons["quiz-next"].waitForExistence(timeout: 3))
        capture("6-test")
        app.terminate()

        app.launchArguments = ["-demo", "-reminderOn", "NO"]
        app.launch()
        app.openTab("Profil")
        XCTAssert(app.navigationBars["Profil"].waitForExistence(timeout: 3))
        capture("7-profil")
        for _ in 0..<6 where !(app.buttons["privacy"].exists && app.buttons["privacy"].isHittable) { app.swipeUp() }
        app.buttons["privacy"].tap()
        XCTAssert(app.staticTexts["KVKK hakların"].waitForExistence(timeout: 3))
        capture("8-gizlilik")

        app.terminate()
        app.launchArguments = ["-uitest-reset"]
        app.launch()
        XCTAssert(app.buttons["Seviyemi bul"].waitForExistence(timeout: 5))
        capture("0-karsilama")
    }

    private func capture(_ name: String) {
        // Geçiş animasyonları bitsin.
        Thread.sleep(forTimeInterval: 1.2)
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot(), quality: .original)
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
