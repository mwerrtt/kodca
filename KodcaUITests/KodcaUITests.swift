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
        XCTAssert(app.navigationBars["Vibecoder"].waitForExistence(timeout: 3))

        app.buttons["start-quiz"].tap()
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

        let word = app.staticTexts["term-name"]
        XCTAssert(word.waitForExistence(timeout: 3))
        let first = word.label
        let next = app.buttons["next-word"]
        while !next.isHittable { app.swipeUp() }
        next.tap()
        XCTAssertNotEqual(word.label, first)

        app.tabBars.buttons["Sözlük"].tap()
        let search = app.searchFields.firstMatch
        XCTAssert(search.waitForExistence(timeout: 3))
        search.tap()
        search.typeText("diploy")
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Deploy,'")).firstMatch
        XCTAssert(row.waitForExistence(timeout: 3))
        row.tap()
        XCTAssert(word.waitForExistence(timeout: 3))
        XCTAssertEqual(word.label, "Deploy")

        // Anket yeniden çözülünce unvan değişiyor.
        app.tabBars.buttons["Profil"].tap()
        let retake = app.buttons["retake-survey"]
        XCTAssert(app.navigationBars["Profil"].waitForExistence(timeout: 3))
        while !retake.isHittable { app.swipeUp() }
        retake.tap()
        answer(picks: [0, 0, 3, 3, 3, 3])
        app.buttons["Bu unvanla devam et"].tap()
        app.tabBars.buttons["Bugün"].tap()
        XCTAssert(app.navigationBars["Vibecoder"].waitForExistence(timeout: 3))
    }
}
