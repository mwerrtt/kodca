import KodcaKit
import SwiftUI

/// Bir terimin sözlük maddesi.
struct TermPage: View {
    let term: Term
    @Environment(AppModel.self) private var model
    @State private var copied = false
    private let related: [Term]

    init(term: Term) {
        self.term = term
        related = Glossary.shared.related(to: term)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                header
                VStack(alignment: .leading, spacing: 12) {
                    Text(term.short).font(.lead).lineSpacing(3)
                    Text(term.detail).font(.copy).lineSpacing(5)
                }
                quote(title: "Yapay zeka şöyle der", text: term.ai)
                VStack(alignment: .leading, spacing: 8) {
                    quote(title: "Sen şöyle yazabilirsin", text: term.prompt)
                    Button {
                        UIPasteboard.general.string = term.prompt
                        withAnimation { copied = true }
                    } label: {
                        Label(copied ? "Kopyalandı" : "Cümleyi kopyala", systemImage: copied ? "checkmark" : "doc.on.doc")
                            .font(.label)
                            .contentTransition(.symbolEffect(.replace))
                            .frame(minHeight: 44)
                            .contentShape(.rect)
                    }
                    .padding(.leading, 18)
                    .sensoryFeedback(.success, trigger: copied) { _, new in new }
                }
                relatedTerms
            }
            .padding(.vertical, 20)
            .page()
        }
        .background(Palette.paper)
        .foregroundStyle(Palette.ink)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                ShareLink(item: "\(term.name): \(term.short)\n\n\(term.detail)\n\nKodca sözlüğünden") {
                    Label("Paylaş", systemImage: "square.and.arrow.up")
                }
                Button(
                    model.isSaved(term) ? "Kaydedilenlerden çıkar" : "Kaydet",
                    systemImage: model.isSaved(term) ? "bookmark.fill" : "bookmark"
                ) { model.toggleSaved(term) }
                    .accessibilityIdentifier("save-term")
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            MarkedText(text: term.name, marker: term.level.marker)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("term-name")
            if let expansion = term.expansion { Text(expansion).font(.strong) }
            Button { Speaker.say(term) } label: {
                Label("/\(term.say)/", systemImage: "speaker.wave.2.fill")
                    .font(.label)
                    .frame(minHeight: 44)
                    .contentShape(.rect)
            }
            .accessibilityLabel("Okunuşu \(term.say). Dinle")
            Text("\(term.category.title) konusunda, \(term.level.title) seviyesinde")
                .font(.small)
                .foregroundStyle(Palette.faded)
        }
    }

    private func quote(title: String, text: String) -> some View {
        HStack(spacing: 14) {
            Capsule().fill(term.level.marker).frame(width: 4)
            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(.label).foregroundStyle(Palette.faded)
                Text(text.marking(term.name, with: term.level.marker)).font(.copy).lineSpacing(5)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
    }

    private var relatedTerms: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Bunlara da bak").font(.lead).accessibilityAddTraits(.isHeader)
            ForEach(related) { other in
                NavigationLink(value: other) { TermRow(term: other).padding(.vertical, 10) }
                    .buttonStyle(.plain)
                if other != related.last { Divider().overlay(Palette.line) }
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

/// Listelerde bir terim. Öğrenilen terimin adı fosforlanır.
struct TermRow: View {
    let term: Term
    @Environment(AppModel.self) private var model

    var body: some View {
        let isLearned = model.learner.isLearned(term.id)
        VStack(alignment: .leading, spacing: 4) {
            if isLearned {
                MarkedText(text: term.name, marker: term.level.marker, font: .entry)
            } else {
                Text(term.name).font(.entry).lineLimit(1).minimumScaleFactor(0.6)
            }
            Text(term.short)
                .font(.small)
                .foregroundStyle(Palette.faded)
                .multilineTextAlignment(.leading)
        }
        .foregroundStyle(Palette.ink)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(term.name), \(term.short)")
        .accessibilityValue(isLearned ? "Öğrenildi" : "")
    }
}
