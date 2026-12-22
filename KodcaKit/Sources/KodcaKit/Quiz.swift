import Foundation

public struct QuizQuestion: Identifiable, Sendable {
    public enum Kind: CaseIterable, Sendable {
        /// Terimi gör, anlamını seç.
        case meaning
        /// Anlamı oku, terimi seç.
        case term
        /// Yapay zekanın cümlesindeki boşluğu doldur.
        case sentence
    }

    public let kind: Kind
    public let term: Term
    public let options: [Term]

    public var id: String { term.id }

    public var instruction: String {
        switch kind {
        case .meaning: "Bu ne demek?"
        case .term: "Hangi terim bu?"
        case .sentence: "Yapay zekanın cümlesinde boşluğa ne gelir?"
        }
    }

    public var body: String {
        switch kind {
        case .meaning: term.name
        case .term: term.short
        case .sentence: term.ai.replacingTerm(term.name, with: Self.blank)
        }
    }

    static let blank = "_____"

    public func label(for option: Term) -> String { kind == .meaning ? option.short : option.name }

    public func isCorrect(_ option: Term) -> Bool { option.id == term.id }
}

public enum QuizBuilder {
    public static let defaultCount = 8
    static let optionCount = 4

    /// Sıra: tekrar günü gelenler, hiç görülmemişler, sonra tekrar günü en yakın olanlar.
    public static func make(
        for learner: Learner, glossary: Glossary, count: Int = defaultCount, now: Date = .now,
        using rng: inout some RandomNumberGenerator
    ) -> [QuizQuestion] {
        let reachable = glossary.terms.filter { $0.level <= learner.level }
        let seen = reachable.compactMap { term in learner.cards[term.id].map { (term, $0) } }
        let due = seen.filter { $0.1.due <= now }.map(\.0).shuffled(using: &rng)
        // Yeni terimler temelden başlar: dosyadaki sırayla, ama her testte aynı sekizli gelmesin.
        let fresh = glossary.terms(at: learner.level)
            .filter { learner.cards[$0.id] == nil }
            .prefix(count * 2)
            .shuffled(using: &rng)
        let later = seen.filter { $0.1.due > now }.sorted { $0.1.due < $1.1.due }.map(\.0)

        return Array((due + fresh + later).prefix(count))
            .shuffled(using: &rng)
            .map { question(about: $0, glossary: glossary, using: &rng) }
    }

    public static func make(for learner: Learner, glossary: Glossary) -> [QuizQuestion] {
        var rng = SystemRandomNumberGenerator()
        return make(for: learner, glossary: glossary, using: &rng)
    }

    private static func question(
        about term: Term, glossary: Glossary, using rng: inout some RandomNumberGenerator
    ) -> QuizQuestion {
        let others = glossary.terms(at: term.level).filter { $0.id != term.id }.shuffled(using: &rng)
        // Aynı konudan en fazla iki yanıltıcı: hepsi aynı konudan olursa soru gereksiz zorlaşır.
        let close = others.filter { $0.category == term.category }.prefix(2)
        let far = others.filter { $0.category != term.category }.prefix(optionCount - 1 - close.count)
        return QuizQuestion(
            kind: QuizQuestion.Kind.allCases.randomElement(using: &rng)!,
            term: term,
            options: ([term] + close + far).shuffled(using: &rng)
        )
    }
}
