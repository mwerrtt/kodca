import KodcaKit
import SwiftUI

/// Renkler fosforlu kalem takımından gelir: her unvanın kendi kalemi var.
enum Palette {
    static let paper = adaptive(light: 0xF3F5FA, dark: 0x12152A)
    static let surface = adaptive(light: 0xFFFFFF, dark: 0x1D2142)
    static let line = adaptive(light: 0xDDE1EE, dark: 0x31365F)
    static let ink = adaptive(light: 0x1A1F4B, dark: 0xECEEFA)
    static let faded = adaptive(light: 0x5B6080, dark: 0xA9AECF)
    static let right = adaptive(light: 0x14744D, dark: 0x6FE0AE)
    static let wrong = adaptive(light: 0xBF2C43, dark: 0xFF93A3)
    /// Fosforlu zeminin üstündeki yazı; koyu temada da koyu kalır.
    static let inkOnMarker = Color(uiColor: UIColor(hex: 0x1A1F4B))

    private static func adaptive(light: UInt32, dark: UInt32) -> Color {
        Color(uiColor: UIColor { UIColor(hex: $0.userInterfaceStyle == .dark ? dark : light) })
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

extension Level {
    var marker: Color {
        switch self {
        case .vibecoder: Color(uiColor: UIColor(hex: 0xFFE14D))
        case .juniorVibecoder: Color(uiColor: UIColor(hex: 0xFFA6CB))
        case .juniorDeveloper: Color(uiColor: UIColor(hex: 0x86E6BA))
        case .developer: Color(uiColor: UIColor(hex: 0x93CFFF))
        }
    }
}

/// Uygulamanın tek yazı ailesi: Geist. Bütün boyutlar kullanıcının yazı boyutu ayarına uyar.
enum Typeface: String {
    case regular = "Geist-Regular"
    case medium = "Geist-Medium"
    case semibold = "Geist-SemiBold"
    case heavy = "Geist-Bold"

    /// Ayarlar'daki "Kalın Metin" uygulamayla gelen yazılara kendiliğinden işlemez; bir üst kalınlığa geçilir.
    @MainActor var respectingBoldText: Typeface {
        guard UIAccessibility.isBoldTextEnabled else { return self }
        return switch self {
        case .regular, .medium: .semibold
        case .semibold, .heavy: .heavy
        }
    }
}

extension Font {
    @MainActor static func kodca(_ face: Typeface, _ size: CGFloat, relativeTo style: TextStyle = .body) -> Font {
        .custom(face.respectingBoldText.rawValue, size: size, relativeTo: style)
    }

    // Hesaplanan değerler: "Kalın Metin" uygulama açıkken değişirse yeni yazı kullanılsın.

    /// Terimin kendisi.
    @MainActor static var headword: Font { kodca(.heavy, 40, relativeTo: .largeTitle) }
    @MainActor static var pageTitle: Font { kodca(.heavy, 30, relativeTo: .largeTitle) }
    @MainActor static var question: Font { kodca(.heavy, 24, relativeTo: .title2) }
    @MainActor static var lead: Font { kodca(.semibold, 20, relativeTo: .title3) }
    @MainActor static var entry: Font { kodca(.semibold, 18, relativeTo: .headline) }
    @MainActor static var strong: Font { kodca(.semibold, 17) }
    @MainActor static var copy: Font { kodca(.regular, 17) }
    @MainActor static var label: Font { kodca(.medium, 15, relativeTo: .subheadline) }
    @MainActor static var small: Font { kodca(.regular, 15, relativeTo: .subheadline) }
    @MainActor static var note: Font { kodca(.regular, 13, relativeTo: .footnote) }
}
