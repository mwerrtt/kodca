import Foundation

/// Giriş testi: üç soru kişinin geçmişini sorar, altı soru bilgisini ölçer.
/// Geçmiş, hangi zorluktan başlanacağını ve ilk tahmini belirler; her bilgi cevabı bu tahmini düzeltir.
/// Bildikçe zor, bilemedikçe kolay soru gelir.
public struct Survey: Sendable {
    public struct Question: Sendable, Identifiable, Equatable {
        enum Kind: Sendable, Equatable {
            case background(points: [Double])
            case knowledge(Level, right: Int)
        }

        public let id: String
        public let text: String
        public let options: [String]
        let kind: Kind

        var level: Level? { if case .knowledge(let level, _) = kind { level } else { nil } }
    }

    public static let knowledgeCount = 6
    public static var backgroundCount: Int { background.count }
    public static var length: Int { backgroundCount + knowledgeCount }
    public static let unknown = "Bilmiyorum"
    /// Aynı zorluktan en fazla bu kadar soru gelir; unvan tek konuya bağlı kalmasın.
    static let perLevel = 3

    /// Şimdiye kadar sorulanlar. Sonuncusu henüz cevaplanmamış olabilir.
    public private(set) var questions: [Question]
    public private(set) var picks: [Int] = []

    public init() {
        questions = [Self.backgroundQuestion(0)]
    }

    public var isFinished: Bool { picks.count == Self.length }

    /// Bilgi sorularından kaçının doğru bilindiği.
    public var rightCount: Int { knowledge.count(where: \.isRight) }

    /// Geri dönüp cevabını değiştirenin sonraki soruları yeniden seçilir.
    public mutating func answer(_ pick: Int, at index: Int, using rng: inout some RandomNumberGenerator) {
        guard index <= picks.count, index < questions.count, questions[index].options.indices.contains(pick) else { return }
        if index < picks.count {
            guard picks[index] != pick else { return }
            picks.removeSubrange(index...)
            questions.removeSubrange((index + 1)...)
        }
        picks.append(pick)
        guard !isFinished else { return }
        questions.append(
            picks.count < Self.backgroundCount ? Self.backgroundQuestion(picks.count) : nextKnowledgeQuestion(using: &rng)
        )
    }

    public mutating func answer(_ pick: Int, at index: Int) {
        var rng = SystemRandomNumberGenerator()
        answer(pick, at: index, using: &rng)
    }

    // MARK: - Unvan

    /// Olasılığın ortasına düşen unvan. Tek bir dalgınlık ya da şans sonucu uçuramaz.
    public var level: Level {
        var sum = 0.0
        let measured = zip(Level.allCases, beliefs).first { sum += $0.1; return sum >= 0.5 }?.0 ?? .seniorDeveloper
        return isProfessional ? max(measured, .developer) : measured
    }

    /// Dört yıldan uzun süredir işi bu olan. Sorular kendi alanından gelmese de "Junior" denmez.
    private var isProfessional: Bool {
        guard picks.count >= 2 else { return false }
        return (0..<2).allSatisfy { index in
            if case .background(let points) = questions[index].kind { points[picks[index]] >= 3 } else { false }
        }
    }

    /// Kişinin her unvanda olma olasılığı; toplamı 1.
    var beliefs: [Double] {
        let points = zip(questions, picks).compactMap { question, pick -> Double? in
            if case .background(let points) = question.kind { points[pick] } else { nil }
        }
        let center = points.isEmpty ? 1.5 : points.reduce(0, +) / Double(points.count)
        let shares = Level.allCases.map { level in
            let distance = Double(level.rawValue) - center
            return knowledge.reduce(exp(-distance * distance / 3)) { share, answer in
                let chance = Self.chance(of: level, knowing: answer.level)
                return share * (answer.isRight ? chance : 1 - chance)
            }
        }
        let total = shares.reduce(0, +)
        return shares.map { $0 / total }
    }

    /// `level` unvanındaki birinin `question` zorluğundaki soruyu bilme olasılığı.
    static func chance(of level: Level, knowing question: Level) -> Double {
        switch level.rawValue - question.rawValue {
        case 1...: 0.95
        case 0: 0.82
        case -1: 0.4
        default: 0.2
        }
    }

    private var knowledge: [(level: Level, isRight: Bool)] {
        zip(questions, picks).compactMap { question, pick in
            if case .knowledge(let level, let right) = question.kind { (level, pick == right) } else { nil }
        }
    }

    // MARK: - Soru seçme

    private static func backgroundQuestion(_ index: Int) -> Question {
        let source = background[index]
        return Question(
            id: source.id, text: source.text, options: source.options.map(\.text),
            kind: .background(points: source.options.map(\.points))
        )
    }

    /// Bilip bilmeyeceği en belirsiz zorluk seçilir: cevabı en çok şey söyleyen soru odur.
    private func nextKnowledgeQuestion(using rng: inout some RandomNumberGenerator) -> Question {
        let shares = beliefs
        let level = Set(Self.items.map(\.level)).sorted()
            .filter { level in questions.count { $0.level == level } < Self.perLevel }
            .min { uncertainty(of: $0, shares) < uncertainty(of: $1, shares) }!
        let asked = Set(questions.map(\.id))
        let item = Self.items.filter { $0.level == level && !asked.contains($0.text) }.randomElement(using: &rng)!
        let options = item.answers.shuffled(using: &rng)
        return Question(
            id: item.text, text: item.text, options: options + [Self.unknown],
            kind: .knowledge(level, right: options.firstIndex(of: item.answers[0])!)
        )
    }

    private func uncertainty(of question: Level, _ shares: [Double]) -> Double {
        let chance = zip(Level.allCases, shares).reduce(0) { $0 + $1.1 * Self.chance(of: $1.0, knowing: question) }
        return abs(chance - 0.5)
    }
}
