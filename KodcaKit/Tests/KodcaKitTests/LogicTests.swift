import Foundation
import Testing
@testable import KodcaKit

private let calendar: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/Istanbul")!
    return calendar
}()

private func date(_ day: Int, _ hour: Int = 10, month: Int = 3) -> Date {
    calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour))!
}

@Suite("Anket")
struct SurveyTests {
    private func answers(_ pick: (Survey.Question) -> Int) -> [Int: Int] {
        Dictionary(uniqueKeysWithValues: Survey.questions.map { ($0.id, pick($0)) })
    }

    private func best(_ question: Survey.Question) -> Int {
        question.options.indices.max { question.options[$0].points < question.options[$1].points }!
    }

    @Test("Hiç bilmeyen Vibecoder, hepsini bilen Developer")
    func extremes() {
        #expect(Survey.level(for: [:]) == .vibecoder)
        #expect(Survey.level(for: answers { q in q.options.firstIndex { $0.points == 0 }! }) == .vibecoder)
        #expect(Survey.level(for: answers(best)) == .developer)
    }

    @Test("Bilgi sorularını bilmeden sadece iddiayla Junior Vibecoder geçilemiyor")
    func claimsAreNotEnough() {
        #expect(Survey.level(for: [0: 3, 1: 3]) == .juniorVibecoder)
    }

    @Test("Her unvana ulaşılabiliyor ve puan arttıkça seviye düşmüyor")
    func monotonic() {
        let top = Survey.questions.map { $0.options.map(\.points).max()! }.reduce(0, +)
        let levels = (0...top).map(Survey.level(forScore:))
        #expect(Set(levels) == Set(Level.allCases))
        #expect(levels == levels.sorted())
    }

    @Test("Geçersiz şık puan vermiyor")
    func invalidPick() {
        #expect(Survey.level(for: [0: 99, 1: -1]) == .vibecoder)
    }
}

@Suite("İlerleme")
struct LearnerTests {
    let glossary = Glossary.shared

    @Test("Aynı gün tekrar çözmek kutu atlatmıyor")
    func noCramming() {
        var learner = Learner()
        for _ in 0..<5 { learner.record("api", correct: true, now: date(1), calendar: calendar) }
        #expect(learner.cards["api"]?.box == 1)
        #expect(!learner.isLearned("api"))

        learner.record("api", correct: true, now: date(2, 0), calendar: calendar)
        #expect(learner.isLearned("api"))
    }

    @Test("Yanlış cevap geri düşürüyor ve bugün tekrar soruluyor")
    func wrongAnswer() {
        var learner = Learner()
        learner.record("api", correct: true, now: date(1), calendar: calendar)
        learner.record("api", correct: true, now: date(2), calendar: calendar)
        learner.record("api", correct: false, now: date(3), calendar: calendar)
        #expect(learner.cards["api"]?.box == 1)
        #expect(learner.dueCount(in: glossary, now: date(3)) == 1)

        learner.record("git", correct: false, now: date(3), calendar: calendar)
        #expect(learner.cards["git"]?.box == 0)
    }

    @Test("Kutu en üstte kalıyor")
    func topBox() {
        var learner = Learner()
        var now = date(1)
        for _ in 0..<10 {
            learner.record("api", correct: true, now: now, calendar: calendar)
            now = calendar.date(byAdding: .day, value: 31, to: now)!
        }
        #expect(learner.cards["api"]?.box == 5)
    }

    @Test("Seri: her gün artar, aynı gün artmaz, gün atlayınca sıfırlanır")
    func streak() {
        var learner = Learner()
        #expect(learner.currentStreak(now: date(1), calendar: calendar) == 0)
        learner.finishQuiz(now: date(1, 23), calendar: calendar)
        learner.finishQuiz(now: date(2, 0), calendar: calendar)
        learner.finishQuiz(now: date(2, 20), calendar: calendar)
        #expect(learner.currentStreak(now: date(2, 21), calendar: calendar) == 2)
        #expect(learner.currentStreak(now: date(3), calendar: calendar) == 2)
        #expect(learner.currentStreak(now: date(4), calendar: calendar) == 0)
        learner.finishQuiz(now: date(4), calendar: calendar)
        #expect(learner.currentStreak(now: date(4), calendar: calendar) == 1)
        #expect(learner.quizCount == 4)
    }

