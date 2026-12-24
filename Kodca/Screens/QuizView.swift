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
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize

    init(questions: [QuizQuestion]) {
        _questions = State(initialValue: questions)
    }

    var body: some View {
        ZStack {
            Palette.paper.ignoresSafeArea()
            Group {
                if isFinished { summary } else { quiz(questions[index]) }
            }
            .transition(.step(forward: true, reduceMotion: reduceMotion))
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
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            .padding(.leading, -12)
            .page()

            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(question.instruction).font(.label).foregroundStyle(Palette.faded)
                        Group {
                            if question.kind == .meaning {
                                MarkedText(text: question.body, marker: question.term.level.marker)
                            } else {
                                Text(question.body).font(.question).lineSpacing(3)
                                    .dynamicTypeSize(...DynamicTypeSize.accessibility3)
                            }
                        }
                        .padding(.bottom, 16)
                        ForEach(question.options) { option in
                            ChoiceRow(text: question.label(for: option), mark: mark(option, in: question), showsResult: true) {
                                guard picked == nil else { return }
                                withAnimation(.snappy(duration: 0.25)) { picked = option }
                                model.answer(question, with: option)
                                if !question.isCorrect(option) { missed.append(question.term) }
                            }
                            .accessibilityIdentifier("quiz-option-\(option.id)")
                            .id(option.id)
                        }
                        if let picked, explainsInline {
                            explanation(question, isRight: question.isCorrect(picked)).padding(.top, 12).id(Self.explanationID)
                        }
                    }
                    .padding(.vertical, 20)
                    .page()
                }
                .onChange(of: picked) { _, new in
                    guard new != nil else { return }
                    // Açıklama açılınca doğru şık altında kalmasın.
                    Task {
                        try? await Task.sleep(for: .milliseconds(300))
                        withAnimation(reduceMotion ? nil : .snappy) {
                            if explainsInline {
                                proxy.scrollTo(Self.explanationID, anchor: .top)
                            } else {
                                proxy.scrollTo(question.term.id)
                            }
                        }
                    }
                }
            }
            .id(question.id)
            .transition(.step(forward: true, reduceMotion: reduceMotion))
        }
        .safeAreaInset(edge: .bottom) {
            if let picked {
                feedback(question, isRight: question.isCorrect(picked))
                    .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
            }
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

    private static let explanationID = "aciklama"

    /// Çok büyük yazıda açıklama alttaki sabit alana sığmaz; soruyla birlikte kaydırılır.
    private var explainsInline: Bool { typeSize.isAccessibilitySize }

    private func explanation(_ question: QuizQuestion, isRight: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            // Anlam sorusunda terim zaten ekranda; diğerlerinde doğru terimi yaz.
            Text(isRight ? "Doğru" : question.kind == .meaning ? "Yanlış" : "Doğrusu: \(question.term.name)")
                .font(.lead)
                .foregroundStyle(isRight ? Palette.right : Palette.wrong)
            if question.kind == .sentence { Text(question.term.short).font(.strong) }
            Text(question.term.detail).font(.small).lineSpacing(4)
        }
        // Telefon katlanıp ekran daralınca metin kısalmasın, alt satıra geçsin.
        .fixedSize(horizontal: false, vertical: true)
    }

    private func feedback(_ question: QuizQuestion, isRight: Bool) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            if !explainsInline { explanation(question, isRight: isRight) }
            Button(index + 1 < questions.count ? "Sıradaki soru" : "Sonucu gör", action: advance)
                .buttonStyle(.ink)
                .accessibilityIdentifier("quiz-next")
        }
        .padding(.top, 20)
        .padding(.bottom, 12)
        .page()
        .background(alignment: .top) {
            VStack(spacing: 0) {
                Rectangle().fill(isRight ? Palette.right : Palette.wrong).frame(height: 3)
                Palette.surface
            }
            .ignoresSafeArea(edges: [.horizontal, .bottom])
        }
    }

    private func advance() {
        withAnimation(.snappy(duration: 0.3)) {
            picked = nil
            if index + 1 < questions.count {
                index += 1
            } else {
                promotedTo = model.finishQuiz()
                isFinished = true
            }
        }
    }

    // MARK: - Sonuç

    private var summary: some View {
        PinnedPage {
            VStack(alignment: .leading, spacing: 20) {
                if let promotedTo {
                    Text("Yeni unvanın").font(.lead).foregroundStyle(Palette.faded)
                    MarkedText(text: promotedTo.title, marker: promotedTo.marker, draws: true)
                    Text(promotedTo.summary).font(.lead).lineSpacing(4)
                    Divider()
                }
                Text("\(questions.count) sorudan \(questions.count - missed.count) doğru")
                    .font(promotedTo == nil ? .pageTitle : .lead)
                    .accessibilityIdentifier("quiz-score")
                Text(missed.isEmpty
                    ? "Hepsini bildin. Kelimeler unutmaya başlayacağın zaman yeniden sorulacak."
                    : "Kaçırdıkların bir sonraki testte yeniden gelecek:")
                    .foregroundStyle(Palette.faded)
                ForEach(missed) { term in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(term.name).font(.entry)
                        Text(term.short).font(.small).foregroundStyle(Palette.faded)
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
