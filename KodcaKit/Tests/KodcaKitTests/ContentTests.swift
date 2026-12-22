import Foundation
import Testing
@testable import KodcaKit

/// Terim dosyalarına katkı yapan birinin hatasını yakalayan kontroller.
@Suite("Terim içeriği")
struct ContentTests {
    let glossary = Glossary.shared

    @Test("Her seviyede 25 terim var ve kimlikler benzersiz")
    func counts() {
        for level in Level.allCases {
            #expect(glossary.terms(at: level).count == 25, "\(level.title)")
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
        #expect(term.id.allSatisfy { $0.isLowercase || $0.isNumber || $0 == "-" }, "\(term.id)")
    }

    @Test("Kısa anlam cevabı ele vermiyor, örnek cümle terimi içeriyor", arguments: Glossary.shared.terms)
    func quizSafe(term: Term) {
        let words = term.short.lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init)
        #expect(!words.contains(term.name.lowercased()), "\(term.id) kendi adıyla anlatılmış")
        #expect(term.ai.range(of: term.name, options: .caseInsensitive) != nil, "\(term.id): ai")
        #expect(term.prompt.range(of: term.name, options: .caseInsensitive) != nil, "\(term.id): prompt")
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

    @Test("Seviye süzgeci ve boş sonuç")
    func filters() {
        #expect(glossary.search("", level: .developer).count == 25)
        #expect(glossary.search("").count == 100)
        #expect(glossary.search("zürafa").isEmpty)
    }
}