    @Test("Terimlerin %80'i öğrenilince unvan bir kez atlıyor")
    func promotion() {
        var learner = Learner()
        let ids = glossary.terms(at: .vibecoder).map(\.id)
        let needed = learner.neededCount(at: .vibecoder, in: glossary)
        #expect(needed == 20)

        func learn(_ id: String) {
            learner.record(id, correct: true, now: date(1), calendar: calendar)
            learner.record(id, correct: true, now: date(2), calendar: calendar)
        }
        ids.prefix(needed - 1).forEach(learn)
        #expect(learner.promoteIfReady(in: glossary) == nil)
        learn(ids[needed - 1])
        #expect(learner.promoteIfReady(in: glossary) == .juniorVibecoder)
        #expect(learner.promoteIfReady(in: glossary) == nil)
    }

    @Test("Developer son unvan")
    func lastLevel() {
        var learner = Learner(level: .developer)
        for term in glossary.terms {
            learner.record(term.id, correct: true, now: date(1), calendar: calendar)
            learner.record(term.id, correct: true, now: date(2), calendar: calendar)
        }
        #expect(learner.promoteIfReady(in: glossary) == nil)
    }
}

@Suite("Test soruları")
struct QuizTests {
    let glossary = Glossary.shared

    @Test("Sorular geçerli", arguments: Level.allCases)
    func validQuestions(level: Level) {
        for seed in 0..<50 as Range<UInt64> {
            var rng = SeededGenerator(seed: seed)
            let quiz = QuizBuilder.make(for: Learner(level: level), glossary: glossary, using: &rng)
            #expect(quiz.count == QuizBuilder.defaultCount)
            #expect(Set(quiz.map(\.id)).count == quiz.count)
            for question in quiz {
                #expect(question.term.level == level)
                #expect(question.options.count == 4)
                #expect(Set(question.options.map { question.label(for: $0) }).count == 4)
                #expect(question.options.filter(question.isCorrect).count == 1)
                if question.kind == .sentence {
                    #expect(question.body.contains(QuizQuestion.blank))
                    #expect(question.body.range(of: question.term.name, options: .caseInsensitive) == nil)
                }
            }
        }
    }

    @Test("Tekrar günü gelen terimler mutlaka soruluyor")
    func dueFirst() {
        var learner = Learner(level: .juniorVibecoder)
        let ids: Set = ["api", "git", "branch"]
        for id in ids { learner.record(id, correct: true, now: date(1), calendar: calendar) }
        var rng = SeededGenerator(seed: 1)
        let quiz = QuizBuilder.make(for: learner, glossary: glossary, now: date(2), using: &rng)
        #expect(ids.isSubset(of: quiz.map(\.id)))
    }

    @Test("Üst seviyenin terimi sorulmuyor (anket yeniden çözülüp seviye düşse bile)")
    func neverAboveLevel() {
        var learner = Learner(level: .developer)
        learner.record("rag", correct: false, now: date(1), calendar: calendar)
        learner.level = .vibecoder
        var rng = SeededGenerator(seed: 3)
        let quiz = QuizBuilder.make(for: learner, glossary: glossary, now: date(2), using: &rng)
        #expect(quiz.allSatisfy { $0.term.level == .vibecoder })
        #expect(learner.dueCount(in: glossary, now: date(2)) == 0)
    }

    @Test("Her şey öğrenilmiş olsa bile test çözülebiliyor")
    func alwaysAvailable() {
        var learner = Learner()
        for term in glossary.terms(at: .vibecoder) {
            learner.record(term.id, correct: true, now: date(1), calendar: calendar)
        }
        #expect(!learner.hasProgressToMake(in: glossary, now: date(1)))
        var rng = SeededGenerator(seed: 9)
        #expect(QuizBuilder.make(for: learner, glossary: glossary, now: date(1), using: &rng).count == 8)
    }
}

@Suite("Günün kelimesi")
struct WordPickerTests {
    let glossary = Glossary.shared

