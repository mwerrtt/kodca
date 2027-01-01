import Foundation
import SwiftData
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

@Suite("Giriş testi")
struct SurveyTests {
    /// Geçmiş sorularına `background`, bilgi sorularına `knows` ile cevap verir. Bilmediğinde "Bilmiyorum" der.
    private func solve(_ background: [Int], seed: UInt64 = 1, knows: (Level) -> Bool) -> Survey {
        var rng = SeededGenerator(seed: seed)
        var survey = Survey()
        while !survey.isFinished {
            let index = survey.picks.count
            let question = survey.questions[index]
            switch question.kind {
            case .background: survey.answer(background[index], at: index, using: &rng)
            case .knowledge(let level, let right):
                survey.answer(knows(level) ? right : question.options.count - 1, at: index, using: &rng)
            }
        }
        return survey
    }

    private let beginner = [0, 0, 0]
    private let veteran = [4, 3, 4]

    @Test("Hiç bilmeyen Vibecoder, her şeyi bilen usta Senior Developer")
    func extremes() {
        #expect(solve(beginner) { _ in false }.level == .vibecoder)
        #expect(solve(veteran) { _ in true }.level == .seniorDeveloper)
    }

    @Test("Yıllardır işi bu olana, sorular alanından gelmese de Junior denmiyor", arguments: 1...20)
    func veteransAreNotJuniors(seed: UInt64) {
        #expect(solve(veteran, seed: seed) { _ in false }.level == .developer)
        #expect(solve([3, 3, 1], seed: seed) { $0 < .developer }.level >= .developer)
    }

    @Test("Usta bir soruda dalsa da Senior Developer kalıyor")
    func oneSlip() {
        for slip in 0..<Survey.knowledgeCount {
            var asked = -1
            let survey = solve(veteran) { _ in asked += 1; return asked != slip }
            #expect(survey.rightCount == Survey.knowledgeCount - 1)
            #expect(survey.level == .seniorDeveloper, "\(slip + 1). soru")
        }
    }

    @Test("Deneyimsiz ama bilen biri yukarı çıkabiliyor, deneyim söylemek tek başına Senior yapmıyor")
    func knowledgeAndExperience() {
        #expect(solve(beginner) { _ in true }.level >= .developer)
        #expect(solve(veteran) { _ in false }.level < .seniorDeveloper)
    }

    @Test("Bildikçe zor, bilemedikçe kolay soru geliyor")
    func adapts() {
        let hard = solve([1, 1, 1]) { _ in true }.questions.compactMap(\.level)
        let easy = solve([1, 1, 1]) { _ in false }.questions.compactMap(\.level)
        #expect(hard == hard.sorted())
        #expect(hard.last! > easy.last!)
    }

    @Test("Her unvana ulaşılabiliyor", arguments: Level.allCases)
    func reachable(level: Level) {
        let background = [[0, 0, 0], [1, 1, 1], [2, 2, 2], [3, 3, 3], [4, 3, 4]][level.rawValue]
        #expect(solve(background) { $0 <= level }.level == level)
    }

    @Test("Aynı soru iki kez gelmiyor, uzunluk sabit", arguments: 1...20)
    func noRepeats(seed: UInt64) {
        let survey = solve([2, 2, 2], seed: seed) { _ in seed.isMultiple(of: 2) }
        #expect(survey.questions.count == Survey.length)
        #expect(Set(survey.questions.map(\.id)).count == Survey.length)
    }

    @Test("Geri dönüp cevabını değiştirince sonraki sorular yenileniyor, aynı cevapta duruyor")
    func goingBack() {
        var survey = solve(beginner) { _ in false }
        let before = survey.questions
        survey.answer(survey.picks[1], at: 1)
        #expect(survey.questions == before)
        #expect(survey.isFinished)
        survey.answer(3, at: 1)
        #expect(survey.picks == [0, 3])
        #expect(survey.questions.count == 3)
    }

