import KodcaKit
import SwiftUI

struct GlossaryView: View {
    private enum Scope: String, CaseIterable, Identifiable {
        case all = "Hepsi", topics = "Konular", saved = "Kaydettiklerim"
        var id: Self { self }
    }

    private struct Letter: Identifiable {
        let id: String
        let terms: [Term]
    }

    @Environment(AppModel.self) private var model
    @State private var query = ""
    @State private var scope = Scope.all
    @State private var level: Level?

    private var isSearching: Bool { !query.trimmingCharacters(in: .whitespaces).isEmpty }

    /// Konu listesindeyken de arama bütün sözlükte yapılır.
    private var results: [Term] {
        let found = model.glossary.search(query, level: level)
        guard scope == .saved else { return found }
        return isSearching ? found.filter(model.isSaved) : model.savedTerms.filter(found.contains)
    }

    var body: some View {
        let results = results
        NavigationStack {
            list(results)
                .overlay { if results.isEmpty { empty } }
                // Seçenekler listenin üstüne sabitlenir; kaydırılan asıl alan liste olunca başlık doğru küçülür.
                .safeAreaInset(edge: .top, spacing: 0) { scopes }
                .background(Palette.paper)
                .navigationTitle("Sözlük")
                .toolbarTitleDisplayMode(.inlineLarge)
                .navigationDestination(for: Term.self) { TermPage(term: $0) }
                .navigationDestination(for: KodcaKit.Category.self) { TopicPage(category: $0, level: level) }
                .searchable(
                    text: $query,
                    placement: .navigationBarDrawer(displayMode: .always),
                    prompt: "\(model.glossary.terms.count) terimde ara"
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
                            Text(level?.title ?? "Seviye").font(.label)
                        }
                        .accessibilityLabel("Seviye seç")
                        .accessibilityValue(level?.title ?? "Bütün seviyeler")
                    }
                }
        }
    }

    private var scopes: some View {
        Picker("Göster", selection: $scope) {
            ForEach(Scope.allCases) { Text($0.rawValue).tag($0) }
        }
        .pickerStyle(.segmented)
        .controlSize(.large)
        .padding(.vertical, 8)
        .page()
        // Zemin yukarı taşarsa gezinme çubuğundaki başlığı örter.
        .background(Palette.paper, ignoresSafeAreaEdges: .horizontal)
    }

    private func list(_ results: [Term]) -> some View {
        List {
            // Aramada sıra yakınlığa göredir, harf başlığı yanıltır.
            if isSearching {
                rows(results)
                if !results.isEmpty, results.count < 4 {
                    Text("Nasıl yazıldığını bilmiyorsan duyduğun gibi yaz.")
                        .font(.small)
                        .foregroundStyle(Palette.faded)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }
            } else if scope == .all {
                ForEach(letters(results)) { letter in
                    Section {
                        rows(letter.terms)
                    } header: {
                        Text(letter.id).font(.label).foregroundStyle(Palette.faded)
                    }
                }
            } else if scope == .topics {
                TopicRows(level: level)
            } else {
                rows(results)
            }
        }
        .listStyle(.plain)
        .listSectionSpacing(.compact)
        .scrollContentBackground(.hidden)
        .scrollDismissesKeyboard(.immediately)
        // Süzgeç değişince liste en baştan başlasın.
        .id("\(scope)-\(level?.rawValue ?? -1)")
    }

    private func rows(_ terms: [Term]) -> some View {
        ForEach(terms) { term in
            NavigationLink(value: term) { TermRow(term: term, showsSay: isSearching).padding(.vertical, 4) }
                .listRowBackground(Color.clear)
                .listRowSeparatorTint(Palette.line)
        }
    }

    private func letters(_ terms: [Term]) -> [Letter] {
        Dictionary(grouping: terms) { term in
            let first = term.name.sortKey.prefix(1).uppercased(with: Locale(identifier: "en_US"))
            return first.first?.isNumber == true ? "0-9" : first
        }
            .map { Letter(id: $0.key, terms: $0.value) }
            .sorted { $0.id < $1.id }
    }

    // MARK: - Sonuç yok

    private var empty: some View {
        ContentUnavailableView {
            Text(emptyTitle).font(.lead)
        } description: {
            Text(emptyHint).font(.small)
        } actions: {
            if isFiltered, isSearching {
                Button("Bütün sözlükte ara") { scope = .all; level = nil }.font(.strong)
            } else if scope != .saved, let suggestion {
                Link("Bu terimi öner", destination: suggestion).font(.strong)
            }
        }
    }

    private var isFiltered: Bool { scope == .saved || level != nil }

    private var emptyTitle: String {
        scope == .saved && !isSearching ? "Henüz terim kaydetmedin" : "“\(query)” bulunamadı"
    }

    private var emptyHint: String {
        if scope == .saved, !isSearching { return "Bir terimi açıp Kaydet'e dokun, burada dursun." }
        return isFiltered
            ? "Yalnızca kaydettiklerinde ya da seçtiğin seviyede arandı."
            : "Duyduğun gibi ya da Türkçe karşılığıyla yazmayı dene. Gerçekten yoksa ekleyelim."
    }

    /// GitHub'da başlığı hazır bir kayıt açar; göndermek kullanıcıya kalır.
    private var suggestion: URL? {
        var link = URLComponents(string: "https://github.com/mwerrtt/kodca/issues/new")
        link?.queryItems = [URLQueryItem(name: "title", value: "Terim önerisi: \(query)")]
        return link?.url
    }
}

/// Konular ve her birinde kaç terim olduğu.
private struct TopicRows: View {
    let level: Level?
    @Environment(AppModel.self) private var model

    var body: some View {
        let counts = Dictionary(grouping: model.glossary.terms.filter { level == nil || $0.level == level }, by: \.category)
            .mapValues(\.count)
        ForEach(KodcaKit.Category.allCases.filter { counts[$0] != nil }) { category in
            NavigationLink(value: category) {
                HStack {
                    Text(category.title).font(.entry).foregroundStyle(Palette.ink)
                    Spacer()
                    Text("\(counts[category] ?? 0) terim").font(.small).foregroundStyle(Palette.faded)
                }
                .padding(.vertical, 8)
            }
            .listRowBackground(Color.clear)
            .listRowSeparatorTint(Palette.line)
        }
    }
}

private struct TopicPage: View {
    let category: KodcaKit.Category
    let level: Level?
    @Environment(AppModel.self) private var model

    var body: some View {
        List(model.glossary.search("", level: level, category: category)) { term in
            NavigationLink(value: term) { TermRow(term: term).padding(.vertical, 4) }
                .listRowBackground(Color.clear)
                .listRowSeparatorTint(Palette.line)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(Palette.paper)
        .navigationTitle(category.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
