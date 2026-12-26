import KodcaKit
import SwiftUI

// MARK: - Bölüm ve kart

/// Her bölümün üstünde aynı biçimde duran başlık. Sağına kısa bir bilgi ya da bağlantı gelebilir.
struct SectionHeader<Trailing: View>: View {
    let title: String
    @ViewBuilder let trailing: Trailing
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 8))
        layout {
            Text(title)
                .font(.lead)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityAddTraits(.isHeader)
            trailing
        }
        .frame(minHeight: 44)
    }
}

extension SectionHeader where Trailing == EmptyView {
    init(title: String) { self.init(title: title) { EmptyView() } }
}

extension View {
    /// Kaydırılan içerik başlık çubuğunun altına girmez. iOS 26 çubuğun rengini altından geçene göre
    /// çeviriyor; renkli kart geçerken çubuk açık temada simsiyah oluyordu.
    func belowTopBar() -> some View { padding(.top, 1) }

    /// Seviyenin renginde kart: günün kelimesi, terim sayfası, unvan ve test sonucu bunu kullanır.
    func levelCard(_ level: Level) -> some View {
        padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .foregroundStyle(Palette.inkOnCard)
            .background(level.card, in: .rect(cornerRadius: 26))
    }
}

/// Kartın büyük yazısı: terimin ya da unvanın adı.
struct CardTitle: View {
    let text: String
    let level: Level
    var font: Font = .headword

    var body: some View {
        Text(text)
            .font(font)
            .tracking(-1)
            .foregroundStyle(level.cardTitle)
            .lineLimit(1)
            .minimumScaleFactor(0.4)
    }
}

/// Terimin adı, okunuşu ve anlamı. Bugün'de de terim sayfasında da aynı görünür.
struct TermCardText: View {
    let term: Term

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            CardTitle(text: term.name, level: term.level)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("term-name")
            Text("/\(term.say)/").font(.kodca(.medium, 17))
            if let expansion = term.expansion {
                Text(expansion).font(.label).padding(.top, 4)
            }
            Text(term.short)
                .font(.lead)
                .lineSpacing(2)
                .padding(.top, 12)
            Text(term.detail)
                .font(.copy)
                .lineSpacing(3)
                .padding(.top, 6)
        }
        .fixedSize(horizontal: false, vertical: true)
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(.rect)
    }
}

/// Kartın altındaki eşit genişlikte düğmeler. Çok büyük yazıda alt alta dizilir.
struct CardActions<Content: View>: View {
    @ViewBuilder let content: Content
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 8))
            : AnyLayout(HStackLayout(spacing: 8))
        layout { content }
            .buttonStyle(CardButtonStyle())
            .labelStyle(CardButtonLabelStyle())
    }
}

/// Simge üstte, adı altta: düğmenin ne yaptığı hep yazılı.
private struct CardButtonLabelStyle: LabelStyle {
    @Environment(\.dynamicTypeSize) private var typeSize

    func makeBody(configuration: Configuration) -> some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(HStackLayout(spacing: 12))
            : AnyLayout(VStackLayout(spacing: 4))
        layout {
            configuration.icon
                .font(.kodca(.semibold, 18, relativeTo: .footnote))
                .frame(minHeight: 22)
                .contentTransition(.symbolEffect(.replace))
            configuration.title
                .font(.kodca(.semibold, 13, relativeTo: .footnote))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
    }
}

private struct CardButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(Palette.inkOnCard)
            .padding(.horizontal, 6)
            .frame(maxWidth: .infinity, minHeight: 60)
            .background(Palette.cardButton, in: .rect(cornerRadius: 18))
            .contentShape(.rect(cornerRadius: 18))
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

/// Sayıyı her zaman yanındaki cümle söyler; çubuk yalnızca göz içindir.
struct ProgressBar: View {
    let value: Double
    let tint: Color
    var track: Color = Palette.surface
    var height: CGFloat = 10
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { proxy in
            Capsule()
                .fill(tint)
                .frame(width: value > 0 ? max(height, proxy.size.width * min(value, 1)) : 0)
        }
        .frame(height: height)
        .background(track, in: .capsule)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.4), value: value)
        .accessibilityHidden(true)
    }
}

/// Sığmayan parçayı alt satıra geçirir.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let frames = frames(for: subviews, width: proposal.width ?? .infinity)
        return CGSize(width: frames.map(\.maxX).max() ?? 0, height: frames.map(\.maxY).max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (subview, frame) in zip(subviews, frames(for: subviews, width: bounds.width)) {
            subview.place(
                at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                proposal: ProposedViewSize(frame.size)
            )
        }
    }

    private func frames(for subviews: Subviews, width: CGFloat) -> [CGRect] {
        var origin = CGPoint.zero
        var rowHeight: CGFloat = 0
        return subviews.map { subview in
            let size = subview.sizeThatFits(ProposedViewSize(width: width, height: nil))
            if origin.x > 0, origin.x + size.width > width {
                origin = CGPoint(x: 0, y: origin.y + rowHeight + spacing)
                rowHeight = 0
            }
            defer {
                origin.x += size.width + spacing
                rowHeight = max(rowHeight, size.height)
            }
            return CGRect(origin: origin, size: size)
        }
    }
}

/// Ayarlar uygulamasındaki gibi: renkli kare içinde simge, yanında adı.
struct SettingLabel: View {
    let title: String
    let symbol: String
    let tint: Color

    var body: some View {
        Label {
            Text(title).foregroundStyle(Palette.ink)
        } icon: {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(tint == Palette.line ? Palette.ink : Palette.inkOnMarker)
                .frame(width: 30, height: 30)
                .background(tint, in: .rect(cornerRadius: 8))
        }
    }
}

// MARK: - Yazı ve düğme

/// Başka bir sayfayı açan küçük yazı.
struct LinkLabel: View {
    let title: String

    var body: some View {
        HStack(spacing: 4) {
            Text(title)
            Image(systemName: "chevron.forward").imageScale(.small)
        }
        .font(.kodca(.semibold, 15, relativeTo: .subheadline))
        .frame(minHeight: 44)
        .contentShape(.rect)
    }
}

extension String {
    /// Cümlenin içinde geçen terimi renkli zeminle gösterir.
    func marking(_ word: String, with marker: Color, ink: Color = Palette.inkOnMarker) -> AttributedString {
        var text = AttributedString(self)
        if let range = range(ofTerm: word), let marked = Range(range, in: text) {
            text[marked].backgroundColor = marker
            text[marked].foregroundColor = ink
        }
        return text
    }
}

/// Ekrandaki asıl iş. Her ekranda en fazla bir tane bulunur.
struct InkButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.strong)
            .foregroundStyle(Palette.paper)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, minHeight: 54)
            .padding(.horizontal, 16)
            .background(Palette.ink, in: .capsule)
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

extension ButtonStyle where Self == InkButtonStyle {
    static var ink: InkButtonStyle { InkButtonStyle() }
}

/// Asıl düğmenin altındaki ikinci seçenek.
struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.strong)
            .foregroundStyle(Palette.ink)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, minHeight: 54)
            .padding(.horizontal, 16)
            .background(Palette.surface, in: .capsule)
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

extension ButtonStyle where Self == SecondaryButtonStyle {
    static var secondary: SecondaryButtonStyle { SecondaryButtonStyle() }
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
            bar.largeTitleTextAttributes = [.font: font(.heavy, 34, .largeTitle), .foregroundColor: ink]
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
