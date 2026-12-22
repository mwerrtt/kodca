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

/// Uygulamanın tek yazı ailesi: Schibsted Grotesk. Büyük I, küçük l ve ı birbirine karışmıyor;
/// terim öğretirken bu önemli. Bütün boyutlar kullanıcının yazı boyutu ayarına uyar.
enum Typeface: String {
    case regular = "SchibstedGrotesk-Regular"
    case medium = "SchibstedGrotesk-Medium"
    case semibold = "SchibstedGrotesk-SemiBold"
    case heavy = "SchibstedGrotesk-ExtraBold"
}

extension Font {
    static func kodca(_ face: Typeface, _ size: CGFloat, relativeTo style: TextStyle = .body) -> Font {
        .custom(face.rawValue, size: size, relativeTo: style)
    }

    /// Terimin kendisi.
    static let headword = kodca(.heavy, 42, relativeTo: .largeTitle)
    static let pageTitle = kodca(.heavy, 32, relativeTo: .largeTitle)
    static let question = kodca(.heavy, 25, relativeTo: .title2)
    static let lead = kodca(.semibold, 20, relativeTo: .title3)
    static let entry = kodca(.heavy, 18, relativeTo: .headline)
    static let strong = kodca(.semibold, 17)
    static let copy = kodca(.regular, 17)
    static let label = kodca(.medium, 15, relativeTo: .subheadline)
    static let small = kodca(.regular, 15, relativeTo: .subheadline)
    static let note = kodca(.regular, 13, relativeTo: .footnote)
}
