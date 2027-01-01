import Foundation

/// Paketle gelen terimlerin tamamı. İnternet gerekmez.
public struct Glossary: Sendable {
    public let terms: [Term]
    private let byID: [String: Term]

    public init(terms: [Term]) {
        self.terms = terms
        byID = Dictionary(terms.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    public static let shared: Glossary = {
        do {
            return try Glossary.load()
        } catch {
            // Dosyalar uygulamanın içinde geliyor; okunamıyorsa derleme bozuktur.
            fatalError("Terim dosyaları okunamadı: \(error)")
        }
    }()

    public func term(_ id: String) -> Term? { byID[id] }

    public func terms(at level: Level) -> [Term] { terms.filter { $0.level == level } }

    /// Boş aramada hepsini alfabetik, doluysa en yakın eşleşmeden başlayarak verir.
    /// "nodejs ne demek" ya da "crud nedir" gibi sorular da çalışır.
    public func search(_ query: String, level: Level? = nil, category: Category? = nil) -> [Term] {
        let pool = terms
            .filter { (level == nil || $0.level == level) && (category == nil || $0.category == category) }
            .sorted { $0.name.sortKey < $1.name.sortKey }
        let key = query.questionStripped.compactKey
        guard !key.isEmpty else { return query.searchKey.isEmpty ? pool : [] }
        return pool.enumerated()
            .compactMap { offset, term in term.matchRank(key).map { (rank: $0, offset: offset, term: term) } }
            .sorted { ($0.rank, $0.offset) < ($1.rank, $1.offset) }
            .map(\.term)
    }

    /// Önce anlatımda adı geçen terimler, sonra aynı konudan komşular.
    public func related(to term: Term, limit: Int = 4) -> [Term] {
        let others = terms.filter { $0.id != term.id }
        // Çok kısa ya da günlük dilde geçen adlar ("Fix", "Test") yanlış bağ kurmasın.
        let mentioned = others.filter { other in
            (other.name.count > 3 && term.detail.range(ofTerm: other.name) != nil)
                || (term.name.count > 3 && other.detail.range(ofTerm: term.name) != nil)
        }
        let neighbours = others
            .filter { $0.category == term.category && !mentioned.contains($0) }
            .sorted { (abs($0.level.rawValue - term.level.rawValue), abs($0.order - term.order))
                < (abs($1.level.rawValue - term.level.rawValue), abs($1.order - term.order)) }
        return Array((mentioned + neighbours).prefix(limit))
    }

    // MARK: - Yükleme

    private struct Row: Decodable {
        let id, name, say, short, detail, ai, prompt: String
        let category: Category
        let aka, full: String?
    }

    static func fileName(for level: Level) -> String {
        switch level {
        case .vibecoder: "terms-0-vibecoder"
        case .juniorVibecoder: "terms-1-junior-vibecoder"
        case .juniorDeveloper: "terms-2-junior-developer"
        case .developer: "terms-3-developer"
        case .seniorDeveloper: "terms-4-senior-developer"
        }
    }

    static func load() throws -> Glossary {
        let terms = try Level.allCases.flatMap { level in
            guard let url = Bundle.module.url(forResource: fileName(for: level), withExtension: "json") else {
                throw CocoaError(.fileNoSuchFile)
            }
            return try JSONDecoder().decode([Row].self, from: Data(contentsOf: url)).enumerated().map { order, row in
                Term(id: row.id, name: row.name, say: row.say, category: row.category, level: level,
                     short: row.short, detail: row.detail, ai: row.ai, prompt: row.prompt,
                     aliases: row.aka?.components(separatedBy: ", ") ?? [], expansion: row.full, order: order)
            }
        }
        return Glossary(terms: terms)
    }
}

private extension Term {
    /// Küçük sayı daha yakın eşleşme; `nil` ise eşleşme yok.
    func matchRank(_ key: String) -> Int? {
        let nameKey = name.compactKey
        let aliasKeys = aliases.map(\.compactKey)
        if nameKey == key { return 0 }
        if aliasKeys.contains(key) || say.compactKey == key { return 1 }
        if nameKey.hasPrefix(key) { return 2 }
        if aliasKeys.contains(where: { $0.hasPrefix(key) }) || say.compactKey.hasPrefix(key) { return 3 }
        // Tek harf her yerde geçer; buradan sonrası en az iki harf ister.
        guard key.count > 1 else { return nil }
        if nameKey.contains(key) || aliasKeys.contains(where: { $0.contains(key) }) { return 4 }
        if expansion?.compactKey.contains(key) == true { return 5 }
        guard key.count > 2 else { return nil }
        return short.compactKey.contains(key) || detail.compactKey.contains(key) ? 6 : nil
    }
}

extension String {
    /// "Kütüphane", "KUTUPHANE" ve "kutuphane" aynı sonucu versin diye; ı/I/İ/i de tek harfe iner.
    var searchKey: String {
        replacingOccurrences(of: "ı", with: "i")
            .replacingOccurrences(of: "İ", with: "i")
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "en_US"))
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Nokta, boşluk ve tireyi de atar: "Node.js", "node js" ve "nodejs" aynı olur.
    var compactKey: String { String(searchKey.filter { $0.isLetter || $0.isNumber || $0 == "+" || $0 == "#" }) }

    /// ".env" noktayla değil E ile sıralansın.
    public var sortKey: String { compactKey }

    /// Sondaki soru kalıbını atar: "crud ne demek?" → "crud".
    var questionStripped: String {
        let key = searchKey.trimmingCharacters(in: .punctuationCharacters.subtracting(["."]))
        let endings = [" ne ise yarar", " ne anlama gelir", " ne anlama geliyor", " ne demek", " nedir", " anlami", " ne"]
        for ending in endings where key.hasSuffix(ending) { return String(key.dropLast(ending.count)) }
        return key
    }
}
