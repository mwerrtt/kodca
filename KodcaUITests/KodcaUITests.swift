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

    /// Yeni başlayan: ilk üç soruda en alttaki deneyim, bilgi sorularında "Bilmiyorum".
    private static let beginner = [0, 0, 0, 3, 3, 3, 3, 3, 3]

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
        solveSurvey(picks: Self.beginner)
        XCTAssertEqual(app.staticTexts["survey-result"].label, "Vibecoder")
        app.buttons["Kelimelere başla"].tap()
        XCTAssert(app.navigationBars["Bugün"].waitForExistence(timeout: 3))
        XCTAssert(currentLevel.label.hasPrefix("Junior Vibecoder olmana"))

        reveal(app.buttons["start-quiz"]).tap()
        solveQuiz()
        XCTAssert(app.staticTexts["Serin başladı"].exists)
        app.buttons["quiz-done"].tap()
        XCTAssert(app.buttons["1 gün seri"].waitForExistence(timeout: 3))

        // Uygulama kapanıp açılınca ilerleme duruyor, anket yeniden sorulmuyor.
        app.terminate()
        app.launchArguments = []
        app.launch()
        XCTAssert(app.buttons["1 gün seri"].waitForExistence(timeout: 5))
    }

    func testExpertSurveySearchAndRetake() {
        // Usta biri soruların hiçbirini bilmese de "Junior" çıkmıyor; sonucu beğenmezse unvanını kendi seçiyor.
        solveSurvey(picks: [4, 3, 4, 3, 3, 3, 3, 3, 3])
        XCTAssertEqual(app.staticTexts["survey-result"].label, "Developer")
        app.buttons["pick-level"].tap()
        let senior = app.buttons["pick-level-4"]
        XCTAssert(senior.waitForExistence(timeout: 3))
        reveal(senior).tap()
        XCTAssert(app.buttons["Kelimelere başla"].waitForExistence(timeout: 3))
        XCTAssertEqual(app.staticTexts["survey-result"].label, "Senior Developer")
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

        // Test yeniden çözülünce unvan değişiyor.
        app.openTab("Profil")
        XCTAssert(app.navigationBars["Profil"].waitForExistence(timeout: 3))
        reveal(app.buttons["retake-survey"]).tap()
        answer(picks: Self.beginner)
        app.buttons["Bu unvanla devam et"].tap()
        app.openTab("Bugün")
        XCTAssert(app.navigationBars["Bugün"].waitForExistence(timeout: 3))
        XCTAssert(currentLevel.label.hasPrefix("Junior Vibecoder olmana"))
    }

    func testSaveTermThenEraseEverything() {
        solveSurvey(picks: Self.beginner)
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

    /// Seçili tasarım ortada durmalı; yoksa görünenden başkası paylaşılır.
    private func expectCentered(_ card: String) {
        sleep(1)
        expectation(for: NSPredicate { [app] _, _ in
            abs(app.buttons[card].frame.midX - app.frame.midX) < 2
        }, evaluatedWith: app)
        waitForExpectations(timeout: 5)
    }

    /// Tasarım adına dokununca kart, karta kaydırınca ad değişir; seçilen görsel paylaşım menüsüne gider.
    func testSharePickerSharesChosenDesign() {
        relaunch(["-demo", "-reminderOn", "NO"])
        app.tabBars.buttons["Profil"].tap()
        app.buttons["share-rank"].tap()

        let marker = app.buttons["share-name-marker"]
        XCTAssert(marker.waitForExistence(timeout: 5))
        XCTAssert(marker.isSelected)
        app.buttons["share-name-poster"].tap()
        XCTAssert(app.buttons["share-name-poster"].isSelected)
        XCTAssert(app.buttons["share-card-poster"].isSelected)
        expectCentered("share-card-poster")
        XCUIDevice.shared.orientation = .landscapeLeft
        expectCentered("share-card-poster")
        XCUIDevice.shared.orientation = .portrait
        expectCentered("share-card-poster")

        app.buttons["share-card-poster"].swipeLeft()
        let chat = app.buttons["share-name-chat"]
        expectation(for: NSPredicate(format: "isSelected == true"), evaluatedWith: chat)
        waitForExpectations(timeout: 5)

        app.buttons["share-image"].tap()
        XCTAssert(app.otherElements["ActivityListView"].waitForExistence(timeout: 15))
    }

    func testStreakGrowsWithTodaysQuizAndBreaksAfterMissedDay() {
        relaunch(["-demo", "-reminderOn", "NO"])
        app.buttons["12 gün seri"].tap()
        XCTAssert(streakCount.waitForExistence(timeout: 3))
        XCTAssert(streakCount.label.hasPrefix("12"))

        reveal(app.buttons["streak-quiz"]).tap()
        solveQuiz()
        XCTAssert(app.staticTexts["Serin 13 gün oldu"].exists)
        reveal(app.buttons["quiz-streak"]).tap()
        XCTAssert(app.navigationBars["Seri"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["streak-quiz"].exists)
        app.buttons["Kapat"].tap()
        app.buttons["quiz-done"].tap()
        XCTAssert(streakCount.waitForExistence(timeout: 3))
        XCTAssert(streakCount.label.hasPrefix("13"))

        // Bir gün kaçırılınca köşedeki sayı kalkıyor, eski seri takvimde duruyor.
        relaunch(["-demo", "-demoMissed", "1", "-reminderOn", "NO"])
        XCTAssert(app.buttons["today-word"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["streak"].exists)
        let strip = reveal(app.buttons["streak-strip"])
        XCTAssertEqual(strip.value as? String, "Son serin 12 gündü. Bugün yenisini başlat.")
        strip.tap()
        XCTAssert(streakCount.waitForExistence(timeout: 3))
        XCTAssert(streakCount.label.contains("bitti"))
    }

    private var streakCount: XCUIElement { app.descendants(matching: .any)["streak-count"].firstMatch }

    private func relaunch(_ arguments: [String]) {
        app.terminate()
        app.launchArguments = arguments
        app.launch()
    }

    private func solveQuiz() {
        for number in 1...8 {
            // Geçiş bitmeden dokunulursa dokunuş giden soruya düşüyor.
            XCTAssert(app.staticTexts["Soru \(number) / 8"].waitForExistence(timeout: 3))
            let option = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'quiz-option-'")).firstMatch
            XCTAssert(option.waitForExistence(timeout: 3))
            option.tap()
            let next = app.buttons["quiz-next"]
            XCTAssert(next.waitForExistence(timeout: 3))
            next.tap()
        }
        XCTAssert(app.staticTexts["quiz-score"].waitForExistence(timeout: 3))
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
