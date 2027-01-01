import Foundation

/// Kullanıcının unvanı. Sıra önemli: her seviye kendi terim dosyasına karşılık gelir.
public enum Level: Int, Codable, CaseIterable, Comparable, Identifiable, Sendable {
    case vibecoder
    case juniorVibecoder
    case juniorDeveloper
    case developer
    case seniorDeveloper

    public var id: Int { rawValue }

    public var title: String {
        switch self {
        case .vibecoder: "Vibecoder"
        case .juniorVibecoder: "Junior Vibecoder"
        case .juniorDeveloper: "Junior Developer"
        case .developer: "Developer"
        case .seniorDeveloper: "Senior Developer"
        }
    }

    public var summary: String {
        switch self {
        case .vibecoder:
            "Yapay zeka yazıyor, sen yönetiyorsun. Önce onun kullandığı temel kelimeleri öğrenelim."
        case .juniorVibecoder:
            "Temel kelimeler tamam. Sırada projenin parçaları ve Git ile çalışmak var."
        case .juniorDeveloper:
            "Artık sadece vibe değil. Güvenlik, veri ve yayına alma konularına giriyorsun."
        case .developer:
            "Vibe kısmı geride kaldı. Sistemlerin neden bozulduğunu konuşma zamanı."
        case .seniorDeveloper:
            "Kodu yazmak işin kolay yanı. Sen neyi, neden ve hangi bedelle seçtiğini anlatabiliyorsun."
        }
    }

    public var next: Level? { Level(rawValue: rawValue + 1) }

    public static func < (lhs: Level, rhs: Level) -> Bool { lhs.rawValue < rhs.rawValue }
}
