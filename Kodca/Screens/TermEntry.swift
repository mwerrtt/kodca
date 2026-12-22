import KodcaKit
import SwiftUI

/// Bir terimin sözlük maddesi.
struct TermEntry: View {
    let term: Term
    @State private var copied = false

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 8) {
                MarkedText(text: term.name, marker: term.level.marker)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("term-name")
                Text("/\(term.say)/  \(term.category.title)")
                    .font(.system(.body, design: .serif).italic())
                    .foregroundStyle(Palette.faded)
                    .accessibilityLabel("Okunuşu \(term.say). Konu: \(term.category.title)")
            }
            Text(term.short).font(.title3.weight(.semibold))
            Text(term.detail).lineSpacing(4)

            quote(title: "Yapay zeka şöyle der", text: term.ai)
            VStack(alignment: .leading, spacing: 10) {
                quote(title: "Sen şöyle yazabilirsin", text: term.prompt)
                Button(copied ? "Kopyalandı" : "Cümleyi kopyala", systemImage: copied ? "checkmark" : "doc.on.doc") {
                    UIPasteboard.general.string = term.prompt
                    copied = true
                }
                .font(.subheadline.weight(.medium))
                .frame(minHeight: 44)
                .padding(.leading, 17)
                .sensoryFeedback(.success, trigger: copied) { _, new in new }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .onChange(of: term) { copied = false }
    }

    private func quote(title: String, text: String) -> some View {
        HStack(spacing: 14) {
            Capsule().fill(term.level.marker).frame(width: 4)
            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(.subheadline).foregroundStyle(Palette.faded)
                Text(text.marking(term.name, with: term.level.marker)).lineSpacing(4)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
    }
}

struct TermSheet: View {
    let term: Term
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            TermPage(term: term)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Kapat") { dismiss() }
                    }
                }
        }
    }
}

struct TermPage: View {
    let term: Term

    var body: some View {
        ScrollView {
            TermEntry(term: term)
                .padding(24)
                .frame(maxWidth: 640)
                .frame(maxWidth: .infinity)
        }
        .background(Palette.paper)
        .foregroundStyle(Palette.ink)
        .navigationBarTitleDisplayMode(.inline)
    }
}
