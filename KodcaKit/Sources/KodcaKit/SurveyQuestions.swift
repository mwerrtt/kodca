import Foundation

extension Survey {
    /// Kişinin geçmişini soran sorular. Her şıkkın yanındaki sayı, o cevabın işaret ettiği unvan (0 Vibecoder, 4 Senior Developer).
    static let background: [(id: String, text: String, options: [(text: String, points: Double)])] = [
        ("years", "Ne kadar zamandır yazılımla uğraşıyorsun?", [
            ("Yeni başladım", 0), ("1 yıldan az", 1), ("1-3 yıl", 2), ("4-7 yıl", 3), ("8 yıl ve üzeri", 4),
        ]),
        ("role", "Yazılım hayatının neresinde?", [
            ("Merak ediyorum, deniyorum", 0),
            ("Yapay zekayla kendi fikrimi hayata geçiriyorum", 1),
            ("Okulda, kursta ya da kendi kendime öğreniyorum", 1.5),
            ("İşim yazılım geliştirmek", 3.5),
        ]),
        ("work", "Bugüne kadar yaptığın en ileri iş hangisi?", [
            ("Küçük denemeler", 0),
            ("Kendi projemi yayına aldım", 1.5),
            ("Bir ekiple aynı kod üzerinde çalıştım", 2.5),
            ("Canlı bir sistemin sorumluluğunu taşıdım", 3.5),
            ("Ekibe yön verdim, mimariye karar verdim", 4),
        ]),
    ]

    struct Item: Sendable {
        /// Bu soruyu bilmesi beklenen en alt unvan.
        let level: Level
        let text: String
        /// İlki doğru cevap; ekranda karıştırılır.
        let answers: [String]

        init(_ level: Level, _ text: String, _ answers: String...) {
            self.level = level
            self.text = text
            self.answers = answers
        }
    }