    @Test("Geçersiz cevap yok sayılıyor")
    func invalidPick() {
        var survey = Survey()
        survey.answer(99, at: 0)
        survey.answer(-1, at: 0)
        survey.answer(0, at: 5)
        #expect(survey.picks.isEmpty)
        #expect(survey.questions.count == 1)
    }

    @Test("Bilgi soruları eksiksiz")
    func items() {
        #expect(Set(Survey.items.map(\.text)).count == Survey.items.count)
        for item in Survey.items {
            #expect(item.answers.count == 3 && Set(item.answers).count == 3, "\(item.text)")
        }
        // Yeniden çözen farklı sorular görsün: her zorlukta sorulanın en az iki katı.
        for level in Level.allCases.dropFirst() {
            #expect(Survey.items.count { $0.level == level } >= Survey.perLevel * 2, "\(level.title)")
        }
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

    @Test("Serinin günleri: ay sınırını geçer, kopunca kalır, yenisi başlayınca değişir")
    func streakDays() {
        var learner = Learner()
        #expect(learner.streakDays(calendar: calendar) == nil)
        for day in 27...31 { learner.finishQuiz(now: date(day, 23), calendar: calendar) }
        learner.finishQuiz(now: date(1, 0, month: 4), calendar: calendar)
        let days = date(27, 0)...date(1, 0, month: 4)
        #expect(learner.streakDays(calendar: calendar) == days)
        #expect(learner.currentStreak(now: date(3, month: 4), calendar: calendar) == 0)
        #expect(learner.streakDays(calendar: calendar) == days)
        learner.finishQuiz(now: date(3, month: 4), calendar: calendar)
        #expect(learner.streakDays(calendar: calendar) == date(3, 0, month: 4)...date(3, 0, month: 4))
    }

    @Test("Hatırlatma: çözülen gün ve geçmiş saat atlanır, seri cümlesi yalnız seri varken gelir")
    func reminders() {
        var learner = Learner()
        func plan(_ now: Date) -> [ReminderSlot] {
            learner.reminders(hour: 20, minute: 30, now: now, calendar: calendar)
        }
        func at(_ day: Int) -> Date { date(day, 20).addingTimeInterval(30 * 60) }

        // Hiç test yok: bugünden başlar, seriden söz etmez.
        #expect(plan(date(1)).map(\.date) == (1...14).map(at))
        #expect(plan(date(1)).allSatisfy { !$0.keepsStreak })
        // Saat geçtiyse ya da tam o andaysa yarından başlar.
        #expect(plan(at(1)).map(\.date) == (2...15).map(at))

        learner.finishQuiz(now: date(1), calendar: calendar)
        #expect(plan(date(1, 11)).map(\.date) == (2...15).map(at))
        // Yarın seri hâlâ kurtarılabilir, ertesi gün kopmuştur.
        #expect(plan(date(1, 11)).map(\.keepsStreak) == [true] + Array(repeating: false, count: 13))
        #expect(plan(date(2, 0)).first == ReminderSlot(date: at(2), keepsStreak: true))
        #expect(plan(date(3, 0)).first == ReminderSlot(date: at(3), keepsStreak: false))
    }

    @Test("Takvim: hafta pazartesi başlıyor, ay dışındaki günler boş")
    func calendarWeeks() {
        var turkish = Calendar.turkish
        turkish.timeZone = calendar.timeZone
        // 1 Mart 2026 pazar.
        #expect(turkish.week(of: date(1)) == [23, 24, 25, 26, 27, 28].map { date($0, 0, month: 2) } + [date(1, 0)])
        #expect(turkish.week(of: date(2)).first == date(2, 0))
        let weeks = turkish.weeks(ofMonth: date(15))
        #expect(weeks.count == 6)
        #expect(weeks.allSatisfy { $0.count == 7 })
        #expect(weeks.first == [nil, nil, nil, nil, nil, nil, date(1, 0)])
        #expect(weeks.joined().compactMap(\.self) == (1...31).map { date($0, 0) })
    }

    @Test("40 terim öğrenilince unvan bir kez atlıyor")
    func promotion() {
        var learner = Learner()
        let ids = glossary.terms(at: .vibecoder).map(\.id)
        let needed = learner.neededCount(at: .vibecoder, in: glossary)
        #expect(needed == 40)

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

    @Test("Senior Developer son unvan")
    func lastLevel() {
        var learner = Learner(level: .seniorDeveloper)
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
                    #expect(question.body.range(ofTerm: question.term.name) == nil)
                }
            }
        }
    }

    @Test("Yeni kullanıcıya önce temel terimler soruluyor")
    func basicsFirst() {
        var rng = SeededGenerator(seed: 4)
        let quiz = QuizBuilder.make(for: Learner(), glossary: glossary, using: &rng)
        #expect(quiz.allSatisfy { $0.term.order < 16 })
    }

    @Test("Boşluk yalnızca terimin kendisine konuyor")
    func blanks() {
        #expect("JavaScript değil Java, java'yı dene".replacingTerm("Java", with: "_") == "JavaScript değil _, _'yı dene")
        #expect("commit'le ve .env dosyası".replacingTerm(".env", with: "_") == "commit'le ve _ dosyası")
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
        let count = glossary.terms(at: .vibecoder).count
        #expect(Set((0..<count).map { word(date(1), skips: $0).id }).count == count)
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
        #expect(!(0..<200).contains { word(date(3), learner, skips: $0).id == first.id })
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
    private let folder = FileManager.default.temporaryDirectory.appending(path: "kodca-\(UUID().uuidString)")
    private let defaults = UserDefaults(suiteName: "test-\(UUID().uuidString)")!
    private var url: URL { folder.appending(path: "kodca.store") }

    private func open(_ access: LearnerStore.Access = .app) -> LearnerStore {
        LearnerStore(access, url: url, defaults: defaults)
    }

    private func sample() -> Learner {
        var learner = Learner(level: .juniorDeveloper, surveyDone: true)
        learner.record("api", correct: true)
        learner.record("git", correct: false)
        learner.finishQuiz()
        return learner
    }

    @Test("Uygulama kapanıp açılınca ilerleme aynen duruyor")
    func roundTrip() {
        #expect(open().load() == Learner())
        open().save(sample())
        let first = open().load()
        #expect(first.level == .juniorDeveloper)
        #expect(first.surveyDone)
        #expect(first.cards["api"]?.box == 1)
        #expect(first.cards["git"]?.box == 0)
        #expect(first.quizCount == 1)
        #expect(first.currentStreak() == 1)
    }

    @Test("Kaydı güncellemek ikinci satır açmıyor")
    func updates() {
        let store = open()
        var learner = sample()
        store.save(learner)
        learner.record("git", correct: true)
        store.save(learner)
        #expect(store.load().cards.count == 2)
        #expect(store.load().cards["git"]?.box == 1)
    }

    @Test("Widget uygulamanın yazdığını okuyor, veritabanı yokken çökmüyor")
    func widgetReads() {
        #expect(open(.widget).load() == Learner())
        #expect(!FileManager.default.fileExists(atPath: url.path))
        let app = open()
        app.save(sample())
        #expect(open(.widget).load().level == .juniorDeveloper)
        #expect(open(.widget).currentWord().level == .juniorDeveloper)
        // Uygulama açıkken yapılan değişiklik de görünmeli.
        var learner = app.load()
        learner.level = .developer
        app.save(learner)
        #expect(open(.widget).load().level == .developer)
    }

    @Test("İlk sürümün kaydı bir kez taşınıyor")
    func legacyImport() throws {
        defaults.set(try JSONEncoder().encode(sample()), forKey: "learner")
        #expect(open().load().cards["api"]?.box == 1)
        #expect(defaults.data(forKey: "learner") == nil)
        #expect(open().load().level == .juniorDeveloper)
    }

    @Test("Bozuk eski kayıt ve bozuk veritabanı çökertmiyor")
    func corrupted() throws {
        defaults.set(Data("bozuk".utf8), forKey: "learner")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data(repeating: 7, count: 9000).write(to: url)
        let store = open()
        #expect(store.load() == Learner())
        store.save(sample())
        #expect(open().load().quizCount == 1)
        #expect(FileManager.default.fileExists(atPath: url.path + ".bozuk"))

        // "Bütün verilerimi sil" kenara alınan eski kopyayı da götürmeli.
        store.eraseAll()
        let leftovers = try FileManager.default.contentsOfDirectory(atPath: folder.path).filter { $0.contains("bozuk") }
        #expect(leftovers.isEmpty)
    }

    @Test("İki cihazdan gelen kopyalarda en yenisi geçerli, seri korunuyor")
    func mergesDevices() throws {
        let context = ModelContext(Database.open(at: url, iCloudContainer: nil))
        context.insert(CardRecord(termID: "api", box: 3, due: date(9), updatedAt: date(5)))
        context.insert(CardRecord(termID: "api", box: 1, due: date(3), updatedAt: date(2)))
        let old = ProfileRecord()
        old.surveyDone = true; old.streak = 6; old.lastQuiz = date(5); old.quizCount = 9; old.updatedAt = date(5)
        let new = ProfileRecord()
        new.level = 1; new.surveyDone = true; new.updatedAt = date(6)
        context.insert(old)
        context.insert(new)
        try context.save()

        let store = open()
        let merged = store.load()
        #expect(merged.cards["api"]?.box == 3)
        #expect(merged.level == .juniorVibecoder)
        #expect(merged.streak == 6)
        #expect(merged.quizCount == 9)

        store.save(merged)
        #expect(try context.fetchCount(FetchDescriptor<CardRecord>()) == 1)
        #expect(try context.fetchCount(FetchDescriptor<ProfileRecord>()) == 1)
        #expect(open().load() == merged)
    }

    @Test("Kaydedilen terimler: en yeni üstte, iki kez eklenmiyor, çıkarılabiliyor")
    func saved() {
        let store = open()
        store.setSaved(true, id: "api", now: date(1))
        store.setSaved(true, id: "git", now: date(2))
        store.setSaved(true, id: "api", now: date(3))
        #expect(open().savedIDs() == ["git", "api"])
        store.setSaved(false, id: "git")
        #expect(open().savedIDs() == ["api"])
    }

    @Test("Kelime atlamak ilerlemeyi etkilemiyor, silmek her şeyi siliyor")
    func skipsAndErase() {
        let store = open()
        store.save(sample())
        store.setSaved(true, id: "api")
        let before = store.currentWord()
        store.skipWord()
        #expect(store.currentWord() != before)
        #expect(store.load().level == .juniorDeveloper)
        store.eraseAll()
        #expect(store.skips == 0)
        #expect(open().load() == Learner())
        #expect(open().savedIDs().isEmpty)
    }
}

@Suite("Dışarıdan gelen girdi")
struct UntrustedInputTests {
    /// Bağlantıyı başka uygulamalar ve siteler de açabilir; yalnızca bilinen bir terime götürebilir.
    @Test("Garip bağlantılar hiçbir terimi açmıyor", arguments: [
        "kodca://term/", "kodca://term", "kodca://sil/api", "https://term/api", "kodca:term/api",
        "kodca://term/../../api/..", "kodca://term/%00api", "kodca://term/api'%20OR%201=1", "kodca://term/" + String(repeating: "a", count: 50_000),
    ])
    func oddLinks(_ link: String) {
        let term = URL(string: link).flatMap(Term.id(fromDeepLink:)).flatMap(Glossary.shared.term)
        #expect(term == nil)
    }

    @Test("Çok uzun ve tuhaf aramalar çökertmiyor", arguments: [
        String(repeating: "deploy ", count: 5_000), "((((*+?[", "\u{202E}tset", "👩‍👩‍👧‍👦", "\0", ".", "%@%n%s",
    ])
    func oddSearches(_ query: String) {
        #expect(Glossary.shared.search(query).count <= Glossary.shared.terms.count)
    }
}
