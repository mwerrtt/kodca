import KodcaKit
import SwiftUI

/// Paylaşılan görsellerde yazanlar.
struct ShareContent: Equatable, Sendable {
    let summary: RankSummary
    /// Sözlükteki bütün terimlerin sayısı.
    let total: Int
    /// Öğrenilen terimler, en yeni seviyeden başlayarak.
    let words: [Term]
    /// Sohbet tasarımındaki cümlenin terimi.
    let quote: Term?
    let streakDays: ClosedRange<Date>?
    let today: Date
}

/// Seçilebilen paylaşım tasarımları. Hepsi hikâye boyunda, 360'a 640 punto çizilir.
enum ShareStyle: String, CaseIterable, Identifiable {
    case marker, poster, chat, words, streak

    static let size = CGSize(width: 360, height: 640)
    static let margin: CGFloat = 26

    /// Kaydırma konumu seçimi bu kimlikle bulur; türü seçimle aynı olmalı.
    var id: Self { self }

    var title: String {
        switch self {
        case .marker: "Fosforlu"
        case .poster: "Afiş"
        case .chat: "Sohbet"
        case .words: "Kelimeler"
        case .streak: "Seri"
        }
    }

    /// Verisi az olana boş görünen tasarım önerilmez.
    static func available(for content: ShareContent) -> [ShareStyle] {
        allCases.filter {
            switch $0 {
            case .marker, .poster, .chat: true
            case .words: content.words.count >= 8
            case .streak: content.summary.streak >= 3
            }
        }
    }
}

struct ShareCard: View {
    let style: ShareStyle
    let content: ShareContent

    var body: some View {
        Group {
            switch style {
            case .marker: MarkerCard(summary: content.summary, total: content.total)
            case .poster: PosterCard(summary: content.summary, total: content.total)
            case .chat: ChatCard(content: content)
            case .words: WordsCard(summary: content.summary, total: content.total, words: content.words)
            case .streak: StreakCard(content: content)
            }
        }
        .frame(width: ShareStyle.size.width, height: ShareStyle.size.height)
        // Telefonun teması ve yazı boyutu ne olursa olsun görsel hep aynı çıkar.
        .environment(\.dynamicTypeSize, .large)
        .environment(\.colorScheme, .light)
    }
}

// MARK: - Tasarımlar

/// İkondaki kalem izinin üstünde unvan.
private struct MarkerCard: View {
    let summary: RankSummary
    let total: Int

    var body: some View {
        ShareLayout(ground: Palette.inkOnMarker, ink: .white, accent: summary.level.marker) {
            Text("Yazılımda unvanım").font(.kodca(.semibold, 24))
            VStack(alignment: .leading, spacing: 6) {
                ForEach(Array(summary.level.title.split(separator: " ").enumerated()), id: \.offset) { index, word in
                    Text(word)
                        .font(.kodca(.heavy, 56))
                        .tracking(-2.2)
                        .foregroundStyle(Palette.inkOnMarker)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 4)
                        .background(summary.level.marker, in: MarkerStroke())
                        .fixedSize()
                        .offset(x: index == 0 ? -6 : 0)
                }
            }
            .rotationEffect(.degrees(-3), anchor: .leading)
            .padding(.top, 20)
            Text(summary.level.place).font(.kodca(.medium, 17)).padding(.top, 20)
            Spacer()
            ShareNumbers(summary: summary, total: total, tint: summary.level.marker)
        }
    }
}

/// Unvanlar basamak basamak: geçilenler altta dolu renkte, şu anki büyük, sıradakiler üstte soluk.
private struct PosterCard: View {
    let summary: RankSummary
    let total: Int

    var body: some View {
        ShareLayout(ground: Palette.inkOnMarker, ink: .white, accent: summary.level.marker) {
            VStack(spacing: 0) {
                ForEach(Level.allCases.reversed()) { level in
                    if level == summary.level {
                        currentStep
                    } else {
                        step(level)
                    }
                }
            }
            .padding(.horizontal, -ShareStyle.margin)
        }
    }

