import Foundation

/// Bir terimin öğrenilme durumu (Leitner kutusu).
public struct Card: Codable, Equatable, Sendable {
    /// Kutu numarasına göre bir sonraki tekrar için beklenen gün sayısı.
    static let intervals = [0, 1, 3, 7, 14, 30]
    static let learnedBox = 2

    public var box = 0
    public var due: Date

    public var isLearned: Bool { box >= Self.learnedBox }
}

/// Kullanıcının bütün ilerlemesi. Uygulama ve widget aynı kaydı okur.
public struct Learner: Codable, Equatable, Sendable {
    /// Unvan atlamak için seviyede öğrenilmesi gereken terim sayısı.
    public static let promotionGoal = 40

    public var level: Level = .vibecoder
    public var surveyDone = false
    public internal(set) var cards: [String: Card] = [:]
    public internal(set) var streak = 0
    public internal(set) var lastQuiz: Date?
    public internal(set) var quizCount = 0

    public init(level: Level = .vibecoder, surveyDone: Bool = false) {
        self.level = level
        self.surveyDone = surveyDone
    }

    // MARK: - Cevaplar

    public func isLearned(_ id: String) -> Bool { cards[id]?.isLearned ?? false }

    /// Doğru cevap terimi bir üst kutuya taşır; ama yalnızca tekrar günü geldiyse.
    /// Böylece aynı gün arka arkaya test çözerek unvan atlanamaz.
    public mutating func record(_ id: String, correct: Bool, now: Date = .now, calendar: Calendar = .current) {
        let today = calendar.startOfDay(for: now)
        var card = cards[id] ?? Card(due: today)
        if !correct {
            card.box = max(0, card.box - 1)
            card.due = today
        } else if card.due <= now {
            card.box = min(card.box + 1, Card.intervals.count - 1)
            card.due = calendar.date(byAdding: .day, value: Card.intervals[card.box], to: today) ?? today
        }
        cards[id] = card
    }

    public mutating func finishQuiz(now: Date = .now, calendar: Calendar = .current) {
        if !hasQuizzed(on: now, calendar: calendar) {
            streak = currentStreak(now: now, calendar: calendar) + 1
        }
        lastQuiz = now
        quizCount += 1
    }

    public func hasQuizzed(on day: Date = .now, calendar: Calendar = .current) -> Bool {
        lastQuiz.map { calendar.isDate($0, inSameDayAs: day) } ?? false
    }

    /// Dün ya da bugün test çözülmediyse seri bitmiştir.
    public func currentStreak(now: Date = .now, calendar: Calendar = .current) -> Int {
        guard let lastQuiz else { return 0 }
        let days = calendar.dateComponents(
            [.day], from: calendar.startOfDay(for: lastQuiz), to: calendar.startOfDay(for: now)
        ).day ?? .max
        return days <= 1 ? streak : 0
    }

    // MARK: - Seviye

    public func learnedCount(at level: Level, in glossary: Glossary) -> Int {
        glossary.terms(at: level).count { isLearned($0.id) }
    }

    public var learnedTotal: Int { cards.values.count { $0.isLearned } }

    public func neededCount(at level: Level, in glossary: Glossary) -> Int {
        min(Self.promotionGoal, glossary.terms(at: level).count)
    }

    /// Yeterince terim öğrenildiyse bir üst unvana geçirir ve yeni unvanı döner.
    public mutating func promoteIfReady(in glossary: Glossary) -> Level? {
        guard let next = level.next,
              learnedCount(at: level, in: glossary) >= neededCount(at: level, in: glossary)
        else { return nil }
        level = next
        return next
    }

    /// Bugün tekrar edilmesi gereken, daha önce görülmüş terim sayısı.
    public func dueCount(in glossary: Glossary, now: Date = .now) -> Int {
        glossary.terms.count { $0.level <= level && (cards[$0.id].map { $0.due <= now } ?? false) }
    }

    /// Bugün cevaplanırsa ilerleme sağlayacak terim var mı?
    public func hasProgressToMake(in glossary: Glossary, now: Date = .now) -> Bool {
        dueCount(in: glossary, now: now) > 0 || glossary.terms(at: level).contains { cards[$0.id] == nil }
    }
}
