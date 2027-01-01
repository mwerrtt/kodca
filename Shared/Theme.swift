import KodcaKit
import SwiftUI

/// Zemin sade durur, renk yalnızca seviyeyi anlatır: her unvanın kendi rengi var.
enum Palette {
    static let paper = adaptive(light: 0xFFFFFF, dark: 0x0F1226)
    static let surface = adaptive(light: 0xF1F3F9, dark: 0x1D2142)
    static let line = adaptive(light: 0xE2E5F0, dark: 0x31365F)
    static let ink = adaptive(light: 0x1A1F4B, dark: 0xECEEFA)
    static let faded = adaptive(light: 0x5B6080, dark: 0xA9AECF)
    static let right = adaptive(light: 0x14744D, dark: 0x6FE0AE)
    static let wrong = adaptive(light: 0xBF2C43, dark: 0xFF93A3)
    static let rightFill = adaptive(light: 0xD5F5E5, dark: 0x1C4A3C)
    static let wrongFill = adaptive(light: 0xFDE6EA, dark: 0x4E2234)
    /// Renkli kartın üstündeki yazı, düğme ve ilerleme çubuğunun zemini.
    static let inkOnCard = adaptive(light: 0x1A1F4B, dark: 0xF4F5FC)
    static let cardButton = Color(uiColor: UIColor {
        UIColor.white.withAlphaComponent($0.userInterfaceStyle == .dark ? 0.12 : 0.5)
    })
    /// Parlak seviye renginin üstündeki yazı; koyu temada da koyu kalır.
    static let inkOnMarker = Color(uiColor: UIColor(hex: 0x1A1F4B))

    static func adaptive(light: UInt32, dark: UInt32) -> Color {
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
    /// Kartın zemini: açık temada seviyenin rengi, koyu temada onun koyusu.
    var card: Color {
        switch self {
        case .vibecoder: Palette.adaptive(light: 0xFFE14D, dark: 0x463A0E)
        case .juniorVibecoder: Palette.adaptive(light: 0xFFA6CB, dark: 0x4A2140)
        case .juniorDeveloper: Palette.adaptive(light: 0x86E6BA, dark: 0x134233)
        case .developer: Palette.adaptive(light: 0x93CFFF, dark: 0x173B5E)
        case .seniorDeveloper: Palette.adaptive(light: 0xC9B6FF, dark: 0x382A66)
        }
    }

    /// Kartın üstündeki büyük yazı: koyu temada seviyenin parlak rengi.
    var cardTitle: Color {
        switch self {
        case .vibecoder: Palette.adaptive(light: 0x1A1F4B, dark: 0xFFE14D)
        case .juniorVibecoder: Palette.adaptive(light: 0x1A1F4B, dark: 0xFFA6CB)
        case .juniorDeveloper: Palette.adaptive(light: 0x1A1F4B, dark: 0x86E6BA)
        case .developer: Palette.adaptive(light: 0x1A1F4B, dark: 0x93CFFF)
        case .seniorDeveloper: Palette.adaptive(light: 0x1A1F4B, dark: 0xC9B6FF)
        }
    }

    var marker: Color {
        switch self {
        case .vibecoder: Color(uiColor: UIColor(hex: 0xFFE14D))
        case .juniorVibecoder: Color(uiColor: UIColor(hex: 0xFFA6CB))
        case .juniorDeveloper: Color(uiColor: UIColor(hex: 0x86E6BA))
        case .developer: Color(uiColor: UIColor(hex: 0x93CFFF))
        case .seniorDeveloper: Color(uiColor: UIColor(hex: 0xC9B6FF))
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
    @MainActor static var headword: Font { kodca(.heavy, 48, relativeTo: .largeTitle) }
    @MainActor static var pageTitle: Font { kodca(.heavy, 34, relativeTo: .largeTitle) }
    @MainActor static var question: Font { kodca(.semibold, 26, relativeTo: .title2) }
    @MainActor static var lead: Font { kodca(.semibold, 20, relativeTo: .title3) }
    @MainActor static var entry: Font { kodca(.semibold, 18, relativeTo: .headline) }
    @MainActor static var strong: Font { kodca(.semibold, 17) }
    @MainActor static var copy: Font { kodca(.regular, 17) }
    @MainActor static var label: Font { kodca(.medium, 15, relativeTo: .subheadline) }
    @MainActor static var small: Font { kodca(.regular, 15, relativeTo: .subheadline) }
    @MainActor static var note: Font { kodca(.regular, 13, relativeTo: .footnote) }
}
