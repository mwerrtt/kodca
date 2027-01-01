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

    /// Şu anki unvanda ne kadar yol alındığı, 0 ile 1 arasında.
    var levelProgress: Double {
        let needed = needed(at: learner.level)
        return needed == 0 ? 0 : min(1, Double(learned(at: learner.level)) / Double(needed))
    }

    /// İlerlemenin düz cümlesi. Bugün, Profil ve test sonucu aynı cümleyi gösterir.
    var progressLine: String {
        let level = learner.level
        let needed = needed(at: level)
        let left = max(0, needed - learned(at: level))
        guard let next = level.next else {
            return left == 0 ? "En üst unvandasın, tekrarlar bilgini taze tutar" : "En üst unvandasın, bu seviyede \(left) kelime kaldı"
        }
        return left == 0 ? "\(next.title) olmaya hazırsın, bir test çöz" : "\(next.title) olmana \(left) kelime kaldı"
    }

    /// Haftalık çizginin altındaki cümle: sıradaki testin seriye ne yapacağı.
    var streakLine: String {
        if hasQuizzedToday { return "Yarın da test çözersen serin \(streak + 1) gün olur." }
        if streak > 0 { return "Bugün test çözersen serin \(streak + 1) gün olur." }
        return learner.streak > 0
            ? "Son serin \(learner.streak) gündü. Bugün yenisini başlat."
            : "Bugün bir test çöz, serin başlasın."
    }

    var rankSummary: RankSummary {
        RankSummary(
            level: learner.level, words: learner.learnedTotal, streak: streak,
            quizzes: learner.quizCount, bestTopic: bestTopic?.title
        )
    }

    /// Paylaşılan görsellerin verisi.
    var shareContent: ShareContent {
        let learned = glossary.terms.filter { learner.isLearned($0.id) }.sorted { $0.level > $1.level }
        // Herkesin duyduğu bir terim varsa sohbet onunla kurulur.
        let quote = ["commit", "deploy", "branch", "api"].compactMap(glossary.term).first { learner.isLearned($0.id) }
        return ShareContent(
            summary: rankSummary, total: glossary.terms.count, words: learned, quote: quote ?? learned.first ?? glossary.term("commit"),
            streakDays: learner.streakDays(calendar: .turkish), today: Calendar.turkish.startOfDay(for: now)
        )
    }

    /// Kelimelerinin en büyük bölümü öğrenilmiş konu. Çok küçük konular tek kelimeyle öne geçmesin.
    private var bestTopic: KodcaKit.Category? {
        Dictionary(grouping: glossary.terms, by: \.category)
            .filter { $0.value.count >= 10 }
            .map { (topic: $0.key, share: Double($0.value.count { learner.isLearned($0.id) }) / Double($0.value.count)) }
            .filter { $0.share > 0 }
            .max { ($0.share, $1.topic.title) < ($1.share, $0.topic.title) }?
            .topic
    }

    /// Uygulama öne gelince: widget'ta kelime atlanmış ya da gün değişmiş olabilir.
    func refresh() {
        now = .now
        word = store.currentWord(at: now)
    }

    /// Hatırlatma günlerini son teste göre yeniden kurar.
    func updateReminder() { Reminder.update(for: learner) }

    /// Başka cihazdan iCloud ile değişiklik geldi. Test ortasında ekranı değiştirme.
    func reloadFromDatabase() {
        guard cover == nil else { return }
        learner = store.load()
        savedIDs = store.savedIDs()
        refresh()
        updateReminder()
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
        Reminder.reset()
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
        updateReminder()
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
