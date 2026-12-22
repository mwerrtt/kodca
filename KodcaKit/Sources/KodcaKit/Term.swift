import Foundation

public enum Category: String, Codable, CaseIterable, Identifiable, Sendable {
    case temel, dil, cerceve, arac, web, tasarim, mobil, veri, git, hata, yayin, guvenlik, yz, mimari, ekip

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .temel: "Temel"
        case .dil: "Diller"
        case .cerceve: "Framework'ler"
        case .arac: "Araçlar"
        case .web: "Web"
        case .tasarim: "Tasarım"
        case .mobil: "Mobil"
        case .veri: "Veri"
        case .git: "Git"
        case .hata: "Hata ve test"
        case .yayin: "Yayına alma"
        case .guvenlik: "Güvenlik"
        case .yz: "Yapay zeka"
        case .mimari: "Mimari"
        case .ekip: "Ekip ve iş"
        }
    }
}

public struct Term: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    /// Türkçe okunuşu.
    public let say: String
    public let category: Category
    public let level: Level
    /// Widget'a sığan tek cümlelik anlam.
    public let short: String
    public let detail: String
    /// Yapay zekanın bu terimi kullandığı örnek cümle.
    public let ai: String
    /// Kullanıcının yapay zekaya yazabileceği örnek cümle.
    public let prompt: String
    /// Aramada bulunması için diğer adları ve Türkçe karşılıkları.
    public let aliases: [String]
    /// Kısaltmaların açılımı: CRUD → Create, Read, Update, Delete.
    public let expansion: String?
    /// Seviye dosyasındaki yeri. Temel terimler dosyanın başında durur ve önce sorulur.
    let order: Int

    public var deepLink: URL { URL(string: "kodca://term/\(id)")! }

    /// `kodca://term/<id>` bağlantısından terim kimliğini çıkarır.
    public static func id(fromDeepLink url: URL) -> String? {
        guard url.scheme == "kodca", url.host() == "term" else { return nil }
        let id = url.lastPathComponent
        return id.isEmpty || id == "/" ? nil : id
    }
}

extension String {
    /// Terimin cümlede tam kelime olarak geçtiği ilk yer: "Java", "JavaScript" içinde bulunmaz,
    /// "commit'le" gibi kesme işaretiyle gelen ekler ise kabul edilir.
    public func range(ofTerm name: String) -> Range<String.Index>? {
        guard range(of: name, options: .caseInsensitive) != nil else { return nil }
        let pattern = "(?<![\\p{L}\\p{N}])" + NSRegularExpression.escapedPattern(for: name) + "(?![\\p{L}\\p{N}])"
        return range(of: pattern, options: [.regularExpression, .caseInsensitive])
    }

    func replacingTerm(_ name: String, with replacement: String) -> String {
        var text = self
        while let range = text.range(ofTerm: name) { text.replaceSubrange(range, with: replacement) }
        return text
    }
}
