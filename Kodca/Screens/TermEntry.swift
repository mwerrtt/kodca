import KodcaKit
import SwiftUI

/// Bir terimin sözlük maddesi.
struct TermPage: View {
    let term: Term
    private let related: [Term]

    init(term: Term) {
        self.term = term
        related = Glossary.shared.related(to: term)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 16) {
                    TermCardText(term: term)
                    CardActions {
                        SpeakButton(term: term)
                        SaveButton(term: term)
                        ShareLink(item: "\(term.name): \(term.short)\n\n\(term.detail)\n\nKodca sözlüğünden") {
                            Label("Paylaş", systemImage: "square.and.arrow.up")
                        }
                    }
                }
                .levelCard(term.level)
                ExampleSection(title: "Yapay zeka şöyle der", sentence: term.ai, term: term)
                ExampleSection(title: "Sen şöyle yazabilirsin", sentence: term.prompt, term: term, copies: true)
                RelatedSection(terms: related)
                Text("\(term.category.title) konusunda, \(term.level.title) seviyesinde")
                    .font(.note)
                    .foregroundStyle(Palette.faded)
                    .padding(.top, 8)
            }
            .padding(.top, 4)
            .padding(.bottom, 24)
            .page()
        }
        .belowTopBar()
        .background(Palette.paper)
        .foregroundStyle(Palette.ink)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct SpeakButton: View {
    let term: Term

    var body: some View {
        Button { Speaker.say(term) } label: { Label("Dinle", systemImage: "speaker.wave.2.fill") }
            .accessibilityLabel("Okunuşunu dinle: \(term.say)")
    }
}

struct SaveButton: View {
    let term: Term
    @Environment(AppModel.self) private var model

    var body: some View {
        let isSaved = model.isSaved(term)
        Button { model.toggleSaved(term) } label: {
            Label(isSaved ? "Kaydedildi" : "Kaydet", systemImage: isSaved ? "bookmark.fill" : "bookmark")
        }
        .accessibilityLabel(isSaved ? "Kaydedilenlerden çıkar" : "Kaydet")
        .accessibilityIdentifier("save-term")
    }
}

/// Terimin geçtiği örnek cümle. Kullanıcının yazabileceği cümle kopyalanabilir.
private struct ExampleSection: View {
    let title: String
    let sentence: String
    let term: Term
    var copies = false

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            SectionHeader(title: title) {
                if copies { CopyButton(text: sentence) }
            }
            Text(sentence.marking(term.name, with: term.level.marker))
                .font(.copy)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Palette.surface, in: .rect(cornerRadius: 18))
        }
    }
}

private struct CopyButton: View {
    let text: String
    @State private var copied = false

    var body: some View {
        Button {
            UIPasteboard.general.string = text
            withAnimation { copied = true }
        } label: {
            Label(copied ? "Kopyalandı" : "Kopyala", systemImage: copied ? "checkmark" : "doc.on.doc")
                .font(.kodca(.semibold, 15, relativeTo: .subheadline))
                .foregroundStyle(Palette.paper)
                .contentTransition(.symbolEffect(.replace))
                .padding(.horizontal, 14)
                .frame(minHeight: 36)
                .background(Palette.ink, in: .capsule)
                // Görünen düğme ince, dokunma alanı 44 punto.
                .frame(minHeight: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(copied ? "Kopyalandı" : "Cümleyi kopyala")
        .sensoryFeedback(.success, trigger: copied) { _, new in new }
        .task(id: copied) {
            guard copied else { return }
            try? await Task.sleep(for: .seconds(2))
            withAnimation { copied = false }
        }
    }
}

private struct RelatedSection: View {
    let terms: [Term]

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            SectionHeader(title: "Bunlara da bak")
            FlowLayout {
                ForEach(terms) { term in
                    NavigationLink(value: term) {
                        Text(term.name)
                            .font(.kodca(.semibold, 16))
                            .padding(.horizontal, 16)
                            .padding(.vertical, 6)
                            .frame(minHeight: 44)
                            .overlay { RoundedRectangle(cornerRadius: 22).strokeBorder(Palette.line, lineWidth: 1.5) }
                            .contentShape(.rect(cornerRadius: 22))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

struct TermSheet: View {
    let term: Term
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            TermPage(term: term)
                .navigationDestination(for: Term.self) { TermPage(term: $0) }
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Kapat") { dismiss() }
                    }
                }
        }
    }
}

/// Listelerde bir terim. Öğrenilen terimin yanında bunu söyleyen bir etiket durur.
struct TermRow: View {
    let term: Term
    /// Aramada okunuş da görünür: "mörc" yazan, neden Merge çıktığını anlasın.
    var showsSay = false
    /// `List` oku kendi çizer; düz sayfalarda satır çizer.
    var showsChevron = false
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let isLearned = model.learner.isLearned(term.id)
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text(term.name).font(.entry).lineLimit(1).minimumScaleFactor(0.6)
                if showsSay { Text("/\(term.say)/").font(.label) }
                Text(term.short)
                    .font(.small)
                    .foregroundStyle(Palette.faded)
                    .multilineTextAlignment(.leading)
                if isLearned, typeSize.isAccessibilitySize { LearnedBadge() }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if isLearned, !typeSize.isAccessibilitySize { LearnedBadge() }
            if showsChevron {
                Image(systemName: "chevron.forward")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Palette.faded)
            }
        }
        .foregroundStyle(Palette.ink)
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(term.name), \(term.short)")
        .accessibilityValue(isLearned ? "Öğrenildi" : "")
    }
}

private struct LearnedBadge: View {
    var body: some View {
        Text("Öğrendin")
            .font(.kodca(.semibold, 13, relativeTo: .footnote))
            .foregroundStyle(Palette.right)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(Palette.rightFill, in: .capsule)
            .fixedSize()
    }
}
