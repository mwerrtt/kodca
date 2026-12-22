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

    /// Boş aramada hepsini, doluysa önce adı eşleşenleri, sonra açıklaması eşleşenleri verir.
    public func search(_ query: String, level: Level? = nil) -> [Term] {
        let pool = terms
            .filter { level == nil || $0.level == level }
            .sorted { $0.name.searchKey < $1.name.searchKey }
        let key = query.searchKey
        guard !key.isEmpty else { return pool }

        let byName = pool.filter { $0.name.searchKey.contains(key) || $0.say.searchKey.contains(key) }
        let matched = Set(byName.map(\.id))
        let byText = pool.filter {
            !matched.contains($0.id) && ($0.short.searchKey.contains(key) || $0.detail.searchKey.contains(key))
        }
        return byName.filter { $0.name.searchKey.hasPrefix(key) }
            + byName.filter { !$0.name.searchKey.hasPrefix(key) }
            + byText
    }

    // MARK: - Yükleme

    private struct Row: Decodable {
        let id, name, say, short, detail, ai, prompt: String
        let category: Category
    }

    static func fileName(for level: Level) -> String {
        switch level {
        case .vibecoder: "terms-0-vibecoder"
        case .juniorVibecoder: "terms-1-junior-vibecoder"
        case .juniorDeveloper: "terms-2-junior-developer"
        case .developer: "terms-3-developer"
        }
    }

    static func load() throws -> Glossary {
        let terms = try Level.allCases.flatMap { level in
            guard let url = Bundle.module.url(forResource: fileName(for: level), withExtension: "json") else {
                throw CocoaError(.fileNoSuchFile)
            }
            return try JSONDecoder().decode([Row].self, from: Data(contentsOf: url)).map {
                Term(id: $0.id, name: $0.name, say: $0.say, category: $0.category, level: level,
                     short: $0.short, detail: $0.detail, ai: $0.ai, prompt: $0.prompt)
            }
        }
        return Glossary(terms: terms)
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
}
