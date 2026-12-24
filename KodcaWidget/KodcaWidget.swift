import AppIntents
import KodcaKit
import SwiftUI
import WidgetKit

@main
struct KodcaWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "KodcaWord", provider: WordProvider()) { entry in
            WordWidgetView(term: entry.term)
        }
        .configurationDisplayName("Günün terimi")
        .description("Seviyene göre, günde birkaç kez değişen bir yazılım terimi.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular, .accessoryInline])
        // Kenar boşluğunu görünüm verir; küçük boyda sistemin boşluğu metne yer bırakmıyor.
        .contentMarginsDisabled()
    }
}

/// Widget'taki düğme: uygulamayı açmadan sonraki kelimeye geçer.
struct NextWordIntent: AppIntent {
    static let title: LocalizedStringResource = "Sonraki kelime"
    static let isDiscoverable = false

    func perform() async throws -> some IntentResult {
        LearnerStore(.widget).skipWord()
        return .result()
    }
}

struct WordEntry: TimelineEntry {
    let date: Date
    let term: Term
}

struct WordProvider: TimelineProvider {
    func placeholder(in context: Context) -> WordEntry {
        WordEntry(date: .now, term: Glossary.shared.term("commit") ?? Glossary.shared.terms[0])
    }

    func getSnapshot(in context: Context, completion: @escaping (WordEntry) -> Void) {
        completion(WordEntry(date: .now, term: LearnerStore(.widget).currentWord()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WordEntry>) -> Void) {
        let store = LearnerStore(.widget)
        let entries = WordPicker.slotStarts(from: .now, count: 7).map {
            WordEntry(date: $0, term: store.currentWord(at: $0))
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

struct WordWidgetView: View {
    let term: Term
    @Environment(\.widgetFamily) private var family

    var body: some View {
        content
            .widgetURL(term.deepLink)
            .containerBackground(term.level.marker, for: .widget)
    }

    @ViewBuilder private var content: some View {
        switch family {
        case .accessoryInline:
            Text("\(term.name): \(term.short)")
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 1) {
                Text(term.name)
                    .font(.kodca(.heavy, 17, relativeTo: .headline))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .widgetAccentable()
                Text(term.short).font(.kodca(.medium, 13, relativeTo: .caption)).lineLimit(3).minimumScaleFactor(0.75)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        case .systemSmall:
            VStack(alignment: .leading, spacing: 3) {
                if term.name.count > 15, term.name.contains(" ") {
                    // "Infrastructure as Code" tek satırda okunmayacak kadar küçülürdü.
                    Text(term.name).font(.kodca(.heavy, 16, relativeTo: .headline)).lineLimit(2).layoutPriority(2).widgetAccentable()
                } else {
                    headword(size: 24).layoutPriority(2)
                }
                HStack {
                    pronunciation
                    Spacer(minLength: 0)
                    nextButton
                }
                // Anlam asla kesilmemeli: yer kalmazsa yazı küçülür.
                Text(term.short)
                    .font(.kodca(.semibold, 14, relativeTo: .footnote))
                    .minimumScaleFactor(0.65)
                    .layoutPriority(1)
                Spacer(minLength: 0)
            }
            .foregroundStyle(Palette.inkOnMarker)
            .padding(12)
        default:
            VStack(alignment: .leading, spacing: family == .systemLarge ? 12 : 4) {
                HStack {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        headword(size: family == .systemLarge ? 38 : 26).layoutPriority(1)
                        pronunciation
                    }
                    Spacer(minLength: 8)
                    nextButton
                }
                Text(term.short)
                    .font(.kodca(.semibold, family == .systemLarge ? 21 : 16, relativeTo: .subheadline))
                    .minimumScaleFactor(0.75)
                    .layoutPriority(2)
                if family == .systemLarge {
                    Text(term.detail).font(.kodca(.regular, 17)).lineSpacing(3).minimumScaleFactor(0.75).layoutPriority(1)
                }
                Spacer(minLength: 0)
                Text("“\(term.ai)”")
                    .font(.kodca(.regular, family == .systemLarge ? 16 : 14, relativeTo: .footnote))
                    .minimumScaleFactor(0.75)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .foregroundStyle(Palette.inkOnMarker)
            .padding(family == .systemLarge ? 16 : 14)
        }
    }

    private func headword(size: CGFloat) -> some View {
        Text(term.name)
            .font(.kodca(.heavy, size, relativeTo: .title))
            .tracking(-0.4)
            .lineLimit(1)
            .minimumScaleFactor(0.45)
            .widgetAccentable()
    }

    private var pronunciation: some View {
        Text("/\(term.say)/")
            .font(.kodca(.medium, 13, relativeTo: .caption))
            .opacity(0.75)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
    }

    private var nextButton: some View {
        Button(intent: NextWordIntent()) {
            Image(systemName: "arrow.forward")
                .font(.footnote.bold())
                .frame(width: 30, height: 30)
                .background(Palette.inkOnMarker.opacity(0.12), in: .circle)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Sonraki kelime")
    }
}

#Preview(as: .systemMedium) {
    KodcaWidget()
} timeline: {
    WordEntry(date: .now, term: Glossary.shared.term("commit")!)
    WordEntry(date: .now, term: Glossary.shared.term("merge-conflict")!)
    WordEntry(date: .now, term: Glossary.shared.term("eventual-consistency")!)
}
