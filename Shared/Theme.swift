import KodcaKit
import SwiftUI

/// Renkler fosforlu kalem takımından gelir: her unvanın kendi kalemi var.
enum Palette {
    static let paper = adaptive(light: 0xF3F5FA, dark: 0x14172B)
    static let surface = adaptive(light: 0xFFFFFF, dark: 0x20244A)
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
