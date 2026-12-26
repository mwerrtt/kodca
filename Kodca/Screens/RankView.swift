import KodcaKit
import SwiftUI

/// Unvan kartında ve paylaşılan görsellerde yazan sayılar.
struct RankSummary: Equatable, Sendable {
    let level: Level
    let words: Int
    let streak: Int
    let quizzes: Int
    let bestTopic: String?
}

/// Profil'in başındaki unvan kartı.
struct RankCard: View {
    let summary: RankSummary
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let level = summary.level
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 28))
        VStack(alignment: .leading, spacing: 0) {
            // "Junior Vibecoder" iki satıra bölünür ki büyük kalsın. Satırlar ayrı: yazı tipinin arası fazla açık.
            VStack(alignment: .leading, spacing: -12) {
                ForEach(level.title.split(separator: " "), id: \.self) { word in
                    Text(word).lineLimit(1).minimumScaleFactor(0.5)
                }
            }
            .font(.headword)
            .tracking(-1.5)
            .foregroundStyle(level.cardTitle)
            .dynamicTypeSize(...DynamicTypeSize.accessibility2)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Unvanın \(level.title)")
            layout {
                RankNumber(value: summary.words, label: "kelime", level: level)
                RankNumber(value: summary.streak, label: "gün seri", level: level)
                RankNumber(value: summary.quizzes, label: "test", level: level)
            }
            .padding(.top, 20)
            Rectangle().fill(Palette.cardButton).frame(height: 1.5).padding(.vertical, 14)
            HStack(alignment: .firstTextBaseline) {
                if let topic = summary.bestTopic {
                    Text("En iyi konu: \(topic)").font(.label)
                }
                Spacer(minLength: 12)
                Text("Kodca").font(.kodca(.heavy, 15, relativeTo: .subheadline))
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .levelCard(level)
        .accessibilityElement(children: .combine)
    }
}

private struct RankNumber: View {
    let value: Int
    let label: String
    let level: Level

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("\(value)")
                .font(.kodca(.heavy, 32, relativeTo: .title))
                .tracking(-0.8)
                .foregroundStyle(level.cardTitle)
            Text(label).font(.label)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
    }
}

/// Dört unvan yukarıdan aşağı: geçilenler dolu, şu anki öğrenildikçe dolar.
struct RankPath: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(Level.allCases) { level in
                RankStep(
                    level: level, current: model.learner.level, status: status(of: level),
                    progress: level == model.learner.level ? model.levelProgress : level < model.learner.level ? 1 : 0
                )
            }
        }
    }

    private func status(of level: Level) -> String {
        let current = model.learner.level
        if level == current { return model.progressLine }
        if level < current {
            let learned = model.learned(at: level)
            return learned > 0 ? "\(learned) kelime öğrendin" : "Bu seviyeyi geçtin"
        }
        return level.next == nil ? "En üst unvan" : "Bir seviye \(level == current.next ? "sonra" : "daha sonra")"
    }
}

private struct RankStep: View {
    let level: Level
    let current: Level
    let status: String
    let progress: Double
    @ScaledMetric(relativeTo: .body) private var height = 60

    private var isCurrent: Bool { level == current }

    var body: some View {
        HStack(spacing: 16) {
            RankRail(progress: progress, tint: level.marker, isDone: level < current)
            VStack(alignment: .leading, spacing: 2) {
                if isCurrent { Text("Şu an buradasın").font(.label).foregroundStyle(Palette.faded) }
                Text(level.title).font(isCurrent ? .question : .entry)
                Text(status).font(isCurrent ? .copy : .small).foregroundStyle(isCurrent ? Palette.ink : Palette.faded)
            }
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, minHeight: isCurrent ? height * 2 : height, alignment: .leading)
        }
        .fixedSize(horizontal: false, vertical: true)
        .foregroundStyle(Palette.ink)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("rank-\(level.rawValue)")
    }
}

private struct RankRail: View {
    let progress: Double
    let tint: Color
    let isDone: Bool

    var body: some View {
        GeometryReader { proxy in
            tint.frame(height: proxy.size.height * progress)
        }
        .frame(width: 48)
        .background(Palette.surface)
        .overlay {
            if isDone { Image(systemName: "checkmark").font(.headline).foregroundStyle(Palette.inkOnMarker) }
        }
        .clipShape(.rect(cornerRadius: 16))
        .accessibilityHidden(true)
    }
}
