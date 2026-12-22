import KodcaKit
import SwiftUI

/// Elle çekilmiş fosforlu kalem izi: kenarları hafif eğik. `progress` izin ne kadarının çekildiği.
struct MarkerStroke: Shape {
    var progress: CGFloat = 1

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func path(in rect: CGRect) -> Path {
        guard progress > 0 else { return Path() }
        let slant = min(rect.height * 0.12, 7)
        let end = rect.minX + slant + (rect.width - slant) * min(progress, 1)
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + slant, y: rect.minY + rect.height * 0.06))
        path.addLine(to: CGPoint(x: end, y: rect.minY))
        path.addLine(to: CGPoint(x: end - slant, y: rect.maxY - rect.height * 0.05))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

/// Uygulamanın imzası: üstü fosforlu kalemle çizilmiş kelime.
struct MarkedText: View {
    let text: String
    let marker: Color
    var font: Font = .headword
    /// `true` ise kalem izi soldan sağa çekilir.
    var draws = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var drawn = false

    var body: some View {
        Text(text)
            .font(font)
            .foregroundStyle(isPlain ? Palette.ink : Palette.inkOnMarker)
            .lineLimit(1)
            .minimumScaleFactor(0.4)
            .padding(.horizontal, 10)
            .padding(.vertical, 2)
            .background { MarkerStroke(progress: isPlain ? 0 : 1).fill(marker) }
            .onAppear {
                guard draws, !drawn else { return }
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.55).delay(0.35)) { drawn = true }
            }
    }

    private var isPlain: Bool { draws && !drawn }
}

/// Unvanın adı, öğrenilen terim kadar fosforlanır. İlerleme çubuğunun yerini tutar.
struct LevelProgress: View {
    let level: Level
    let marker: Color
    let learned: Int
    let needed: Int
    var font: Font = .pageTitle

    private var progress: CGFloat { needed == 0 ? 0 : CGFloat(min(learned, needed)) / CGFloat(needed) }

    var body: some View {
        ZStack {
            title(Palette.ink)
            // Boyanan kısımda yazı koyu kalsın diye aynı yazı ikinci kez, izin şekliyle kesilerek çizilir.
            title(Palette.inkOnMarker)
                .background(marker)
                .mask { MarkerStroke(progress: progress) }
        }
        .background { MarkerStroke().fill(Palette.line.opacity(0.7)) }
        .animation(.easeOut(duration: 0.5), value: progress)
        .accessibilityElement()
        .accessibilityLabel("\(level.title): \(needed) terimden \(min(learned, needed)) tanesi öğrenildi")
    }

    private func title(_ color: Color) -> some View {
        Text(level.title)
            .font(font)
            .foregroundStyle(color)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .padding(.horizontal, 10)
            .padding(.vertical, 3)
    }
}

extension String {
    /// Cümlenin içinde geçen terimi fosforlu gösterir.
    func marking(_ word: String, with marker: Color) -> AttributedString {
        var text = AttributedString(self)
        if let range = range(ofTerm: word), let marked = Range(range, in: text) {
            text[marked].backgroundColor = marker
            text[marked].foregroundColor = Palette.inkOnMarker
        }
        return text
    }
}

struct InkButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.strong)
            .foregroundStyle(Palette.paper)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, minHeight: 54)
            .padding(.horizontal, 16)
            .background(Palette.ink, in: .rect(cornerRadius: 16))
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

extension ButtonStyle where Self == InkButtonStyle {
    static var ink: InkButtonStyle { InkButtonStyle() }
}

/// Fosforlu kartın üstündeki yuvarlak düğme.
struct MarkerButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 17, weight: .bold))
            .foregroundStyle(Palette.inkOnMarker)
            .frame(width: 46, height: 46)
            .background(Palette.inkOnMarker.opacity(configuration.isPressed ? 0.2 : 0.1), in: .circle)
            .contentShape(.circle)
    }
}

enum Appearance {
    /// Sistem başlıkları ve sekmeler de uygulamanın yazısını kullansın.
    @MainActor static func apply() {
        func font(_ face: Typeface, _ size: CGFloat, _ style: UIFont.TextStyle) -> UIFont {
            let base = UIFont(name: face.rawValue, size: size) ?? .systemFont(ofSize: size, weight: .bold)
            return UIFontMetrics(forTextStyle: style).scaledFont(for: base, maximumPointSize: size * 1.5)
        }
        let ink = UIColor(Palette.ink)
        UINavigationBar.appearance().largeTitleTextAttributes = [
            .font: font(.heavy, 34, .largeTitle), .foregroundColor: ink,
        ]
        UINavigationBar.appearance().titleTextAttributes = [
            .font: font(.semibold, 17, .headline), .foregroundColor: ink,
        ]
        let tab = UIFont(name: Typeface.semibold.rawValue, size: 11) ?? .systemFont(ofSize: 11, weight: .semibold)
        UITabBarItem.appearance().setTitleTextAttributes([.font: tab], for: .normal)
        UITabBarItem.appearance().setTitleTextAttributes([.font: tab], for: .selected)
    }
}
