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

/// Kalem izi harflerin iki yanından bu kadar taşar. İz kenar boşluğuna taşırılır ki
/// işaretli kelime, altındaki düz yazıyla aynı hizadan başlasın.
private let markerBleed: CGFloat = 8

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
            .padding(.horizontal, markerBleed)
            .padding(.vertical, 2)
            .background { MarkerStroke(progress: isPlain ? 0 : 1).fill(marker) }
            .padding(.leading, -markerBleed)
            .onAppear {
                guard draws, !drawn else { return }
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.45).delay(0.2)) { drawn = true }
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

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var progress: CGFloat { needed == 0 ? 0 : CGFloat(min(learned, needed)) / CGFloat(needed) }

    var body: some View {
        ZStack {
            title(Palette.ink)
            // Boyanan kısımda yazı koyu kalsın diye aynı yazı ikinci kez, izin şekliyle kesilerek çizilir.
            title(Palette.inkOnMarker)
                .background(marker)
                .mask { MarkerStroke(progress: progress) }
        }
        .background { MarkerStroke().fill(Palette.line) }
        .padding(.leading, -markerBleed)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.5), value: progress)
        .accessibilityElement()
        .accessibilityLabel("\(level.title): \(needed) terimden \(min(learned, needed)) tanesi öğrenildi")
    }

    private func title(_ color: Color) -> some View {
        Text(level.title)
            .font(font)
            .foregroundStyle(color)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .padding(.horizontal, markerBleed)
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

/// Kartın altındaki ikincil düğmeler.
struct QuietButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.label)
            .foregroundStyle(Palette.ink)
            .lineLimit(1)
            .padding(.horizontal, 14)
            .frame(minWidth: 46, minHeight: 46)
            .background(configuration.isPressed ? Palette.line : Palette.paper, in: .capsule)
            .contentShape(.capsule)
    }
}

extension AnyTransition {
    /// Adım adım ilerleyen ekranlar: sıradaki sağdan gelir, geri dönünce soldan.
    static func step(forward: Bool, reduceMotion: Bool) -> AnyTransition {
        guard !reduceMotion else { return .opacity }
        return .asymmetric(
            insertion: .move(edge: forward ? .trailing : .leading).combined(with: .opacity),
            removal: .move(edge: forward ? .leading : .trailing).combined(with: .opacity)
        )
    }
}

/// Sistem başlıkları geniş ekranlarda 20, diğerlerinde 16 punto içeriden başlar.
func pageMargin(for width: CGFloat) -> CGFloat { width >= 414 ? 20 : 16 }

extension View {
    /// Bütün ekranların ortak gövdesi: sistem başlığıyla aynı kenar boşluğu, geniş ekranda okunur satır.
    func page(maxWidth: CGFloat = 640) -> some View {
        containerRelativeFrame(.horizontal, alignment: .leading) { width, _ in
            // Ekran kurulurken genişlik kısa bir an 0 gelebilir.
            max(0, min(maxWidth, width - 2 * pageMargin(for: width)))
        }
        .frame(maxWidth: .infinity)
    }
}

enum Appearance {
    /// Sistem başlıkları ve sekmeler de uygulamanın yazısını kullansın.
    @MainActor static func apply() {
        func font(_ face: Typeface, _ size: CGFloat, _ style: UIFont.TextStyle) -> UIFont {
            let base = UIFont(name: face.respectingBoldText.rawValue, size: size) ?? .systemFont(ofSize: size, weight: .bold)
            return UIFontMetrics(forTextStyle: style).scaledFont(for: base, maximumPointSize: size * 1.5)
        }
        let ink = UIColor(Palette.ink)
        // Kaydırınca beliren çubuk beyaz değil, sayfanın zemin renginde olsun.
        let scrolled = UINavigationBarAppearance()
        scrolled.configureWithDefaultBackground()
        scrolled.backgroundColor = UIColor(Palette.paper).withAlphaComponent(0.9)
        scrolled.shadowColor = nil
        let atTop = UINavigationBarAppearance()
        atTop.configureWithTransparentBackground()
        for bar in [scrolled, atTop] {
            bar.largeTitleTextAttributes = [.font: font(.heavy, 32, .largeTitle), .foregroundColor: ink]
            bar.titleTextAttributes = [.font: font(.semibold, 17, .headline), .foregroundColor: ink]
        }
        UINavigationBar.appearance().standardAppearance = scrolled
        UINavigationBar.appearance().compactAppearance = scrolled
        UINavigationBar.appearance().scrollEdgeAppearance = atTop
        let tab = UIFont(name: Typeface.semibold.rawValue, size: 11) ?? .systemFont(ofSize: 11, weight: .semibold)
        UITabBarItem.appearance().setTitleTextAttributes([.font: tab], for: .normal)
        UITabBarItem.appearance().setTitleTextAttributes([.font: tab], for: .selected)
    }
}
