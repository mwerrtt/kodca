import Foundation

/// Başlangıç seviyesini bulan kısa anket: iki alışkanlık sorusu, dört mini bilgi sorusu.
/// Alışkanlık soruları tek başına en fazla Junior Vibecoder'a çıkarır; üstü için bilgi gerekir.
public enum Survey {
    public struct Option: Sendable, Hashable {
        public let text: String
        public let points: Int
    }

    public struct Question: Sendable, Identifiable {
        public let id: Int
        public let text: String
        public let options: [Option]
    }

    public static let questions: [Question] = [
        Question(id: 0, text: "Projelerinde kodu kim yazıyor?", options: [
            Option(text: "Yapay zeka yazıyor, ben çalışıyor mu diye bakıyorum", points: 0),
            Option(text: "Yapay zeka yazıyor, ben okuyup düzeltiyorum", points: 1),
            Option(text: "Yarı yarıya", points: 2),
            Option(text: "Çoğunu ben yazıyorum", points: 3),
        ]),
        Question(id: 1, text: "Ekranda kırmızı bir hata çıktı. İlk ne yaparsın?", options: [
            Option(text: "Kopyalayıp yapay zekaya yapıştırırım", points: 0),
            Option(text: "Önce mesajı okuyup anlamaya çalışırım", points: 1),
            Option(text: "Hatanın geldiği dosyayı ve satırı bulurum", points: 2),
            Option(text: "Hatayı tekrar oluşturup adım adım incelerim", points: 3),
        ]),
        Question(id: 2, text: "Yapay zeka “commit atayım mı?” diye sordu. Ne yapmak istiyor?", options: [
            Option(text: "Siteyi internette yayınlamak", points: 0),
            Option(text: "Kodun bu halini kaydetmek", points: 2),
            Option(text: "Kodu silip baştan yazmak", points: 0),
            Option(text: "Bilmiyorum", points: 0),
        ]),
        Question(id: 3, text: "Gizli bir API anahtarın var. Nereye koyarsın?", options: [
            Option(text: "Kodun en üstüne, kolay bulunsun", points: 0),
            Option(text: "README dosyasına", points: 0),
            Option(text: ".env dosyasına, GitHub'a göndermeden", points: 2),
            Option(text: "Bilmiyorum", points: 0),
        ]),
        Question(id: 4, text: "Sunucu 500 hatası verdi. Sorun büyük ihtimalle nerede?", options: [
            Option(text: "Sunucu tarafındaki kodda", points: 2),
            Option(text: "Benim internetimde", points: 0),
            Option(text: "Sayfanın adresini yanlış yazdım", points: 0),
            Option(text: "Bilmiyorum", points: 0),
        ]),
        Question(id: 5, text: "Bir milyon kayıtlı tabloda e-posta araması çok yavaş. İlk ne denersin?", options: [
            Option(text: "Daha güçlü bir sunucu alırım", points: 1),
            Option(text: "Kayıtların yarısını silerim", points: 0),
            Option(text: "E-posta kolonuna index eklerim", points: 3),
            Option(text: "Bilmiyorum", points: 0),
        ]),
    ]

    public static func level(forScore score: Int) -> Level {
        switch score {
        case ..<4: .vibecoder
        case 4..<8: .juniorVibecoder
        case 8..<12: .juniorDeveloper
        default: .developer
        }
    }

    /// `answers`: soru kimliği → seçilen şık sırası. Eksik cevap 0 puandır.
    public static func level(for answers: [Int: Int]) -> Level {
        let score = questions.reduce(0) { sum, question in
            guard let pick = answers[question.id], question.options.indices.contains(pick) else { return sum }
            return sum + question.options[pick].points
        }
        return level(forScore: score)
    }
}