    private func word(_ now: Date, _ learner: Learner = Learner(), skips: Int = 0) -> Term {
        WordPicker.word(at: now, learner: learner, skips: skips, glossary: glossary, calendar: calendar)
    }

    @Test("Dilim içinde sabit, yeni dilimde ve düğmeye basınca değişiyor")
    func slots() {
        #expect(word(date(1, 8)) == word(date(1, 11)))
        #expect(word(date(1, 8)) != word(date(1, 12)))
        #expect(word(date(1, 23)) != word(date(2, 0)))
        #expect(word(date(1, 8)) != word(date(1, 8), skips: 1))
    }

    @Test("Bütün terimler sırayla geliyor")
    func fullCycle() {
        #expect(Set((0..<25).map { word(date(1), skips: $0).id }).count == 25)
    }

    @Test("Kelime kullanıcının seviyesinden geliyor", arguments: Level.allCases)
    func level(level: Level) {
        #expect(word(date(1), Learner(level: level)).level == level)
    }

    @Test("Öğrenilen terim artık gösterilmiyor")
    func skipsLearned() {
        var learner = Learner()
        let first = word(date(3))
        learner.record(first.id, correct: true, now: date(1), calendar: calendar)
        learner.record(first.id, correct: true, now: date(2), calendar: calendar)
        #expect(!(0..<50).contains { word(date(3), learner, skips: $0).id == first.id })
    }

    @Test("2026'dan önceki tarih çökertmiyor")
    func pastDate() {
        #expect(word(Date(timeIntervalSince1970: 0)).level == .vibecoder)
    }

    @Test("Widget anları dilim başlarına denk geliyor")
    func timeline() {
        let starts = WordPicker.slotStarts(from: date(1, 21), count: 4, calendar: calendar)
        #expect(starts == [date(1, 21), date(2, 0), date(2, 4), date(2, 8)])
        #expect(WordPicker.slotStarts(from: date(2, 0), count: 2, calendar: calendar) == [date(2, 0), date(2, 4)])
    }

    @Test("Yaz saati geçişinde takılmıyor")
    func daylightSaving() {
        var berlin = Calendar(identifier: .gregorian)
        berlin.timeZone = TimeZone(identifier: "Europe/Berlin")!
        for month in [3, 10] {
            let start = berlin.date(from: DateComponents(year: 2026, month: month, day: 24, hour: 22))!
            let starts = WordPicker.slotStarts(from: start, count: 30, calendar: berlin)
            #expect(starts.count == 30)
            #expect(starts == starts.sorted())
            let slots = starts.map { WordPicker.slot(at: $0, calendar: berlin) }
            #expect(zip(slots, slots.dropFirst()).allSatisfy { $1 == $0 + 1 })
        }
    }
}

@Suite("Kayıt")
struct StoreTests {
    private func makeStore() -> (LearnerStore, UserDefaults) {
        let defaults = UserDefaults(suiteName: "test-\(UUID().uuidString)")!
        return (LearnerStore(defaults: defaults), defaults)
    }

    @Test("Kaydedilen ilerleme aynen geri geliyor")
    func roundTrip() {
        let (store, _) = makeStore()
        #expect(store.load() == Learner())
        var learner = Learner(level: .juniorDeveloper, surveyDone: true)
        learner.record("api", correct: true)
        learner.finishQuiz()
        store.save(learner)
        #expect(store.load() == learner)
    }

    @Test("Bozuk kayıt çökertmiyor")
    func corrupted() {
        let (store, defaults) = makeStore()
        defaults.set(Data("bozuk".utf8), forKey: "learner")
        #expect(store.load() == Learner())
    }

    @Test("Kelime atlamak ilerlemeyi etkilemiyor, sıfırlamak ikisini de siliyor")
    func skipsAndReset() {
        let (store, _) = makeStore()
        store.save(Learner(level: .developer, surveyDone: true))
        let before = store.currentWord()
        store.skipWord()
        #expect(store.currentWord() != before)
        #expect(store.load().level == .developer)
        store.reset()
        #expect(store.skips == 0)
        #expect(store.load() == Learner())
    }
}
