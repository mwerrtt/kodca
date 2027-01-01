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
    /// Test başlarken öğrenilmiş terim sayısı; sonuçta aradaki fark söylenir.
    @State private var learnedBefore: Int?
    /// Bu test bugünün ilk testiyse seri bir gün uzadı.
    @State private var streakGrew = false
    @State private var openedTerm: Term?
    @State private var showsStreak = false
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
        .task {
            QuizSound.prepare()
            QuizSound.play(.tap)
        }
        .sheet(item: $openedTerm) { TermSheet(term: $0) }
        .sheet(isPresented: $showsStreak) { StreakSheet() }
    }

    // MARK: - Soru

    private func quiz(_ question: QuizQuestion) -> some View {
        VStack(spacing: 0) {
            VStack(spacing: 4) {
                HStack(spacing: 12) {
                    Button(action: leave) {
                        Label("Bırak", systemImage: "xmark")
                            .font(.strong)
                            .frame(minHeight: 44)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Testi bırak")
                    Spacer()
                    Text("Soru \(index + 1) / \(questions.count)").font(.kodca(.medium, 17)).foregroundStyle(Palette.faded)
                }
                ProgressBar(
                    value: Double(index + (picked == nil ? 0 : 1)) / Double(questions.count),
                    tint: Palette.ink, height: 6
                )
            }
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            .page()

            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(question.instruction).font(.copy).foregroundStyle(Palette.faded)
                        Text(prompt(of: question))
                            .font(question.kind == .meaning ? .pageTitle : .question)
                            .lineSpacing(5)
                            .dynamicTypeSize(...DynamicTypeSize.accessibility3)
                            .padding(.bottom, 14)
                        ForEach(Array(zip(["A", "B", "C", "D"], question.options)), id: \.1.id) { letter, option in
                            ChoiceRow(
                                text: question.label(for: option), mark: mark(option, in: question),
                                letter: letter, showsResult: true
                            ) {
                                guard picked == nil else { return }
                                QuizSound.play(question.isCorrect(option) ? .right : .wrong)
                                if learnedBefore == nil { learnedBefore = model.learner.learnedTotal }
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
        return option == picked ? .wrong : .dimmed
    }

    /// Boşluk doldurmada cevaptan sonra cümle tamamlanır, doğru terim yeşil görünür.
    private func prompt(of question: QuizQuestion) -> AttributedString {
        guard question.kind == .sentence, picked != nil else { return AttributedString(question.body) }
        return question.term.ai.marking(question.term.name, with: Palette.rightFill, ink: Palette.right)
    }

    private static let explanationID = "aciklama"

    /// Çok büyük yazıda açıklama alttaki sabit alana sığmaz; soruyla birlikte kaydırılır.
    private var explainsInline: Bool { typeSize.isAccessibilitySize }

    private func explanation(_ question: QuizQuestion, isRight: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(isRight ? "Doğru cevap" : "Yanlış cevap")
                .font(.question)
                .foregroundStyle(isRight ? Palette.right : Palette.wrong)
            // Sorunun kendisinde yazanı yineleme: eksik olan neyse onu söyle.
            switch question.kind {
            case .sentence: Text("\(question.term.name): \(question.term.short)").font(.strong)
            case .term: Text("Doğrusu: \(question.term.name)").font(.strong)
            case .meaning: EmptyView()
            }
            Text(question.term.detail).font(.copy).lineSpacing(3)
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
        .background {
            UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28)
                .fill(Palette.paper)
                .shadow(color: .black.opacity(0.14), radius: 20, y: -4)
                .ignoresSafeArea(edges: [.horizontal, .bottom])
        }
    }

    private func leave() {
        QuizSound.play(.tap)
        dismiss()
    }

    private func advance() {
        QuizSound.play(index + 1 < questions.count ? .tap : .finish)
        withAnimation(.snappy(duration: 0.3)) {
            picked = nil
            if index + 1 < questions.count {
                index += 1
            } else {
                streakGrew = !model.hasQuizzedToday
                promotedTo = model.finishQuiz()
                isFinished = true
            }
        }
    }

    /// Aynı ekranda yeni bir teste başlar.
    private func restart() {
        QuizSound.play(.tap)
        withAnimation(.snappy(duration: 0.3)) {
            questions = model.makeQuiz()
            index = 0
            missed = []
            promotedTo = nil
            learnedBefore = nil
            isFinished = false
        }
    }

    // MARK: - Sonuç

    private var summary: some View {
        PinnedPage {
            VStack(alignment: .leading, spacing: 12) {
                Text("Test bitti").font(.pageTitle).accessibilityAddTraits(.isHeader)
                ScoreCard(
                    right: questions.count - missed.count, wrong: missed.count,
                    newlyLearned: model.learner.learnedTotal - (learnedBefore ?? model.learner.learnedTotal),
                    promotedTo: promotedTo
                )
                VStack(alignment: .leading, spacing: 4) {
                    SectionHeader(title: streakTitle) {
                        Button { showsStreak = true } label: { LinkLabel(title: "Takvim") }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Seri takvimi")
                            .accessibilityIdentifier("quiz-streak")
                    }
                    StreakStrip(growsToToday: streakGrew)
                }
                if !missed.isEmpty {
                    SectionHeader(title: missed.count == 1 ? "Yanlış yaptığın" : "Yanlış yaptıkların")
                    ForEach(missed) { term in
                        VStack(spacing: 12) {
                            Button { openedTerm = term } label: { TermRow(term: term, showsChevron: true) }
                                .buttonStyle(.plain)
                            Divider().overlay(Palette.line)
                        }
                    }
                    Text("Bir sonraki testte yeniden sorulacak.").font(.small).foregroundStyle(Palette.faded)
                }
            }
        } footer: {
            Button("Bitir", action: leave)
                .buttonStyle(.ink)
                .accessibilityIdentifier("quiz-done")
            Button("Bir test daha çöz", action: restart).buttonStyle(.secondary)
        }
    }

    private var streakTitle: String {
        guard streakGrew else { return "\(model.streak) günlük serin sürüyor" }
        return model.streak == 1 ? "Serin başladı" : "Serin \(model.streak) gün oldu"
    }
}

/// Kaç doğru, kaç yanlış ve bunun unvana etkisi.
private struct ScoreCard: View {
    let right: Int
    let wrong: Int
    let newlyLearned: Int
    let promotedTo: Level?
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
            : AnyLayout(HStackLayout(spacing: 36))
        VStack(alignment: .leading, spacing: 8) {
            layout {
                count(right, "doğru")
                count(wrong, "yanlış")
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(right + wrong) sorudan \(right) doğru, \(wrong) yanlış")
            .accessibilityAddTraits(.isStaticText)
            .accessibilityIdentifier("quiz-score")
            if let promotedTo {
                Text("Yeni unvanın").font(.kodca(.medium, 17))
                CardTitle(text: promotedTo.title, level: promotedTo, font: .pageTitle)
                Text(promotedTo.summary).font(.copy).lineSpacing(3)
            } else {
                Text(headline).font(.lead)
                Text(model.progressLine).font(.copy)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .levelCard(model.learner.level)
    }

    private var headline: String {
        if newlyLearned > 0 { return "\(newlyLearned) kelime daha öğrendin." }
        return wrong == 0
            ? "Hepsini bildin. Başka bir gün yine bilirsen öğrenmiş sayılırsın."
            : "Bir kelimeyi farklı iki günde doğru bilince öğrenmiş sayılırsın."
    }

    private func count(_ number: Int, _ label: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text("\(number)")
                .font(.kodca(.heavy, 64, relativeTo: .largeTitle))
                .foregroundStyle(model.learner.level.cardTitle)
            Text(label).font(.lead)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.5)
    }
}