    static let items: [Item] = [
        // MARK: Junior Vibecoder

        Item(.juniorVibecoder, "Yapay zeka “commit atayım mı?” diye sordu. Ne yapmak istiyor?",
             "Kodun bu halini kaydetmek", "Siteyi internette yayınlamak", "Kodu silip baştan yazmak"),
        Item(.juniorVibecoder, "Gizli bir API anahtarın var. Nereye koyarsın?",
             ".env dosyasına, GitHub'a göndermeden", "Kodun en üstüne, kolay bulunsun", "README dosyasına, not olarak"),
        Item(.juniorVibecoder, "“Site localhost'ta çalışıyor” ne demek?",
             "Şimdilik yalnızca benim bilgisayarımda açılıyor", "Artık herkes internetten girebiliyor", "Site yayında ama yavaş çalışıyor"),
        Item(.juniorVibecoder, "“Deploy tamamlandı” mesajı geldi. Ne oldu?",
             "Yeni sürüm yayına alındı", "Kodun yedeği alındı", "Hatalar kendiliğinden düzeltildi"),
        Item(.juniorVibecoder, "Kullanıcının gördüğü düğmeler ve menüler projenin hangi tarafında?",
             "Frontend", "Backend", "Database"),
        Item(.juniorVibecoder, "“Eksik dependency var” ne demek?",
             "Projenin kullandığı hazır bir paket kurulu değil", "İnternet bağlantısı kopmuş", "Kodun bir satırı silinmiş"),
        Item(.juniorVibecoder, "Sunucu yeniden başlayınca bütün kayıtlar siliniyor. En olası eksik hangisi?",
             "Kayıtları saklayan bir database", "Siteye ait bir domain", "Daha hızlı bir internet"),
        Item(.juniorVibecoder, "Yapay zeka var olmayan bir komutu gerçekmiş gibi anlattı. Buna ne denir?",
             "Hallucination", "Debug", "Open source"),

        // MARK: Junior Developer

        Item(.juniorDeveloper, "Sunucu 500 hatası verdi. Sorun büyük ihtimalle nerede?",
             "Sunucuda çalışan kodda", "Kullanıcının internetinde", "Yazılan adreste"),
        Item(.juniorDeveloper, "Yeni bir özelliği çalışan sürümü bozmadan denemek istiyorsun. Git'te ne yaparsın?",
             "Yeni bir branch açarım", "Son commit'i silerim", "Repo'yu baştan kurarım"),
        Item(.juniorDeveloper, "İki kişi aynı satırı değiştirdi, Git birleştiremedi. Ne yaparsın?",
             "İki hale bakıp conflict'i elle çözerim", "En son yazanınkini Git seçer, beklerim", "İki branch'i de silerim"),
        Item(.juniorDeveloper, "Bir API isteği 404 döndürdü. İlk neye bakarsın?",
             "İstek attığım adrese", "Sunucunun belleğine", "Veritabanının yedeğine"),
        Item(.juniorDeveloper, "Üyelik formundaki bilgileri sunucuya hangi istekle gönderirsin?",
             "POST", "GET", "DELETE"),
        Item(.juniorDeveloper, "Düğmeye basınca ekrandaki sayı artacak. Bu sayıyı nerede tutarsın?",
             "Component'in state'inde", "CSS dosyasında", "package.json dosyasında"),
        Item(.juniorDeveloper, "Kullanıcı bilgisi null gelince uygulama çöküyor. En doğru çözüm hangisi?",
             "Bilgi yokken ne olacağını kodda ele almak", "Hata mesajını gizlemek", "Uygulamayı her çöküşte yeniden başlatmak"),
        Item(.juniorDeveloper, "Çoğu dilde bir array'in ilk elemanına hangi sayıyla ulaşılır?",
             "0", "1", "-1"),

        // MARK: Developer

        Item(.developer, "Bir milyon kayıtlı tabloda e-posta araması çok yavaş. İlk ne denersin?",
             "E-posta kolonuna index eklerim", "Daha güçlü bir sunucu alırım", "Tabloyu iki veritabanına bölerim"),
        Item(.developer, "İstek Postman'de çalışıyor, tarayıcıda CORS hatası veriyor. Neden?",
             "Sunucu, sitemin adresine izin vermiyor", "API anahtarımın süresi dolmuş", "Tarayıcı JSON okuyamıyor"),
        Item(.developer, "Kullanıcı şifrelerini nasıl saklarsın?",
             "Salt ekleyip bcrypt gibi yavaş bir hash'le", "MD5 hash'iyle, hızlı olsun diye", "Şifreleyip anahtarı aynı tabloda tutarak"),
        Item(.developer, "Giriş yapmış biri adresteki numarayı değiştirip başkasının faturasını gördü. Ne eksik?",
             "Faturanın ona ait olduğunun kontrolü", "HTTPS bağlantısı", "Daha uzun şifre zorunluluğu"),
        Item(.developer, "SQL injection'ı en sağlam ne önler?",
             "Parametreli sorgu kullanmak", "Metindeki tırnakları silmek", "Forma karakter sınırı koymak"),
        Item(.developer, "100 siparişi listelerken veritabanına 101 sorgu gidiyor. Ne yaparsın?",
             "İlişkili verileri toplu çekerim", "Sorguların zaman aşımını uzatırım", "Her sorguyu ayrı bağlantıdan atarım"),
        Item(.developer, "Birbirinden bağımsız iki istek sırayla bekleniyor, sayfa yavaş. Ne yaparsın?",
             "İkisini aynı anda başlatıp birlikte beklerim", "İkisini de senkron hale getiririm", "Aralarına kısa bir bekleme koyarım"),
        Item(.developer, "Bir test bazen geçiyor, bazen kalıyor. İlk neden şüphelenirsin?",
             "Zamanlamadan ya da paylaşılan veriden", "Test aracının sürümünden", "Testin çok kısa olmasından"),
        Item(.developer, "10.000 satırlık liste kaydırırken takılıyor. Ne yaparsın?",
             "Yalnızca ekranda görünen satırları çizerim", "Satırların hepsini önceden çizerim", "Kaydırma hızını sınırlarım"),

        // MARK: Senior Developer

        Item(.seniorDeveloper, "Ödeme isteği zaman aşımına uğradı, uygulama tekrar deneyecek. Çift çekimi ne önler?",
             "Her ödemeye bir idempotency anahtarı vermek", "Zaman aşımı süresini uzatmak", "Tekrar denemeyi birkaç saniye geciktirmek"),
        Item(.seniorDeveloper, "Canlıdaki bir kolonun adını kesintisiz değiştireceksin. Nasıl?",
             "Yenisini ekler, ikisine de yazar, eskisini sonra silerim", "Adı değiştirir, hemen ardından yeni kodu yayınlarım", "Yeni kodu yayınlar, sonra adı değiştiririm"),
        Item(.seniorDeveloper, "Çok okunan bir cache kaydının süresi doldu, veritabanı bir anda boğuldu. Ne yaparsın?",
             "Kaydı tek isteğin yenilemesini sağlarım", "Bütün kayıtlara aynı süreyi veririm", "Süresi dolan kaydı hemen silerim"),
        Item(.seniorDeveloper, "Bağlı olduğun dış servis yavaşladı, senin sunucun da kilitlendi. İlk savunman ne olur?",
             "Kısa zaman aşımı ve circuit breaker", "Başarısız istekleri hemen tekrar denemek", "Bekleyen istek sınırını kaldırmak"),
        Item(.seniorDeveloper, "Ortalama cevap süresi 80 ms, ama kullanıcılar yavaşlıktan şikayetçi. Neye bakarsın?",
             "P95 ve P99 değerlerine", "Ortalamanın haftalık seyrine", "Sunucunun ne kadardır açık olduğuna"),
        Item(.seniorDeveloper, "İki kişi aynı kaydı düzenliyor, son kaydeden diğerini eziyor. Kilit koymadan nasıl önlersin?",
             "Kaydın sürüm numarasını yazarken karşılaştırırım", "Kaydı cache'ten okuturum", "Okumalar için bir replica eklerim"),
        Item(.seniorDeveloper, "Beş kişilik ekip, sınırları henüz belirsiz yeni bir ürüne başlıyor. Hangisi daha sağlıklı?",
             "Modülleri ayrılmış tek uygulama", "Her özellik için ayrı bir servis", "Her geliştirici için ayrı bir servis"),
        Item(.seniorDeveloper, "Eski uygulama sürümleri hâlâ kullanılıyor. API cevabındaki bir alanı nasıl kaldırırsın?",
             "Eski sürümler bitene kadar tutar, kullanımını izlerim", "Alanı kaldırır, sürüm notuna yazarım", "Alanı boş gönderip hemen kaldırırım"),
        Item(.seniorDeveloper, "Yayından beş dakika sonra hata oranı fırladı, nedeni belli değil. İlk ne yaparsın?",
             "Önceki sürüme döner, nedeni sonra ararım", "Canlıda log ekleyip nedenini ararım", "Sunucu sayısını artırırım"),
    ]
}
