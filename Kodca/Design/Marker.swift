import KodcaKit
import SwiftUI

/// Elle çekilmiş fosforlu kalem izi: kenarları hafif eğik.
struct MarkerStroke: Shape {
    func path(in rect: CGRect) -> Path {
        let slant = min(rect.height * 0.12, 7)
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + slant, y: rect.minY + rect.height * 0.06))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - slant, y: rect.maxY - rect.height * 0.05))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

/// Uygulamanın imzası: üstü fosforlu kalemle çizilmiş kelime.
struct MarkedText: View {
    let text: String
    let marker: Color
    var font: Font = .system(.largeTitle, design: .monospaced, weight: .bold)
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
            .padding(.vertical, 4)
            .background {
                MarkerStroke()
                    .fill(marker)
                    .scaleEffect(x: isPlain ? 0 : 1, anchor: .leading)
            }
            .onAppear {
                guard draws, !drawn else { return }
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.55).delay(0.35)) { drawn = true }
            }
    }

    private var isPlain: Bool { draws && !drawn }
}

extension String {
    /// Cümlenin içinde geçen terimi fosforlu gösterir.
    func marking(_ word: String, with marker: Color) -> AttributedString {
        var text = AttributedString(self)
        if let range = text.range(of: word, options: .caseInsensitive) {
            text[range].backgroundColor = marker
            text[range].foregroundColor = Palette.inkOnMarker
        }
        return text
    }
}

/// Öğrenilen her terim için bir çizgi.
struct LearnedStrip: View {
    let learned: Int
    let needed: Int
    let marker: Color

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<needed, id: \.self) { index in
                Capsule()
                    .fill(index < learned ? marker : Palette.faded.opacity(0.22))
                    .frame(height: 18)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("\(needed) terimden \(min(learned, needed)) tanesi öğrenildi")
    }
}

struct InkButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Palette.paper)
            .frame(maxWidth: .infinity, minHeight: 52)
            .padding(.horizontal, 16)
            .background(Palette.ink, in: .rect(cornerRadius: 12))
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

extension ButtonStyle where Self == InkButtonStyle {
    static var ink: InkButtonStyle { InkButtonStyle() }
}
