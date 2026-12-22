import Foundation

public enum Category: String, Codable, CaseIterable, Identifiable, Sendable {
    case temel, git, web, veri, hata, yz, yayin, guvenlik, mimari

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .temel: "Temel"
        case .git: "Git"
        case .web: "Web"
        case .veri: "Veri"
        case .hata: "Hata bulma"
        case .yz: "Yapay zeka"
        case .yayin: "Yayına alma"
        case .guvenlik: "Güvenlik"
        case .mimari: "Mimari"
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

    public var deepLink: URL { URL(string: "kodca://term/\(id)")! }

    /// `kodca://term/<id>` bağlantısından terim kimliğini çıkarır.
    public static func id(fromDeepLink url: URL) -> String? {
        guard url.scheme == "kodca", url.host() == "term" else { return nil }
        let id = url.lastPathComponent
        return id.isEmpty || id == "/" ? nil : id
    }
}