    private var currentStep: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Unvanım").font(.kodca(.semibold, 20))
            // Satırlar ayrı: yazı tipinin satır arası bu boyda fazla açık.
            VStack(alignment: .leading, spacing: -20) {
                ForEach(summary.level.title.split(separator: " "), id: \.self) { Text($0) }
            }
            .font(.kodca(.heavy, 61))
            .tracking(-2.4)
            .fixedSize()
            .padding(.leading, -3)
            Spacer(minLength: 0)
            if summary.words > 0 {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("\(summary.words)").font(.kodca(.heavy, 44)).tracking(-1.6)
                    Text("/ \(total)").font(.kodca(.semibold, 20))
                }
                .padding(.vertical, -6)
                Text("yazılım kelimesi öğrendim").font(.kodca(.semibold, 20))
            } else {
                Text("Yazılımın dilini öğreniyorum").font(.kodca(.semibold, 20))
                Text("Hedefim \(total) kelime").font(.kodca(.medium, 17)).padding(.top, 4)
            }
        }
        .padding(.horizontal, ShareStyle.margin)
        .padding(.vertical, 20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .foregroundStyle(Palette.inkOnMarker)
        .background(summary.level.marker)
    }

    private func step(_ level: Level) -> some View {
        let isDone = level < summary.level
        return HStack {
            Text(level.title).font(.kodca(.semibold, 20)).tracking(-0.4)
            Spacer()
            if isDone { Image(systemName: "checkmark").font(.system(size: 17, weight: .bold)) }
        }
        .padding(.horizontal, ShareStyle.margin)
        .frame(height: 42)
        .foregroundStyle(isDone ? Palette.inkOnMarker : level.marker.opacity(0.7))
        .background(isDone ? level.marker : .clear)
    }
}

/// Yapay zekanın gerçekten kurduğu türden bir cümle, ona verilen cevap ve altında kimin ne kadar öğrendiği.
private struct ChatCard: View {
    let content: ShareContent

    var body: some View {
        let summary = content.summary
        ShareLayout(ground: Palette.surface, ink: Palette.inkOnMarker, accent: summary.level.marker) {
            if let quote = content.quote {
                VStack(alignment: .leading, spacing: 7) {
                    Text("Yapay zeka").font(.kodca(.medium, 15)).foregroundStyle(Palette.faded).padding(.leading, 16)
                    Text(quote.ai.marking(quote.name, with: summary.level.marker))
                        .font(.kodca(.medium, 20))
                        .lineSpacing(3)
                        .minimumScaleFactor(0.7)
                        .padding(16)
                        .background(.white, in: .rect(
                            topLeadingRadius: 24, bottomLeadingRadius: 6, bottomTrailingRadius: 24, topTrailingRadius: 24
                        ))
                        .padding(.trailing, 28)
                    Text("Ben").font(.kodca(.medium, 15)).foregroundStyle(Palette.faded)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .padding(.trailing, 16)
                    Text("Anladım, devam et.")
                        .font(.kodca(.semibold, 20))
                        .foregroundStyle(.white)
                        .padding(16)
                        .background(Palette.inkOnMarker, in: .rect(
                            topLeadingRadius: 24, bottomLeadingRadius: 24, bottomTrailingRadius: 6, topTrailingRadius: 24
                        ))
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
            }
            Spacer(minLength: 12)
            Text(summary.words > 0 ? "Yazılımın dilini\nanlıyorum" : "Yazılımın dilini\nöğreniyorum")
                .font(.kodca(.heavy, 34))
                .tracking(-1.3)
                .lineSpacing(-4)
                .fixedSize(horizontal: false, vertical: true)
            ShareFacts(facts: [
                .init("Unvanım", summary.level.title),
                .init("Öğrendiğim kelime", "\(summary.words) / \(content.total)"),
                summary.streak > 0 ? .init("Serim", "\(summary.streak) gün") : nil,
            ].compactMap(\.self))
            .padding(.top, 10)
        }
    }
}

/// Öğrenilen kelimelerin duvarı. Her kelime kendi seviyesinin renginde çizili.
private struct WordsCard: View {
    let summary: RankSummary
    let total: Int
    let words: [Term]

