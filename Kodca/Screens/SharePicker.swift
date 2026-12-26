import KodcaKit
import SwiftUI

/// Paylaşılacak görselin seçildiği sayfa: tasarımlar yana kaydırılır, ortadaki paylaşılır.
struct SharePicker: View {
    let content: ShareContent
    @Environment(\.dismiss) private var dismiss
    @State private var selection: ShareStyle? = .marker

    var body: some View {
        let style = selection ?? .marker
        NavigationStack {
            VStack(spacing: 16) {
                ShareCarousel(content: content, selection: $selection)
                ShareStyleNames(styles: ShareStyle.available(for: content), selection: $selection)
                ShareLink(
                    item: ShareImage(style: style, content: content),
                    preview: SharePreview(
                        "Kodca unvanım: \(content.summary.level.title)", image: ShareImage(style: style, content: content)
                    )
                ) {
                    Text("Bunu paylaş")
                }
                .buttonStyle(.ink)
                .frame(maxWidth: 560)
                .padding(.horizontal, 16)
                .accessibilityIdentifier("share-image")
            }
            .padding(.vertical, 12)
            .background(Palette.paper)
            .navigationTitle("Tasarımını seç")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Kapat") { dismiss() }
                }
            }
        }
        .sensoryFeedback(.selection, trigger: selection)
    }
}

private struct ShareCarousel: View {
    let content: ShareContent
    @Binding var selection: ShareStyle?

    var body: some View {
        GeometryReader { proxy in
            // Yandaki tasarımın ucu görünsün ki kaydırılabildiği anlaşılsın.
            let scale = min(proxy.size.height / ShareStyle.size.height, proxy.size.width * 0.78 / ShareStyle.size.width)
            let width = ShareStyle.size.width * scale
            let height = ShareStyle.size.height * scale
            let corner = 30 * scale
            ScrollViewReader { reader in
                ScrollView(.horizontal) {
                    HStack(spacing: 14) {
                        ForEach(ShareStyle.available(for: content)) { style in
                            Button { withAnimation(.snappy) { selection = style } } label: {
                                ShareCard(style: style, content: content)
                                    .scaleEffect(scale, anchor: .topLeading)
                                    .frame(width: width, height: height, alignment: .topLeading)
                                    .clipShape(.rect(cornerRadius: corner))
                                    .overlay { RoundedRectangle(cornerRadius: corner).strokeBorder(Palette.line) }
                            }
                            .buttonStyle(.plain)
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel("\(style.title) tasarımı")
                            .accessibilityAddTraits(selection == style ? [.isButton, .isSelected] : .isButton)
                            .accessibilityIdentifier("share-card-\(style.rawValue)")
                        }
                    }
                    .scrollTargetLayout()
                    .frame(height: proxy.size.height)
                }
                .contentMargins(.horizontal, max(0, (proxy.size.width - width) / 2), for: .scrollContent)
                .scrollTargetBehavior(.viewAligned)
                .scrollPosition(id: $selection, anchor: .center)
                .scrollIndicators(.hidden)
                // Telefon yan çevrilince kartların boyu değişir; seçili kart yeniden ortaya alınmazsa
                // görünen tasarımla paylaşılan ayrı olur.
                .onChange(of: proxy.size) {
                    guard let style = selection else { return }
                    Task { reader.scrollTo(style, anchor: .center) }
                }
            }
        }
    }
}

private struct ShareStyleNames: View {
    let styles: [ShareStyle]
    @Binding var selection: ShareStyle?

    var body: some View {
        ScrollViewReader { reader in
            ScrollView(.horizontal) {
                HStack(spacing: 2) {
                    ForEach(styles) { style in
                        let isSelected = selection == style
                        Button { withAnimation(.snappy) { selection = style } } label: {
                            Text(style.title)
                                .font(.strong)
                                .foregroundStyle(isSelected ? Palette.ink : Palette.faded)
                                .padding(.horizontal, 11)
                                .frame(minHeight: 44)
                                .background(isSelected ? Palette.surface : .clear, in: .capsule)
                                .contentShape(.capsule)
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                        .accessibilityIdentifier("share-name-\(style.rawValue)")
                    }
                }
            }
            .contentMargins(.horizontal, 16, for: .scrollContent)
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
            .onChange(of: selection) { _, style in
                guard let style else { return }
                withAnimation(.snappy) { reader.scrollTo(style, anchor: .center) }
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .fixedSize(horizontal: false, vertical: true)
    }
}
