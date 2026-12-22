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

    init(isRetake: Bool) {
        self.isRetake = isRetake
        _step = State(initialValue: isRetake ? .question(0) : .welcome)
    }

    var body: some View {
        ZStack {
            Palette.paper.ignoresSafeArea()
            switch step {
            case .welcome: welcome
            case .question(let index): question(at: index)
            case .result(let level): result(level)
            }
        }
        .foregroundStyle(Palette.ink)
        .sensoryFeedback(.selection, trigger: step)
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
                    .tracking(-0.6)
                    .lineSpacing(3)
                Text("Tamam demeden önce ne dediğini anla. Kodca, kod yazarken karşına çıkan terimleri seviyene göre, günde birkaç kelimeyle öğretir.")
                    .font(.copy)
                    .lineSpacing(5)
            }
        } footer: {
            Text("6 kısa soru. Bilmediğin yerde “Bilmiyorum” de, sorun değil. Üyelik yok, cevapların telefonunda kalır.")
                .font(.note)
                .foregroundStyle(Palette.faded)
            Button("Seviyemi bul") { step = .question(0) }
                .buttonStyle(.ink)
        }
    }

    private func question(at index: Int) -> some View {
        let question = Survey.questions[index]
        return VStack(spacing: 0) {
            HStack {
                Button {
                    if index > 0 { step = .question(index - 1) } else if isRetake { dismiss() } else { step = .welcome }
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
                    .padding(.trailing, 12)
            }
            .padding(.horizontal, 12)

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text(question.text)
                        .font(.question)
                        .padding(.bottom, 16)
                        .accessibilityAddTraits(.isHeader)
                    ForEach(Array(question.options.enumerated()), id: \.offset) { pick, option in
                        ChoiceRow(text: option.text, mark: answers[question.id] == pick ? .picked : .none) {
                            answers[question.id] = pick
                            step = index + 1 < Survey.questions.count
                                ? .question(index + 1)
                                : .result(Survey.level(for: answers))
                        }
                        .accessibilityIdentifier("survey-option-\(pick)")
                    }
                }
                .padding(24)
                .frame(maxWidth: 600)
                .frame(maxWidth: .infinity)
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
                model.finishSurvey(level: level)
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
                .frame(maxWidth: 600, alignment: .leading)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 24)
                .padding(.top, 72)
                .padding(.bottom, 24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) {
            VStack(alignment: .leading, spacing: 12) { footer }
                .frame(maxWidth: 600, alignment: .leading)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .background(Palette.paper)
        }
    }
}

/// Anket ve testte kullanılan şık.
struct ChoiceRow: View {
    enum Mark { case none, picked, right, wrong }

    let text: String
    let mark: Mark
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text(text)
                    .font(.kodca(.medium, 17))
                    .lineSpacing(3)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if mark == .right { Image(systemName: "checkmark").fontWeight(.bold) }
                if mark == .wrong { Image(systemName: "xmark").fontWeight(.bold) }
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