    var body: some View {
        ShareLayout(ground: .white, ink: Palette.inkOnMarker, accent: summary.level.marker) {
            Text("Öğrendiğim\n\(summary.words) yazılım kelimesi")
                .font(.kodca(.heavy, 29))
                .tracking(-1.1)
                .fixedSize(horizontal: false, vertical: true)
            // Kelime sayısına göre sığan en büyük yazı seçilir.
            ViewThatFits(in: .vertical) {
                ForEach([30, 26, 23, 20, 18, 16, 14.5, 13, 12], id: \.self) { size in
                    wall(words, size: size)
                }
                ForEach([80, 72, 64, 56, 48, 40], id: \.self) { count in
                    wall(sample(count), size: 12)
                }
            }
            .frame(maxHeight: .infinity, alignment: .topLeading)
            .padding(.top, 18)
            ShareFacts(facts: [.init("Unvanım", summary.level.title), .init("Sözlükteki kelime", "\(total)")])
                .padding(.top, 12)
        }
    }

    /// Hepsi sığmayınca her seviyeden kelime kalsın diye listeden eşit aralıkla seçer.
    private func sample(_ count: Int) -> [Term] {
        guard words.count > count else { return words }
        return (0..<count).map { words[$0 * words.count / count] }
    }

    private func wall(_ words: [Term], size: CGFloat) -> some View {
        FlowLayout(spacing: size * 0.38) {
            ForEach(words) { word in
                Text(word.name)
                    .font(.kodca(.semibold, size))
                    .tracking(-size * 0.02)
                    .lineLimit(1)
                    .padding(.horizontal, size * 0.38)
                    .padding(.vertical, size * 0.1)
                    .background(word.level.marker, in: .rect(cornerRadius: size * 0.22))
            }
            if words.count < self.words.count {
                Text("ve \(self.words.count - words.count) kelime daha")
                    .font(.kodca(.semibold, size))
                    .padding(.vertical, size * 0.1)
            }
        }
    }
}

/// Son haftaların üstünden geçen kesintisiz çizgi.
private struct StreakCard: View {
    let content: ShareContent

    var body: some View {
        let calendar = Calendar.turkish
        let level = content.summary.level
        ShareLayout(ground: Palette.inkOnMarker, ink: .white, accent: level.marker) {
            Text("\(content.summary.streak)")
                .font(.kodca(.heavy, 150))
                .tracking(-6)
                .lineLimit(1)
                .minimumScaleFactor(0.4)
                .foregroundStyle(level.marker)
                .padding(.vertical, -30)
                .padding(.leading, -6)
            Text("gündür her gün\nyazılım kelimesi çalışıyorum")
                .font(.kodca(.semibold, 23))
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 14)
            Spacer(minLength: 0)
            VStack(spacing: 6) {
                WeekdayNames().fixedSize(horizontal: false, vertical: true)
                ForEach(weeks(in: calendar), id: \.self) { week in
                    // Bugünün boş çemberi paylaşılan görselde eksik gibi durur; yalnızca geçen günler çizilir.
                    StreakRow(
                        days: week.map { $0 <= content.today ? $0 : nil }, run: content.streakDays,
                        today: .distantPast, tint: level.marker, height: 33
                    )
                }
            }
            .environment(\.colorScheme, .dark)
            ShareFacts(facts: [
                .init("Unvanım", level.title), .init("Öğrendiğim kelime", "\(content.summary.words) / \(content.total)"),
            ])
            .padding(.top, 14)
        }
    }

    private func weeks(in calendar: Calendar) -> [[Date]] {
        // Seri başlamadan önceki haftalar boş durur, çizilmez.
        let start = content.streakDays?.lowerBound ?? content.today
        let weeks = calendar.dateComponents([.weekOfYear], from: calendar.week(of: start)[0], to: content.today).weekOfYear ?? 0
        return (0...min(2, weeks)).reversed().compactMap { calendar.date(byAdding: .weekOfYear, value: -$0, to: content.today) }.map { calendar.week(of: $0) }
    }
}

