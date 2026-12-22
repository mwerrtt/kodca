import KodcaKit
import SwiftUI

struct TodayView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 32) {
                    quiz
                    VStack(alignment: .leading, spacing: 20) {
                        TermEntry(term: model.word)
                        Button("Sonraki kelime", systemImage: "arrow.forward") { model.skipWord() }
                            .fontWeight(.semibold)
                            .frame(minHeight: 44)
                            .accessibilityIdentifier("next-word")
                    }
                }
                .padding(16)
                .frame(maxWidth: 640)
                .frame(maxWidth: .infinity)
            }
            .background(Palette.paper)
            .foregroundStyle(Palette.ink)
            .navigationTitle(model.learner.level.title)
            .toolbar {
                if model.streak > 0 {
                    ToolbarItem(placement: .topBarTrailing) {
                        Text("\(model.streak) gün seri")
                            .font(.subheadline.weight(.medium))
                            .fixedSize()
                            .padding(.horizontal, 8)
                    }
                }
            }
        }
    }

    private var quiz: some View {
        let level = model.learner.level
        let needed = model.needed(at: level)
        let learned = min(model.learned(at: level), needed)
        return VStack(alignment: .leading, spacing: 14) {
            LearnedStrip(learned: learned, needed: needed, marker: level.marker)
            Text(progressText(learned: learned, needed: needed, next: level.next))
                .font(.subheadline)
                .foregroundStyle(Palette.faded)
            Button(model.hasQuizzedToday ? "Bir test daha çöz" : "Bugünün testini çöz") { model.cover = .quiz }
                .buttonStyle(.ink)
                .accessibilityIdentifier("start-quiz")
            Text(quizNote)
                .font(.footnote)
                .foregroundStyle(Palette.faded)
        }
    }

    private func progressText(learned: Int, needed: Int, next: Level?) -> String {
        guard let next else {
            return learned >= needed
                ? "En üst unvandasın. Tekrarlar bilgini taze tutar."
                : "En üst unvandasın. Bu seviyede öğrenecek \(needed - learned) terim kaldı."
        }
        return "\(next.title) olmak için \(needed - learned) terim daha öğren"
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
}
