import KodcaKit
import SwiftUI

struct GlossaryView: View {
    private enum Topic: Hashable {
        case all, saved
        case category(KodcaKit.Category)

        var title: String {
            switch self {
            case .all: "Hepsi"
            case .saved: "Kaydettiklerim"
            case .category(let category): category.title
            }
        }
    }

    private struct Letter: Identifiable {
        let id: String
        let terms: [Term]
    }

    @Environment(AppModel.self) private var model
    @State private var query = ""
    @State private var topic = Topic.all
    @State private var level: Level?
    @State private var margin: CGFloat = 16

    private var results: [Term] {
        switch topic {
        case .all: return model.glossary.search(query, level: level)
        case .category(let category): return model.glossary.search(query, level: level, category: category)
        case .saved:
            let found = model.glossary.search(query, level: level)
            return query.isEmpty ? model.savedTerms.filter(found.contains) : found.filter(model.isSaved)
        }
    }

    var body: some View {
        let results = results
        NavigationStack {
            // Konular listenin üstüne sabitlenir; kaydırılan asıl alan liste olunca başlık doğru küçülür.
            list(results)
            .overlay { if results.isEmpty { empty } }
            .safeAreaInset(edge: .top, spacing: 0) { topics }
            .background(Palette.paper)
            .navigationTitle("Sözlük")
            // Arama hep görünür; büyük başlık bazı telefonlarda açılıyor, bazılarında kapalı geliyordu.
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: Term.self) { TermPage(term: $0) }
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
                        Label("Seviye seç", systemImage: level == nil
                            ? "line.3.horizontal.decrease"
                            : "line.3.horizontal.decrease.circle.fill")
                    }
                }
            }
        }
    }

    private var topics: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach([Topic.all, .saved] + KodcaKit.Category.allCases.map(Topic.category), id: \.self) { item in
                        Button(item.title) {
                            withAnimation(.snappy(duration: 0.25)) {
                                topic = item
                                proxy.scrollTo(item, anchor: .center)
                            }
                        }
                        .font(.label)
                        .foregroundStyle(topic == item ? Palette.paper : Palette.ink)
                        .padding(.horizontal, 15)
                        .frame(minHeight: 40)
                        .background(topic == item ? Palette.ink : Palette.surface, in: .capsule)
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(topic == item ? .isSelected : [])
                        .id(item)
                    }
                }
                .padding(.vertical, 8)
            }
            .contentMargins(.horizontal, margin, for: .scrollContent)
            .scrollIndicators(.hidden)
            // Şerit, yan boşluktaki sistem düğmelerinin altına kaymasın.
            .clipShape(.rect)
            .onGeometryChange(for: CGFloat.self) { pageMargin(for: $0.size.width) } action: { margin = $0 }
            // Zemin yukarı taşarsa gezinme çubuğundaki başlığı örter.
            .background(Palette.paper, ignoresSafeAreaEdges: .horizontal)
        }
    }

    private func list(_ results: [Term]) -> some View {
        List {
            // Aramada sıra yakınlığa göredir, harf başlığı yanıltır.
            if query.isEmpty, topic != .saved {
                ForEach(letters(results)) { letter in
                    Section {
                        rows(letter.terms)
                    } header: {
                        Text(letter.id).font(.label).foregroundStyle(Palette.faded)
                    }
                }
            } else {
                rows(results)
            }
        }
        .listStyle(.plain)
        .listSectionSpacing(.compact)
        .scrollContentBackground(.hidden)
        .scrollDismissesKeyboard(.immediately)
        // Süzgeç değişince liste en baştan başlasın.
        .id("\(topic)-\(level?.rawValue ?? -1)")
    }

    private func rows(_ terms: [Term]) -> some View {
        ForEach(terms) { term in
            NavigationLink(value: term) { TermRow(term: term).padding(.vertical, 4) }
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
            if isFiltered, !query.isEmpty {
                Button("Bütün sözlükte ara") { topic = .all; level = nil }.font(.strong)
            } else if topic != .saved, let suggestion {
                Link("Bu terimi öner", destination: suggestion).font(.strong)
            }
        }
    }

    private var isFiltered: Bool { topic != .all || level != nil }

    private var emptyTitle: String {
        topic == .saved && query.isEmpty ? "Henüz terim kaydetmedin" : "“\(query)” bulunamadı"
    }

    private var emptyHint: String {
        if topic == .saved, query.isEmpty { return "Bir terimi açıp yer imine dokun, burada dursun." }
        return isFiltered
            ? "Yalnızca seçtiğin konu ve seviyede arandı."
            : "Daha kısa yazmayı ya da Türkçe karşılığını dene. Gerçekten yoksa ekleyelim."
    }

    /// GitHub'da başlığı hazır bir kayıt açar; göndermek kullanıcıya kalır.
    private var suggestion: URL? {
        var link = URLComponents(string: "https://github.com/mwerrtt/kodca/issues/new")
        link?.queryItems = [URLQueryItem(name: "title", value: "Terim önerisi: \(query)")]
        return link?.url
    }
}
