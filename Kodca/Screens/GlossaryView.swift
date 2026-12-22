import KodcaKit
import SwiftUI

struct GlossaryView: View {
    @Environment(AppModel.self) private var model
    @State private var query = ""
    @State private var level: Level?

    var body: some View {
        let results = model.glossary.search(query, level: level)
        NavigationStack {
            List(results) { term in
                NavigationLink(value: term) { row(term) }
                    .listRowBackground(Palette.surface)
            }
            .scrollContentBackground(.hidden)
            .background(Palette.paper)
            .overlay {
                if results.isEmpty {
                    ContentUnavailableView {
                        Text("“\(query)” sözlükte yok")
                    } description: {
                        Text(level == nil
                            ? "Daha kısa yazmayı dene ya da terimin okunuşuyla ara."
                            : "Yalnızca \(level!.title) terimlerinde aradın. Bütün seviyelere bakabilirsin.")
                    } actions: {
                        if level != nil { Button("Bütün seviyelerde ara") { level = nil } }
                    }
                }
            }
            .navigationTitle("Sözlük")
            .navigationDestination(for: Term.self) { TermPage(term: $0) }
            .searchable(
                text: $query,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: "Terim ara: deploy, API, token"
            )
            .autocorrectionDisabled()
            .textInputAutocapitalization(.never)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Picker("Seviye", selection: $level) {
                            Text("Bütün seviyeler").tag(Level?.none)
                            ForEach(Level.allCases) { Text($0.title).tag(Level?.some($0)) }
                        }
                    } label: {
                        Label("Seviye seç", systemImage: level == nil
                            ? "line.3.horizontal.decrease"
                            : "line.3.horizontal.decrease.circle.fill")
                    }
                }
            }
        }
    }

    private func row(_ term: Term) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                MarkedText(
                    text: term.name, marker: term.level.marker,
                    font: .system(.callout, design: .monospaced, weight: .bold)
                )
                Spacer()
                if model.learner.isLearned(term.id) {
                    Image(systemName: "checkmark")
                        .fontWeight(.bold)
                        .foregroundStyle(Palette.right)
                        .accessibilityLabel("Öğrenildi")
                }
            }
            Text(term.short)
                .font(.subheadline)
                .foregroundStyle(Palette.ink)
        }
        .padding(.vertical, 4)
    }
}