// MARK: - Ortak parçalar

/// Hikâyelerde üstü ve altı uygulamanın düğmeleri kaplar; içerik o şeritlerin dışında kalır.
private struct ShareLayout<Content: View>: View {
    let ground: Color
    let ink: Color
    /// Kodca adının altındaki kalem izi.
    let accent: Color
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            content
            HStack(spacing: 10) {
                Text("Kodca")
                    .font(.kodca(.heavy, 19))
                    .tracking(-0.5)
                    .foregroundStyle(Palette.inkOnMarker)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 3)
                    .background(accent, in: MarkerStroke())
                Text("Türkçe yazılım sözlüğü").font(.kodca(.medium, 14))
            }
            .padding(.top, 28)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(.horizontal, ShareStyle.margin)
        .padding(.top, 76)
        .padding(.bottom, 70)
        .foregroundStyle(ink)
        .background(ground)
    }
}

/// İkondaki gibi, kenarları eğik tek bir fosforlu kalem darbesi.
private struct MarkerStroke: Shape {
    func path(in rect: CGRect) -> Path {
        let slant = rect.height * 0.12
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + slant, y: rect.minY + slant * 0.5))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - slant, y: rect.maxY - slant * 0.4))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

/// Görseli gören kişi uygulamayı bilmese de sayıların ne olduğunu okusun diye her değer adıyla yazılır.
private struct ShareFacts: View {
    struct Fact {
        let label: String
        let value: String

        init(_ label: String, _ value: String) {
            self.label = label
            self.value = value
        }
    }

    let facts: [Fact]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(facts, id: \.label) { fact in
                Rectangle().frame(height: 1).opacity(0.18)
                HStack(alignment: .firstTextBaseline) {
                    Text(fact.label).font(.kodca(.medium, 15))
                    Spacer(minLength: 8)
                    Text(fact.value).font(.kodca(.heavy, 17)).tracking(-0.3)
                }
                .lineLimit(1)
                .padding(.vertical, 5)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

private struct ShareNumbers: View {
    let summary: RankSummary
    let total: Int
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("\(summary.words)").font(.kodca(.heavy, 60)).tracking(-2.5).foregroundStyle(tint)
                    Text("/ \(total)").font(.kodca(.semibold, 24))
                }
                .padding(.vertical, -8)
                Text("yazılım kelimesi öğrendim").font(.kodca(.semibold, 20))
            }
            // Sıfır olan satır paylaşılacak bir şey söylemez.
            ShareFacts(facts: [
                summary.streak > 0 ? .init("Üst üste çalıştığım gün", "\(summary.streak)") : nil,
                summary.quizzes > 0 ? .init("Çözdüğüm test", "\(summary.quizzes)") : nil,
            ].compactMap(\.self))
        }
    }
}

private extension Level {
    /// Unvanın ne kadar yukarıda olduğu; adı ilk kez duyan için.
    var place: String {
        let order = switch self {
        case .vibecoder: "ilki"
        case .juniorVibecoder: "ikincisi"
        case .juniorDeveloper: "üçüncüsü"
        case .developer: "dördüncüsü"
        case .seniorDeveloper: "en üstü"
        }
        return "\(Level.allCases.count) unvanın \(order)"
    }
}

// MARK: - Dışa aktarma

/// Seçilen tasarımın 1080x1920 görseli. Yalnızca paylaşılınca çizilir.
struct ShareImage: Transferable {
    let style: ShareStyle
    let content: ShareContent

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { try await $0.png() }
            .suggestedFileName("Kodca unvanım.png")
    }

    @MainActor func png() throws -> Data {
        guard let data = render(scale: 3)?.pngData() else { throw CocoaError(.fileWriteUnknown) }
        return data
    }

    @MainActor func render(scale: CGFloat) -> UIImage? {
        let renderer = ImageRenderer(content: ShareCard(style: style, content: content))
        renderer.scale = scale
        renderer.isOpaque = true
        return renderer.uiImage
    }
}
