import Foundation
import Testing
@testable import KodcaKit

/// Terim dosyalarına katkı yapan birinin hatasını yakalayan kontroller.
@Suite("Terim içeriği")
struct ContentTests {
    let glossary = Glossary.shared

    @Test("Her seviyede yeterince terim var ve kimlikler benzersiz")
    func counts() {
        for level in Level.allCases {
            // Unvan için gerekenin en az bir buçuk katı: kullanıcı aynı kelimelere sıkışmasın.
            #expect(glossary.terms(at: level).count >= Learner.promotionGoal * 3 / 2, "\(level.title)")
        }
        #expect(Set(glossary.terms.map(\.id)).count == glossary.terms.count)
        #expect(Set(glossary.terms.map(\.name)).count == glossary.terms.count)
        #expect(Set(glossary.terms.map(\.short)).count == glossary.terms.count)
    }

    @Test("Alanlar dolu ve kısa anlam widget'a sığıyor", arguments: Glossary.shared.terms)
    func fields(term: Term) {
        for text in [term.name, term.say, term.short, term.detail, term.ai, term.prompt] {
            #expect(!text.trimmingCharacters(in: .whitespaces).isEmpty, "\(term.id)")
        }
        #expect(term.short.count <= 90, "\(term.id): \(term.short.count) karakter")
        #expect(!term.aliases.contains(""), "\(term.id): boş diğer ad")
        #expect(term.id.allSatisfy { $0.isLowercase || $0.isNumber || $0 == "-" }, "\(term.id)")
    }

    @Test("Kısa anlam cevabı ele vermiyor, örnek cümle terimi içeriyor", arguments: Glossary.shared.terms)
    func quizSafe(term: Term) {
        let words = term.short.lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init)
        #expect(!words.contains(term.name.lowercased()), "\(term.id) kendi adıyla anlatılmış")
        #expect(term.ai.range(ofTerm: term.name) != nil, "\(term.id): ai")
        #expect(term.prompt.range(ofTerm: term.name) != nil, "\(term.id): prompt")
    }

    @Test("Bağlantı kimliğe geri çevrilebiliyor", arguments: Glossary.shared.terms)
    func deepLinks(term: Term) {
        #expect(Term.id(fromDeepLink: term.deepLink) == term.id)
    }

    @Test("Yabancı bağlantılar yok sayılıyor")
    func foreignLinks() {
        #expect(Term.id(fromDeepLink: URL(string: "https://term/api")!) == nil)
        #expect(Term.id(fromDeepLink: URL(string: "kodca://ayar/api")!) == nil)
        #expect(Term.id(fromDeepLink: URL(string: "kodca://term")!) == nil)
    }
}

@Suite("Arama")
struct SearchTests {
    let glossary = Glossary.shared

    @Test("Adı eşleşen en üstte")
    func namesFirst() {
        #expect(glossary.search("api").first?.id == "api")
        #expect(glossary.search("  COMMIT ").first?.id == "commit")
    }

    @Test("Türkçe harf ve büyük harf fark etmiyor")
    func turkish() {
        let ids = { (query: String) in glossary.search(query).map(\.id) }
        #expect(ids("kütüphane") == ids("KUTUPHANE"))
        #expect(ids("kütüphane").contains("library"))
        #expect(ids("GİT").first == "git")
        #expect(ids("GIT").first == "git")
    }

    @Test("Okunuşla da bulunuyor")
    func pronunciation() {
        #expect(glossary.search("diploy").first?.id == "deploy")
    }

    @Test("Soru gibi yazılan aramalar", arguments: [
        ("nodejs ne demek", "nodejs"), ("node", "nodejs"), ("Node JS nedir?", "nodejs"),
        ("crud ne demek", "crud"), ("CRUD", "crud"), ("veritabanı ne işe yarar", "database"),
        ("veri tabanı", "database"), ("next js", "nextjs"), ("sunucu", "server"), ("c#", "csharp"),
        ("döngü", "loop"), (".env", "env"), ("arayüz", "ui"), ("go", "golang"), ("çerez nedir", "cookie"),
    ])
    func questions(query: String, id: String) {
        #expect(glossary.search(query).first?.id == id, "\(query)")
    }

    @Test("Açılımla bulunuyor")
    func expansion() {
        #expect(glossary.search("create read update").first?.id == "crud")
    }

    @Test("Her terimin ilgili terimleri var, kendisi aralarında değil", arguments: Glossary.shared.terms)
    func related(term: Term) {
        let related = glossary.related(to: term)
        #expect(related.count == 4)
        #expect(!related.contains(term))
        #expect(Set(related).count == related.count)
    }

    @Test("Adı başka bir kelimenin içinde geçen terim ilgili sayılmıyor")
    func relatedByWholeWord() throws {
        let node = try #require(glossary.term("nodejs"))
        let ids = glossary.related(to: node).map(\.id)
        #expect(ids.contains("javascript"))
        #expect(!ids.contains("java"))
    }

    @Test("Her konuda gezilecek kadar terim var", arguments: KodcaKit.Category.allCases)
    func categories(category: KodcaKit.Category) {
        #expect(glossary.search("", category: category).count >= 8)
    }

    @Test("Seviye süzgeci ve boş sonuç")
    func filters() {
        #expect(glossary.search("", level: .developer).allSatisfy { $0.level == .developer })
        #expect(glossary.search("").count == glossary.terms.count)
        #expect(glossary.search("?").isEmpty)
        #expect(glossary.search("zürafa").isEmpty)
    }
}
