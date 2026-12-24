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
    @State private var answers: [Int: Int] = [:]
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
        answers[Survey.questions[index].id] = option
        Task {
            try? await Task.sleep(for: .milliseconds(220))
            go(to: index + 1 < Survey.questions.count ? .question(index + 1) : .result(Survey.level(for: answers)))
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
                    .font(.headword)
                    .tracking(-0.8)
                    .lineSpacing(3)
                Text("Tamam demeden önce ne dediğini anla. Kodca, kod yazarken karşına çıkan terimleri seviyene göre, günde birkaç kelimeyle öğretir.")
                    .font(.copy)
                    .lineSpacing(5)
                Text("6 kısa soru. Bilmediğin yerde “Bilmiyorum” de, sorun değil. Üyelik yok, cevapların telefonunda kalır.")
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
        let question = Survey.questions[index]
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
                Text("\(index + 1) / \(Survey.questions.count)")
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
                        ChoiceRow(text: option.text, mark: answers[question.id] == pick ? .picked : .none) {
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
                Text("Unvanın")
                    .font(.lead)
                    .foregroundStyle(Palette.faded)
                MarkedText(text: level.title, marker: level.marker, draws: true)
                    .accessibilityIdentifier("survey-result")
                Text(level.summary)
                    .font(.lead)
                    .lineSpacing(4)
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
                .padding(.top, 56)
                .padding(.bottom, 24)
                .page()
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) {
            VStack(alignment: .leading, spacing: 12) { footer }
                .padding(.vertical, 12)
                .page()
                .background(Palette.paper)
        }
    }
}

/// Anket ve testte kullanılan şık.
struct ChoiceRow: View {
    enum Mark { case none, picked, right, wrong }

    let text: String
    let mark: Mark
    var showsResult = false
    let action: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    /// Çok büyük yazıda işaret yana sığmaz, uzun kelimeleri ortadan böler; metnin altına iner.
    private var layout: AnyLayout {
        typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
    }

    private var isMarked: Bool { mark == .right || mark == .wrong }

    var body: some View {
        Button(action: action) {
            layout {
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
            .padding(18)
            .background(Palette.surface, in: .rect(cornerRadius: 16))
            .overlay {
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(tint, lineWidth: mark == .none ? 0 : 2)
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
        }
    }
}
