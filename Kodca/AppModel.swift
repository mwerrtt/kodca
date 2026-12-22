import KodcaKit
import Observation
import SwiftUI
import WidgetKit

@MainActor @Observable
final class AppModel {
    enum Cover: String, Identifiable {
        case quiz, survey
        var id: String { rawValue }
    }

    let glossary = Glossary.shared
    private let store = LearnerStore(.app)

    private(set) var learner: Learner
    private(set) var word: Term
    private(set) var savedIDs: [String]
    private(set) var now = Date.now
    var openedTerm: Term?
    var cover: Cover?

    init() {
        learner = store.load()
        word = store.currentWord()
        savedIDs = store.savedIDs()
    }

    static var syncsWithICloud: Bool { LearnerStore.iCloudContainer != nil }

    var streak: Int { learner.currentStreak(now: now) }
    var hasQuizzedToday: Bool { learner.hasQuizzed(on: now) }
    var dueCount: Int { learner.dueCount(in: glossary, now: now) }
    var hasProgressToMake: Bool { learner.hasProgressToMake(in: glossary, now: now) }

    func learned(at level: Level) -> Int { learner.learnedCount(at: level, in: glossary) }
    func needed(at level: Level) -> Int { learner.neededCount(at: level, in: glossary) }

    /// Uygulama öne gelince: widget'ta kelime atlanmış ya da gün değişmiş olabilir.
    func refresh() {
        now = .now
        word = store.currentWord(at: now)
    }

    /// Başka cihazdan iCloud ile değişiklik geldi. Test ortasında ekranı değiştirme.
    func reloadFromDatabase() {
        guard cover == nil else { return }
        learner = store.load()
        savedIDs = store.savedIDs()
        refresh()
    }

    // MARK: - Kaydedilenler

    var savedTerms: [Term] { savedIDs.compactMap(glossary.term) }

    func isSaved(_ term: Term) -> Bool { savedIDs.contains(term.id) }

    func toggleSaved(_ term: Term) {
        store.setSaved(!isSaved(term), id: term.id)
        savedIDs = store.savedIDs()
    }

    // MARK: -

    /// Kullanıcının bütün kayıtlarını siler; uygulama ilk açılış haline döner.
    func eraseEverything() {
        store.eraseAll()
        Reminder.cancel()
        learner = store.load()
        savedIDs = []
        refresh()
        reloadWidgets()
    }

    func skipWord() {
        store.skipWord()
        refresh()
        reloadWidgets()
    }

    func finishSurvey(level: Level) {
        learner.level = level
        learner.surveyDone = true
        save()
        reloadWidgets()
    }

    // MARK: - Test

    func makeQuiz() -> [QuizQuestion] { QuizBuilder.make(for: learner, glossary: glossary) }

    func answer(_ question: QuizQuestion, with option: Term) {
        learner.record(question.term.id, correct: question.isCorrect(option))
        save(card: question.term.id)
    }

    /// Testi kapatır; unvan atlandıysa yenisini döner.
    func finishQuiz() -> Level? {
        learner.finishQuiz()
        let promoted = learner.promoteIfReady(in: glossary)
        save()
        reloadWidgets()
        return promoted
    }

    // MARK: -

    func open(_ url: URL) {
        guard learner.surveyDone, cover == nil,
              let id = Term.id(fromDeepLink: url), let term = glossary.term(id) else { return }
        openedTerm = term
    }

    private func save(card: String? = nil) {
        store.save(learner, cards: card.map { [$0] } ?? [])
        refresh()
    }

    private func reloadWidgets() { WidgetCenter.shared.reloadAllTimelines() }
}
