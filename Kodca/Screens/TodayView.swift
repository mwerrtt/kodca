import KodcaKit
import SwiftUI

struct TodayView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var isWide = false

    /// Yan çevrilmiş telefonda ve açık iPhone Duo'da kelime ile test yan yana durur.
    private var columns: AnyLayout {
        isWide && !typeSize.isAccessibilitySize
            ? AnyLayout(HStackLayout(alignment: .top, spacing: 32))
            : AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    columns {
                        WordSection(term: model.word)
                        QuizSection()
                    }
                    if !model.savedTerms.isEmpty { SavedSection(terms: model.savedTerms) }
                }
                .padding(.bottom, 32)
                .page(maxWidth: .infinity)
            }
            .onGeometryChange(for: Bool.self) { $0.size.width >= 700 } action: { isWide = $0 }
            .belowTopBar()
            .background(Palette.paper)
            .foregroundStyle(Palette.ink)
            .navigationTitle("Bugün")
            .toolbarTitleDisplayMode(.inlineLarge)
            .navigationDestination(for: Term.self) { TermPage(term: $0) }
            .toolbar { streak }
        }
    }

    /// Sayfadaki öteki bağlantılar gibi görünsün diye iOS 26'nın cam zemini kaldırılır.
    @ToolbarContentBuilder private var streak: some ToolbarContent {
        if model.streak > 0 {
            let item = ToolbarItem(placement: .topBarTrailing) {
                NavigationLink { StreakPage() } label: { LinkLabel(title: "\(model.streak) gün seri").fixedSize() }
                    .buttonStyle(.plain)
                    .foregroundStyle(Palette.ink)
                    .accessibilityIdentifier("streak")
            }
            if #available(iOS 26, *) { item.sharedBackgroundVisibility(.hidden) } else { item }
        }
    }
}

/// Günün kelimesi. Kart da "Örnek cümleler" de terimin sayfasını açar.
private struct WordSection: View {
    let term: Term
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            SectionHeader(title: "Günün kelimesi") {
                NavigationLink(value: term) { LinkLabel(title: "Örnek cümleler") }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("today-examples")
            }
            VStack(alignment: .leading, spacing: 16) {
                NavigationLink(value: term) { TermCardText(term: term) }
                    .buttonStyle(.plain)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(term.name), \(term.short) \(term.detail)")
                    .accessibilityAddTraits(.isButton)
                    .accessibilityIdentifier("today-word")
                    .accessibilityHint("Örnek cümleleri açar")
                    .id(term.id)
                    .transition(.opacity)
                CardActions {
                    SpeakButton(term: term)
                    SaveButton(term: term)
                    Button {
                        withAnimation(reduceMotion ? nil : .snappy(duration: 0.3)) { model.skipWord() }
                    } label: {
                        Label("Sonraki", systemImage: "arrow.forward")
                    }
                    .accessibilityLabel("Sonraki kelime")
                    .accessibilityIdentifier("next-word")
                }
            }
            .levelCard(term.level)
            .sensoryFeedback(.selection, trigger: term)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Bugünün testi, seriye ne yapacağı ve sıradaki unvana ne kadar kaldığı.
private struct QuizSection: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            SectionHeader(title: "Bugünün testi") {
                Text("\(QuizBuilder.defaultCount) soru").font(.label).foregroundStyle(Palette.faded)
            }
            VStack(alignment: .leading, spacing: 8) {
                NavigationLink { StreakPage() } label: { StreakStrip() }
                    .buttonStyle(.plain)
                    .accessibilityHint("Seri takvimini açar")
                    .padding(.bottom, 4)
                Button(model.hasQuizzedToday ? "Bir test daha çöz" : "Teste başla") { model.cover = .quiz }
                    .buttonStyle(.ink)
                    .accessibilityIdentifier("start-quiz")
                Text(model.progressLine)
                    .font(.label)
                    .padding(.top, 8)
                    .accessibilityIdentifier("current-level")
                ProgressBar(value: model.levelProgress, tint: model.learner.level.marker)
                Text(note)
                    .font(.note)
                    .foregroundStyle(Palette.faded)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var note: String {
        if !model.hasProgressToMake {
            return "Bugünlük yeni ilerleme yok. İstersen pekiştirmek için çöz, kelimeler yarın yeniden sorulacak."
        }
        let due = model.dueCount
        return due > 0
            ? "\(due) kelimenin tekrar zamanı geldi."
            : "Bir kelimeyi farklı iki günde doğru bilince öğrenmiş sayılırsın."
    }
}

private struct SavedSection: View {
    let terms: [Term]

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            SectionHeader(title: "Kaydettiklerin")
            ForEach(terms.prefix(5)) { term in
                VStack(spacing: 0) {
                    NavigationLink(value: term) { TermRow(term: term, showsChevron: true).padding(.vertical, 10) }
                        .buttonStyle(.plain)
                    Divider().overlay(Palette.line)
                }
            }
            if terms.count > 5 {
                Text("Hepsi Sözlük'te, Kaydettiklerim altında.")
                    .font(.note)
                    .foregroundStyle(Palette.faded)
                    .padding(.top, 8)
            }
        }
    }
}
