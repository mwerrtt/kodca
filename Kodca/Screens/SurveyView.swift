import KodcaKit
import SwiftUI

struct SurveyView: View {
    private enum Step: Equatable {
        case welcome
        case question(Int)
        case result(Level)
    }

    let isRetake: Bool

    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var step: Step
    @State private var survey = Survey()
    @State private var isPickingLevel = false
    /// Unvanı testten değil, kendi seçiminden geldi.
    @State private var hasPickedLevel = false
    @State private var isForward = true
    @State private var isAdvancing = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(isRetake: Bool) {
        self.isRetake = isRetake
        _step = State(initialValue: isRetake ? .question(0) : .welcome)
    }

    var body: some View {
        ZStack {
            Palette.paper.ignoresSafeArea()
            Group {
                switch step {
                case .welcome: welcome
                case .question(let index): question(at: index).id(index)
                case .result(let level): result(level)
                }
            }
            .transition(.step(forward: isForward, reduceMotion: reduceMotion))
        }
        .foregroundStyle(Palette.ink)
        .sensoryFeedback(.selection, trigger: step)
        .sheet(isPresented: $isPickingLevel) {
            LevelPicker(current: shownLevel) { level in
                hasPickedLevel = true
                step = .result(level)
            }
        }
    }

    private var shownLevel: Level {
        if case .result(let level) = step { level } else { survey.level }
    }

    private func go(to next: Step, forward: Bool = true) {
        // Yön önce değişir ki çıkan ekran da doğru tarafa kaysın.
        isForward = forward
        Task { withAnimation(.snappy(duration: 0.3)) { step = next } }
    }

    /// Seçim bir an görünür kalır, sonra sıradaki soruya geçilir.
    private func pick(_ option: Int, at index: Int) {
        guard !isAdvancing else { return }
        isAdvancing = true
        survey.answer(option, at: index)
        Task {
            try? await Task.sleep(for: .milliseconds(220))
            go(to: index + 1 < Survey.length ? .question(index + 1) : .result(survey.level))
            isAdvancing = false
        }
    }

    private var welcome: some View {
        PinnedPage {
            VStack(alignment: .leading, spacing: 24) {
                Text("Yapay zeka sana bunu yazdı:")
                    .font(.lead)
                    .foregroundStyle(Palette.faded)
                Text("Backend hazır, commit atıp deploy edeyim mi?"
                    .marking("commit", with: Level.vibecoder.marker))
                    .font(.kodca(.heavy, 40, relativeTo: .largeTitle))
                    .tracking(-0.8)
                    .lineSpacing(3)
                Text("Tamam demeden önce ne dediğini anla. Kodca, kod yazarken karşına çıkan terimleri seviyene göre, günde birkaç kelimeyle öğretir.")
                    .font(.copy)
                    .lineSpacing(5)
                Text("\(Survey.backgroundCount) soru seni tanımak, \(Survey.knowledgeCount) soru bildiklerini görmek için. Sorular cevabına göre zorlaşır ya da kolaylaşır. Bilmediğin yerde “\(Survey.unknown)” de, sorun değil. Üyelik yok, cevapların kaydedilmez.")
                    .font(.small)
                    .lineSpacing(3)
                    .foregroundStyle(Palette.faded)
            }
        } footer: {
            Button("Seviyemi bul") { go(to: .question(0)) }
                .buttonStyle(.ink)
        }
    }

