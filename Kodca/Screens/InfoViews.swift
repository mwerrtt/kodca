import KodcaKit
import SwiftUI

enum Links {
    static let support = URL(string: "https://github.com/mwerrtt/kodca/issues")!
    static let source = URL(string: "https://github.com/mwerrtt/kodca")!
    static let privacy = URL(string: "https://github.com/mwerrtt/kodca/blob/main/docs/gizlilik.md")!
}

/// Başlıklı paragraflardan oluşan düz bilgi sayfası.
private struct InfoPage<Footer: View>: View {
    struct Part {
        let title: String
        let text: String
    }

    let title: String
    let parts: [Part]
    @ViewBuilder let footer: Footer

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                ForEach(parts, id: \.title) { part in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(part.title).font(.lead).accessibilityAddTraits(.isHeader)
                        Text(part.text).font(.copy).lineSpacing(5)
                    }
                }
                footer.font(.strong)
            }
            .padding(.vertical, 20)
            .page()
        }
        .background(Palette.paper)
        .foregroundStyle(Palette.ink)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct WidgetGuide: View {
    var body: some View {
        InfoPage(title: "Widget", parts: [
            .init(title: "Ana ekran", text: "Ana ekranda Kodca ikonuna basılı tut ve açılan menüden istediğin boyutu seç. Kelime 4 saatte bir değişir. Beklemek istemezsen widget'taki oka dokun."),
            .init(title: "Kilit ekranı", text: "Kilit ekranına basılı tut, Özelleştir'e dokun, saatin altındaki alanı seç ve Kodca'yı ekle."),
        ]) { EmptyView() }
    }
}

/// docs/gizlilik.md ile aynı bilgileri verir; biri değişirse diğeri de değişmeli.
struct PrivacyView: View {
    var body: some View {
        InfoPage(title: "Gizlilik ve KVKK", parts: [
            .init(title: "Kısaca", text: "Kodca senden kişisel veri toplamaz. Üyelik, reklam, analiz ve takip yoktur. Geliştirici senin kim olduğunu, neyi aradığını ya da kaç test çözdüğünü göremez."),
            .init(title: "Telefonunda ne duruyor?", text: "Unvanın, test sonuçların, serin, kaydettiğin terimler ve hatırlatma saatin. Bunlar uygulamanın çalışması için telefonunda tutulur ve geliştiriciye gönderilmez. Telefonunu iCloud'a ya da bilgisayarına yedekliyorsan yedeğinde de bulunur." + iCloud),
            .init(title: "Bildirimler", text: "Hatırlatmayı sen açarsan, test çözmediğin günlerde telefonun içinde kurulan bir bildirim gelir. Reklam ya da kampanya için kullanılmaz. Profil'den kapatabilirsin."),
            .init(title: "Paylaştığın görseller", text: "Unvan görselin telefonunda çizilir ve yalnızca senin seçtiğin yere gider. Üzerinde adın yazmaz. Fotoğraflar'a kaydedersen verdiğin izin yalnızca fotoğraf ekler, Kodca fotoğraflarını göremez."),
            .init(title: "Bağlantılar", text: "“Hata bildir” ve “Bu terimi öner” bağlantıları GitHub'ı açar. Orada yazdıkların herkese açıktır ve GitHub'ın kendi gizlilik kuralları geçerlidir."),
            .init(title: "KVKK hakların", text: "6698 sayılı Kanun'un 11. maddesi, verilerinin işlenip işlenmediğini öğrenme ve silinmesini isteme gibi haklar tanır. Geliştiricide sana ait bir veri bulunmadığı için bu hakları doğrudan telefonunda kullanırsın: Profil'deki “Bütün verilerimi sil” her şeyi kaldırır. Uygulamayı silmek de telefondaki kayıtları siler."),
            .init(title: "İletişim", text: "Kodca'yı geliştiren: mwerrtt (GitHub). Soruların için destek sayfasına yazabilirsin."),
        ]) {
            Link("Destek sayfası", destination: Links.support)
            Link("Bu metnin internetteki hali", destination: Links.privacy)
        }
    }

    private var iCloud: String {
        AppModel.syncsWithICloud
            ? " iCloud'un açıksa bir kopyası, telefon değiştirdiğinde kaybolmasın diye senin kendi iCloud alanında durur. O alana geliştirici erişemez."
            : " Bu sürümde iCloud eşitlemesi kapalıdır."
    }
}

struct AboutView: View {
    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }

    var body: some View {
        InfoPage(title: "Kodca hakkında", parts: [
            .init(title: "Kodca \(version)", text: "Kod yazmayı yapay zekayla öğrenenler için \(Glossary.shared.terms.count) terimlik sözlük. Kodları herkese açık, MIT lisanslı."),
            .init(title: "İçerik hakkında", text: "Açıklamalar öğrenmeyi kolaylaştırmak için sadeleştirilmiştir. Güvenlik ya da para içeren kararlarda ilgili aracın resmi belgesine de bak."),
            .init(title: "Marka adları", text: "React, GitHub, Swift ve benzeri adlar sahiplerinin markasıdır. Burada yalnızca ne olduklarını anlatmak için geçerler; Kodca'nın bu şirketlerle bir bağlantısı yoktur."),
            .init(title: "Yazı tipi", text: "Geist, SIL Open Font License 1.1 ile kullanılıyor. Copyright 2026 The Geist Project Authors."),
        ]) {
            Link("Kaynak kodu", destination: Links.source)
        }
    }
}
