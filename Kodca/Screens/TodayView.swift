import KodcaKit
import SwiftUI

struct TodayView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 36) {
                    WordCard(term: model.word)
                    progress
                    if !model.savedTerms.isEmpty { saved }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 32)
                .frame(maxWidth: 640)
                .frame(maxWidth: .infinity)
            }
            .background(Palette.paper)
            .foregroundStyle(Palette.ink)
            .navigationTitle("Bugün")
            .navigationDestination(for: Term.self) { TermPage(term: $0) }
            .toolbar {
                if model.streak > 0 {
                    ToolbarItem(placement: .topBarTrailing) {
                        Text("\(model.streak) gün seri")
                            .font(.label)
                            .fixedSize()
                            .padding(.horizontal, 8)
                    }
                }
            }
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

/// Günün kelimesi: ana ekrandaki widget'ın büyük hali.
private struct WordCard: View {
    let term: Term
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            NavigationLink(value: term) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("/\(term.say)/").font(.label).opacity(0.75)
                        .accessibilityLabel("Okunuşu \(term.say)")
                    Text(term.name)
                        .font(.kodca(.heavy, 50, relativeTo: .largeTitle))
                        .tracking(-0.8)
                        .lineLimit(1)
                        .minimumScaleFactor(0.4)
                    if let expansion = term.expansion {
                        Text(expansion).font(.label).opacity(0.75)
                    }
                    Text(term.short)
                        .font(.lead)
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 14)
                    Text(term.detail)
                        .font(.copy)
                        .lineSpacing(4)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 10)
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(term.name), \(term.short) \(term.detail)")
            .accessibilityAddTraits(.isButton)
            .accessibilityIdentifier("today-word")
            .accessibilityHint("Örnek cümleleri açar")

            HStack(spacing: 10) {
                Button { Speaker.say(term) } label: { Image(systemName: "speaker.wave.2.fill") }
                    .accessibilityLabel("Okunuşunu dinle")
                Button { model.toggleSaved(term) } label: {
                    Image(systemName: model.isSaved(term) ? "bookmark.fill" : "bookmark")
                }
                .accessibilityLabel(model.isSaved(term) ? "Kaydedilenlerden çıkar" : "Kaydet")
                Spacer()
                Button { model.skipWord() } label: { Image(systemName: "arrow.forward") }
                    .accessibilityLabel("Sonraki kelime")
                    .accessibilityIdentifier("next-word")
            }
            .buttonStyle(MarkerButtonStyle())
            .padding(.top, 22)
        }
        .foregroundStyle(Palette.inkOnMarker)
        .padding(22)
        .background(term.level.marker, in: .rect(cornerRadius: 28))
        .contentTransition(.opacity)
        .animation(.snappy(duration: 0.25), value: term)
        .sensoryFeedback(.selection, trigger: term)
    }
}
