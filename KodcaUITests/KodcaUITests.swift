import XCTest

/// Yeni bir kullanıcının ilk gününü baştan sona dener.
@MainActor
final class KodcaUITests: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() async throws {
        continueAfterFailure = false
        app.launchArguments = ["-uitest-reset", "-reminderOn", "NO"]
        app.launch()
    }

    private func solveSurvey(picks: [Int]) {
        app.buttons["Seviyemi bul"].tap()
        answer(picks: picks)
    }

    private func answer(picks: [Int]) {
        for (index, pick) in picks.enumerated() {
            XCTAssert(app.staticTexts["\(index + 1) / \(picks.count)"].waitForExistence(timeout: 3))
            app.buttons["survey-option-\(pick)"].tap()
        }
    }

    func testBeginnerSurveyQuizAndRelaunch() {
        solveSurvey(picks: [0, 0, 3, 3, 3, 3])
        XCTAssertEqual(app.staticTexts["survey-result"].label, "Vibecoder")
        app.buttons["Kelimelere başla"].tap()
        XCTAssert(app.navigationBars["Bugün"].waitForExistence(timeout: 3))
        XCTAssert(currentLevel.label.contains("Vibecoder unvanındasın"))

        reveal(app.buttons["start-quiz"]).tap()
        for _ in 0..<8 {
            let option = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'quiz-option-'")).firstMatch
            XCTAssert(option.waitForExistence(timeout: 3))
            option.tap()
            let next = app.buttons["quiz-next"]
            XCTAssert(next.waitForExistence(timeout: 3))
            next.tap()
        }
        XCTAssert(app.staticTexts["quiz-score"].waitForExistence(timeout: 3))
        app.buttons["quiz-done"].tap()
        XCTAssert(app.staticTexts["1 gün seri"].waitForExistence(timeout: 3))

        // Uygulama kapanıp açılınca ilerleme duruyor, anket yeniden sorulmuyor.
        app.terminate()
        app.launchArguments = []
        app.launch()
        XCTAssert(app.staticTexts["1 gün seri"].waitForExistence(timeout: 5))
    }

    func testExpertSurveySearchAndRetake() {
        solveSurvey(picks: [3, 3, 1, 2, 0, 2])
        XCTAssertEqual(app.staticTexts["survey-result"].label, "Developer")
        app.buttons["Kelimelere başla"].tap()

        let today = app.buttons["today-word"]
        XCTAssert(today.waitForExistence(timeout: 3))
        let first = today.label
        reveal(app.buttons["next-word"]).tap()
        XCTAssertNotEqual(today.label, first)

        let word = app.staticTexts["term-name"]

        app.openTab("Sözlük")
        let search = app.searchFields.firstMatch
        XCTAssert(search.waitForExistence(timeout: 3))
        search.tap()
        search.typeText("diploy nedir")
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Deploy,'")).firstMatch
        XCTAssert(row.waitForExistence(timeout: 3))
        row.tap()
        XCTAssert(word.waitForExistence(timeout: 3))
        XCTAssertEqual(word.label, "Deploy")

        // Anket yeniden çözülünce unvan değişiyor.
        app.openTab("Profil")
        XCTAssert(app.navigationBars["Profil"].waitForExistence(timeout: 3))
        reveal(app.buttons["retake-survey"]).tap()
        answer(picks: [0, 0, 3, 3, 3, 3])
        app.buttons["Bu unvanla devam et"].tap()
        app.openTab("Bugün")
        XCTAssert(app.navigationBars["Bugün"].waitForExistence(timeout: 3))
        XCTAssert(currentLevel.label.contains("Şu an Vibecoder"))
    }

    func testSaveTermThenEraseEverything() {
        solveSurvey(picks: [0, 0, 3, 3, 3, 3])
        app.buttons["Kelimelere başla"].tap()

        // Kaydedilen terim, Sözlük'te Kaydettiklerim altında duruyor.
        app.openTab("Sözlük")
        let search = app.searchFields.firstMatch
        XCTAssert(search.waitForExistence(timeout: 3))
        search.tap()
        search.typeText("nodejs ne demek")
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Node.js,'")).firstMatch
        XCTAssert(row.waitForExistence(timeout: 3))
        row.tap()
        let save = app.buttons["save-term"]
        XCTAssert(save.waitForExistence(timeout: 3))
        save.tap()

        app.terminate()
        app.launchArguments = []
        app.launch()
        app.openTab("Sözlük")
        app.buttons["Kaydettiklerim"].tap()
        XCTAssert(row.waitForExistence(timeout: 3))

        // Gizlilik metni uygulamanın içinden okunuyor, veriler tek yerden siliniyor.
        app.openTab("Profil")
        reveal(app.buttons["privacy"]).tap()
        XCTAssert(app.staticTexts["KVKK hakların"].waitForExistence(timeout: 3))
        app.navigationBars.buttons["Profil"].tap()
        reveal(app.buttons["erase"]).tap()
        app.alerts.buttons["Sil"].tap()
        XCTAssert(app.buttons["Seviyemi bul"].waitForExistence(timeout: 3))
    }

    private var currentLevel: XCUIElement { app.staticTexts["current-level"] }

    /// Küçük ekranlarda düğme aşağıda kalabilir.
    private func reveal(_ element: XCUIElement) -> XCUIElement {
        for _ in 0..<6 where !(element.exists && element.isHittable) { app.swipeUp() }
        return element
    }
}

extension XCUIApplication {
    /// iOS 26'nın sekme çubuğu yerleşirken aynı düğmeyi kısa süre iki kez bildirebiliyor; ilki yeterli.
    func openTab(_ title: String) {
        let tab = tabBars.buttons[title].firstMatch
        _ = tab.waitForExistence(timeout: 5)
        tab.tap()
    }
}
