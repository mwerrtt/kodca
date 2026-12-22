import KodcaKit
import SwiftUI

struct QuizView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    @State private var questions: [QuizQuestion]
    @State private var index = 0
    @State private var picked: Term?
    @State private var missed: [Term] = []
    @State private var isFinished = false
    @State private var promotedTo: Level?

    init(questions: [QuizQuestion]) {
        _questions = State(initialValue: questions)
    }

    var body: some View {
        ZStack {
            Palette.paper.ignoresSafeArea()
            if isFinished { summary } else { quiz(questions[index]) }
        }
        .foregroundStyle(Palette.ink)
    }

    // MARK: - Soru

    private func quiz(_ question: QuizQuestion) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Button { dismiss() } label: {
                    Image(systemName: "xmark").font(.headline).frame(width: 44, height: 44)
                }
                .accessibilityLabel("Testi bırak")
                ProgressView(value: Double(index + (picked == nil ? 0 : 1)), total: Double(questions.count))
                    .tint(Palette.ink)
                    .accessibilityLabel("Soru \(index + 1) / \(questions.count)")
            }
            .padding(.leading, 12)
            .padding(.trailing, 24)

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text(question.instruction).foregroundStyle(Palette.faded)
                    Group {
                        if question.kind == .meaning {
                            MarkedText(text: question.body, marker: question.term.level.marker)
                        } else {
                            Text(question.body).font(.title2.bold())
                        }
                    }
                    .padding(.bottom, 16)
                    ForEach(question.options) { option in
                        ChoiceRow(text: question.label(for: option), mark: mark(option, in: question)) {
                            guard picked == nil else { return }
                            picked = option
                            model.answer(question, with: option)
                            if !question.isCorrect(option) { missed.append(question.term) }
                        }
                        .accessibilityIdentifier("quiz-option-\(option.id)")
                    }
                }
                .padding(24)
                .frame(maxWidth: 600, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .id(question.id)
        }
        .safeAreaInset(edge: .bottom) {
            if let picked { feedback(question, isRight: question.isCorrect(picked)) }
        }
        .sensoryFeedback(trigger: picked) { _, new in
            new.map { question.isCorrect($0) ? .success : .error }
        }
    }

    private func mark(_ option: Term, in question: QuizQuestion) -> ChoiceRow.Mark {
        guard let picked else { return .none }
        if question.isCorrect(option) { return .right }
        return option == picked ? .wrong : .none
    }

    private func feedback(_ question: QuizQuestion, isRight: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            // Anlam sorusunda terim zaten ekranda; diğerlerinde doğru terimi yaz.
            Text(isRight ? "Doğru" : question.kind == .meaning ? "Yanlış" : "Doğrusu: \(question.term.name)")
                .font(.headline)
                .foregroundStyle(isRight ? Palette.right : Palette.wrong)
            if question.kind == .sentence { Text(question.term.short).fontWeight(.medium) }
            Text(question.term.detail).font(.subheadline).lineSpacing(3)
            Button(index + 1 < questions.count ? "Sıradaki soru" : "Sonucu gör", action: advance)
                .buttonStyle(.ink)
                .padding(.top, 8)
                .accessibilityIdentifier("quiz-next")
        }
        .frame(maxWidth: 600, alignment: .leading)
        .frame(maxWidth: .infinity)
        .padding(24)
        .background(alignment: .top) {
            Palette.surface.ignoresSafeArea()
                .overlay(alignment: .top) {
                    Rectangle().fill(isRight ? Palette.right : Palette.wrong).frame(height: 3)
                }
        }
    }

    private func advance() {
        picked = nil
        if index + 1 < questions.count {
            index += 1
        } else {
            promotedTo = model.finishQuiz()
            isFinished = true
        }
    }

    // MARK: - Sonuç

    private var summary: some View {
        PinnedPage {
            VStack(alignment: .leading, spacing: 20) {
                if let promotedTo {
                    Text("Yeni unvanın").font(.title3).foregroundStyle(Palette.faded)
                    MarkedText(text: promotedTo.title, marker: promotedTo.marker, draws: true)
                    Text(promotedTo.summary).font(.title3).lineSpacing(4)
                    Divider()
                }
                Text("\(questions.count) sorudan \(questions.count - missed.count) doğru")
                    .font(promotedTo == nil ? .largeTitle.bold() : .headline)
                    .accessibilityIdentifier("quiz-score")
                Text(missed.isEmpty
                    ? "Hepsini bildin. Kelimeler unutmaya başlayacağın zaman yeniden sorulacak."
                    : "Kaçırdıkların bir sonraki testte yeniden gelecek:")
                    .foregroundStyle(Palette.faded)
                ForEach(missed) { term in
                    VStack(alignment: .leading, spacing: 6) {
                        MarkedText(
                            text: term.name, marker: term.level.marker,
                            font: .system(.body, design: .monospaced, weight: .bold)
                        )
                        Text(term.short)
                    }
                    .padding(.top, 4)
                }
            }
        } footer: {
            Button("Bitir") { dismiss() }
                .buttonStyle(.ink)
                .accessibilityIdentifier("quiz-done")
        }
    }
}
