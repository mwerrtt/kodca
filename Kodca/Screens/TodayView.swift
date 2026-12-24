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
            : AnyLayout(VStackLayout(alignment: .leading, spacing: 32))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 32) {
                    columns {
                        WordCard(term: model.word).frame(maxWidth: .infinity)
                        progress.frame(maxWidth: .infinity, alignment: .leading)
                    }
                    if !model.savedTerms.isEmpty { saved }
                }
                .padding(.top, 8)
                .padding(.bottom, 32)
                .page(maxWidth: .infinity)
            }
            .onGeometryChange(for: Bool.self) { $0.size.width >= 700 } action: { isWide = $0 }
            .background(Palette.paper)
            .foregroundStyle(Palette.ink)
            .navigationTitle("Bugün")
            .navigationDestination(for: Term.self) { TermPage(term: $0) }
            .toolbar { streak }
        }
    }

    /// Dokunulmayan bir bilgi; iOS 26'nın cam düğme zemini kaldırılır ki düğme sanılmasın.
    @ToolbarContentBuilder private var streak: some ToolbarContent {
        if model.streak > 0 {
            let item = ToolbarItem(placement: .topBarTrailing) {
                Text("\(model.streak) gün seri").font(.label).foregroundStyle(Palette.faded).fixedSize()
            }
            if #available(iOS 26, *) { item.sharedBackgroundVisibility(.hidden) } else { item }
        }
    }

    // MARK: - Unvan ve test

    private var progress: some View {
        let level = model.learner.level
        let needed = model.needed(at: level)
        let learned = min(model.learned(at: level), needed)
        return VStack(alignment: .leading, spacing: 14) {
            Text(level.next == nil ? "En üst unvandasın" : "Şu an \(level.title) unvanındasın. Sıradaki:")
                .font(.label)
                .foregroundStyle(Palette.faded)
                .accessibilityIdentifier("current-level")
            LevelProgress(level: level.next ?? level, marker: level.marker, learned: learned, needed: needed)
            Text(progressText(learned: learned, needed: needed, hasNext: level.next != nil))
                .font(.small)
                .foregroundStyle(Palette.faded)
            Button(model.hasQuizzedToday ? "Bir test daha çöz" : "Bugünün testini çöz") { model.cover = .quiz }
                .buttonStyle(.ink)
                .padding(.top, 6)
                .accessibilityIdentifier("start-quiz")
            Text(quizNote)
                .font(.note)
                .foregroundStyle(Palette.faded)
        }
    }

    private func progressText(learned: Int, needed: Int, hasNext: Bool) -> String {
        if learned >= needed { return "Tekrarlar bilgini taze tutar." }
        return hasNext
            ? "Adı tamamen boyanınca senin: \(needed) terimden \(learned) tanesini öğrendin."
            : "Bu seviyede \(needed) terimden \(learned) tanesini öğrendin."
    }

    private var quizNote: String {
        if !model.hasProgressToMake {
            return "Bugünlük yeni ilerleme yok. İstersen pekiştirmek için çöz, kelimeler yarın yeniden sorulacak."
        }
        let due = model.dueCount
        return due > 0
            ? "8 soru. \(due) kelimenin tekrar zamanı geldi."
            : "8 soru. Bir kelimeyi farklı iki günde doğru bilince öğrenmiş sayılırsın."
    }

    // MARK: - Kaydedilenler

    private var saved: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Kaydettiklerin").font(.lead).accessibilityAddTraits(.isHeader)
            ForEach(model.savedTerms.prefix(5)) { term in
                NavigationLink(value: term) { TermRow(term: term).padding(.vertical, 10) }
                    .buttonStyle(.plain)
                Divider().overlay(Palette.line)
            }
            if model.savedTerms.count > 5 {
                Text("Hepsi Sözlük'te, Kaydettiklerim altında.")
                    .font(.note)
                    .foregroundStyle(Palette.faded)
                    .padding(.top, 8)
            }
        }
    }
}

/// Günün kelimesi. Terim burada da sözlük sayfasındaki gibi görünür: kâğıt üstünde fosforlu kelime.
private struct WordCard: View {
    let term: Term
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            NavigationLink(value: term) { entry }
                .buttonStyle(.plain)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(term.name), \(term.short) \(term.detail)")
                .accessibilityAddTraits(.isButton)
                .accessibilityIdentifier("today-word")
                .accessibilityHint("Örnek cümleleri açar")
                .id(term.id)
                .transition(.opacity)
            actions
        }
        .padding(20)
        .background(Palette.surface, in: .rect(cornerRadius: 24))
        .clipShape(.rect(cornerRadius: 24))
        .sensoryFeedback(.selection, trigger: term)
    }

    private var entry: some View {
        VStack(alignment: .leading, spacing: 0) {
            MarkedText(text: term.name, marker: term.level.marker, draws: true)
            Text(term.expansion ?? "/\(term.say)/")
                .font(.label)
                .foregroundStyle(Palette.faded)
                .padding(.top, 8)
            Text(term.short)
                .font(.lead)
                .lineSpacing(3)
                .padding(.top, 16)
            Text(term.detail)
                .font(.copy)
                .lineSpacing(5)
                .padding(.top, 8)
        }
        .fixedSize(horizontal: false, vertical: true)
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(.rect)
    }

    private var actions: some View {
        HStack(spacing: 8) {
            Button { Speaker.say(term) } label: { Image(systemName: "speaker.wave.2.fill") }
                .accessibilityLabel("Okunuşunu dinle")
            Button { model.toggleSaved(term) } label: {
                Image(systemName: model.isSaved(term) ? "bookmark.fill" : "bookmark")
                    .contentTransition(.symbolEffect(.replace))
            }
            .accessibilityLabel(model.isSaved(term) ? "Kaydedilenlerden çıkar" : "Kaydet")
            Spacer(minLength: 0)
            Button {
                withAnimation(reduceMotion ? nil : .snappy(duration: 0.3)) { model.skipWord() }
            } label: {
                HStack(spacing: 6) {
                    if !typeSize.isAccessibilitySize { Text("Sonraki").fixedSize() }
                    Image(systemName: "arrow.forward")
                }
            }
            .accessibilityLabel("Sonraki kelime")
            .accessibilityIdentifier("next-word")
        }
        .buttonStyle(QuietButtonStyle())
    }
}