    private func question(at index: Int) -> some View {
        let question = survey.questions[index]
        let picked = survey.picks.indices.contains(index) ? survey.picks[index] : nil
        return VStack(spacing: 0) {
            HStack {
                Button {
                    if index > 0 {
                        go(to: .question(index - 1), forward: false)
                    } else if isRetake {
                        dismiss()
                    } else {
                        go(to: .welcome, forward: false)
                    }
                } label: {
                    Image(systemName: index == 0 && isRetake ? "xmark" : "chevron.left")
                        .font(.headline)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel(index == 0 && isRetake ? "Kapat" : "Geri")
                Spacer()
                Text("\(index + 1) / \(Survey.length)")
                    .font(.label)
                    .foregroundStyle(Palette.faded)
            }
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            .padding(.leading, -12)
            .page()

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text(question.text)
                        .font(.question)
                        .padding(.bottom, 16)
                        .accessibilityAddTraits(.isHeader)
                    ForEach(Array(question.options.enumerated()), id: \.offset) { pick, option in
                        ChoiceRow(text: option, mark: picked == pick ? .picked : .none) {
                            self.pick(pick, at: index)
                        }
                        .accessibilityIdentifier("survey-option-\(pick)")
                    }
                }
                .padding(.vertical, 20)
                .page()
            }
        }
    }

    private func result(_ level: Level) -> some View {
        PinnedPage {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Unvanın").font(.kodca(.medium, 17))
                    CardTitle(text: level.title, level: level)
                        .accessibilityIdentifier("survey-result")
                    Text(level.summary)
                        .font(.lead)
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 8)
                }
                .levelCard(level)
                if !hasPickedLevel {
                    Text("\(Survey.knowledgeCount) bilgi sorusundan \(survey.rightCount) doğru. Unvanın buna ve deneyimine bakarak çıktı.")
                }
                if let next = level.next {
                    Text("Sıradaki unvan \(next.title). Bu seviyenin \(model.needed(at: level)) terimini öğrenince senin.")
                        .foregroundStyle(Palette.faded)
                }
            }
        } footer: {
            Button(isRetake ? "Bu unvanla devam et" : "Kelimelere başla") {
                withAnimation(.easeInOut(duration: 0.3)) { model.finishSurvey(level: level) }
                if isRetake { dismiss() }
            }
            .buttonStyle(.ink)
            Button("Unvanımı kendim seçeyim") { isPickingLevel = true }
                .buttonStyle(.secondary)
                .accessibilityIdentifier("pick-level")
        }
    }
}

/// İçeriği kaydırılan, düğmesi altta sabit duran sayfa.
struct PinnedPage<Content: View, Footer: View>: View {
    @ViewBuilder let content: Content
    @ViewBuilder let footer: Footer

    var body: some View {
        ScrollView {
            content
                .padding(.top, 24)
                .padding(.bottom, 24)
                .page()
        }
        .scrollBounceBehavior(.basedOnSize)
        // Kayan yazı saatin altına girmesin.
        .safeAreaInset(edge: .top, spacing: 0) { Color.clear.frame(height: 0).background(Palette.paper) }
        .safeAreaInset(edge: .bottom) {
            VStack(alignment: .leading, spacing: 12) { footer }
                .padding(.vertical, 12)
                .page()
                .background(Palette.paper)
        }
    }
}

/// Seviye testinde ve günlük testte kullanılan şık.
struct ChoiceRow: View {
    enum Mark { case none, picked, right, wrong, dimmed }

    let text: String
    let mark: Mark
    /// Günlük testte şıkların başındaki harf. Seviye testinde doğru cevap gösterilmediği için harf de yok.
    var letter: String?
    var showsResult = false
    let action: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    /// Çok büyük yazıda işaret yana sığmaz, uzun kelimeleri ortadan böler; metnin altına iner.
    private var layout: AnyLayout {
        typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 12))
    }

    private var isMarked: Bool { mark == .right || mark == .wrong }

    var body: some View {
        Button(action: action) {
            layout {
                if let letter {
                    Text(letter)
                        .font(.kodca(.semibold, 16))
                        .foregroundStyle(isMarked ? Palette.paper : tint)
                        .frame(minWidth: 34, minHeight: 34)
                        .background(isMarked ? tint : Palette.paper, in: .circle)
                        .accessibilityHidden(true)
                }
                Text(text)
                    .font(.kodca(.medium, 17))
                    .lineSpacing(3)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                // Yeri baştan ayrılır: işaret gelince yazı yeniden satırlara bölünmesin.
                if typeSize.isAccessibilitySize ? isMarked : showsResult {
                    Image(systemName: mark == .wrong ? "xmark" : "checkmark")
                        .fontWeight(.bold)
                        .opacity(isMarked ? 1 : 0)
                }
            }
            .foregroundStyle(tint)
            .padding(.horizontal, letter == nil ? 18 : 14)
            .padding(.vertical, letter == nil ? 18 : 13)
            .background(fill, in: .rect(cornerRadius: 20))
            .overlay {
                RoundedRectangle(cornerRadius: 20)
                    .strokeBorder(tint, lineWidth: mark == .none || mark == .dimmed ? 0 : 2)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .dynamicTypeSize(...DynamicTypeSize.accessibility3)
        .accessibilityValue(mark == .right ? "Doğru cevap" : mark == .wrong ? "Yanlış cevap" : "")
    }

    private var tint: Color {
        switch mark {
        case .none, .picked: Palette.ink
        case .right: Palette.right
        case .wrong: Palette.wrong
        case .dimmed: Palette.faded
        }
    }

    private var fill: Color {
        switch mark {
        case .none, .picked, .dimmed: Palette.surface
        case .right: Palette.rightFill
        case .wrong: Palette.wrongFill
        }
    }
}
