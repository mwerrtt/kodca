# App Store'a gönderme rehberi

Uygulama gönderilmeye hazır. Kalan adımlar senin Apple hesabını, kimliğini ve onayını gerektirdiği için burada sırayla yazıyor.

## 1. Hesabını aç

1. [Apple Developer Program](https://developer.apple.com/programs/enroll/) üyeliği al (yıllık ücretli). Bireysel üyelikte App Store'daki satıcı adı **gerçek adın** olur.
2. `Config/Kodca.xcconfig` içindeki `KODCA_BUNDLE_ID` değerini kontrol et. Yayından sonra değiştirilemez.

## 2. iCloud'u aç

1. Aynı dosyada `KODCA_APP_VARIANT = App` satırını `KODCA_APP_VARIANT = App-iCloud` yap.
2. Xcode'da `Kodca` ve `KodcaWidgetExtension` hedefleri için *Signing & Capabilities* bölümünden ekibini seç. Xcode, App Group'u ve iCloud deposunu hesabında oluşturur.
3. Uygulamayı kendi telefonunda aç, birkaç terim kaydet, bir test çöz.
4. [CloudKit Console](https://icloud.developer.apple.com/) içinde `iCloud.<kimliğin>` deposunu aç ve **Deploy Schema Changes** ile şemayı Production'a taşı. Bu adım atlanırsa App Store sürümünde eşitleme çalışmaz.
5. Uygulamayı silip yeniden kur. İlerlemen geri geliyorsa eşitleme çalışıyor demektir.

> iCloud eşitlemesi üyelik olmadan denenemedi. Yayından önce 3, 4 ve 5. adımları mutlaka yap.
> Üyeliğin açılana kadar iCloud'suz da yayımlayabilirsin; o zaman 1. adımı atla.

### İsteğe bağlı: Enhanced Security

Xcode'da *Signing & Capabilities → + Capability → Enhanced Security* eklersen iOS, bellek hatalarından yararlanan saldırılara karşı ek korumaları açar. Kodca'da internet bağlantısı ve dış paket olmadığı için zorunlu değil. Eklersen TestFlight'ta gerçek telefonda yeniden dene.

## 3. Gerçek telefonda dene

- Widget'ın üç boyu ve kilit ekranı biçimleri
- Günlük hatırlatma bildirimi
- Terimin sesli okunması
- Profil → Bütün verilerimi sil

## 4. App Store Connect'te kaydı oluştur

*My Apps → + → New App*. Platform iOS, dil Türkçe, SKU `kodca`.

| Alan | Değer |
|---|---|
| Ad | Kodca: Yazılım Sözlüğü |
| Alt başlık | Vibecoder'lar için terimler |
| Kategori | Eğitim (ikinci: Referans) |
| Fiyat | Ücretsiz |
| Destek adresi | https://github.com/mwerrtt/kodca/issues |
| Gizlilik politikası | https://github.com/mwerrtt/kodca/blob/main/docs/gizlilik.md |
| Telif | 2026 ve adın |

**Tanıtım metni**

```
400 yazılım terimi, günlük hayattan benzetmelerle ve Türkçe. Ana ekranındaki widget her baktığında yeni bir kelime öğretir.
```

**Anahtar kelimeler**

```
kodlama,programlama,terim,yapay zeka,vibe coding,api,frontend,backend,veritabanı,widget,kod öğren
```

**Açıklama**

```
Yapay zekan "commit atıp deploy edeyim mi?" diyor. Tamam demeden önce ne dediğini anla.

Kodca, kod yazmayı yapay zekayla öğrenenler için Türkçe bir yazılım sözlüğü. Node.js ne demek, CRUD ne işe yarar, API nedir? Kısa bir cümle ve günlük hayattan bir benzetmeyle öğrenirsin.

SÖZLÜK
400 terim, 15 konu: programlama dilleri, framework'ler, araçlar, web, mobil, veritabanı, Git, güvenlik, yapay zeka, yayına alma, ekip ve iş hayatı. "nodejs ne demek" diye sorar gibi arayabilirsin.

HER TERİMDE
- Okunuşu ve sesli dinleme
- Tek cümlelik anlamı
- Yapay zekanın onu nasıl kullandığı
- Kopyalayıp kendi yapay zekana yazabileceğin bir cümle

WIDGET
Ana ekranında ve kilit ekranında seviyene uygun bir terim durur, 4 saatte bir değişir.

SEVİYENE GÖRE
Deneyimini ve bilgini ölçen dokuz soruluk test unvanını bulur: Vibecoder, Junior Vibecoder, Junior Developer, Developer, Senior Developer. İstersen unvanını kendin seçersin. Kısa testleri çözdükçe unvan atlarsın. Unuttuğun kelimeler doğru zamanda yeniden sorulur.

GİZLİLİK
Üyelik yok, reklam yok, takip yok. Sözlük internetsiz çalışır.

Ürün ve şirket adları sahiplerinin markasıdır; Kodca'nın bu şirketlerle bağlantısı yoktur.
```

**Görseller:** [`docs/magaza`](magaza) klasöründekiler 6,3 inç için gereken 1206×2622 ölçüsünde. Büyük ekran için olanları istersen şöyle üret:

```bash
scripts/store-screenshots.sh "iPhone 18 Pro Max" build/store/buyuk
```

Nisan 2027'den sonra göndereceksen Apple, yeni SDK ile yapılan uygulamalar için iPhone Duo görselleri de istiyor. Göndermeden önce [güncel ölçülere](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/) bak.

## 5. Soruları cevapla

**App Privacy:** *Data Not Collected*. Apple, yalnızca cihazda işlenen veriyi “toplanmış” [saymıyor](https://developer.apple.com/app-store/app-privacy-details/). iCloud kopyası da kullanıcının özel alanında kalıyor ve sen erişemiyorsun.

**Yaş sınırı:** Şiddet, cinsellik, kumar, uyuşturucu, tıbbi bilgi gibi içerik sorularının hepsine *None*. Sınırsız web erişimi, mesajlaşma, kullanıcı içeriği ve reklam sorularına *No*. Sonucu App Store Connect hesaplar.

**Şifreleme:** Uygulama yalnızca iOS'un kendi şifrelemesini kullanır; `ITSAppUsesNonExemptEncryption` değeri `false` olarak hazır.

**İçerik hakları:** Üçüncü taraf içerik yok. Terim açıklamaları bu proje için yazıldı.

**AB'de satıcı durumu:** App Store Connect, Avrupa Birliği'nde dağıtım için “trader” olup olmadığını sorar. Durumuna göre cevapla ya da yalnızca Türkiye'yi seç.

**İnceleme notu**

```
Kodca is a free Turkish glossary of software terms with a Home Screen widget and short quizzes.
No account or sign-in is needed. On first launch, answer the 6-question survey to get a level.
To test the widget: long-press the Kodca icon and pick a widget size. The arrow button on the widget shows the next term.
The daily reminder in the Profil tab is optional, off by default, and scheduled locally.
All progress stays on the device (and in the user's private iCloud database, if enabled). "Profil > Bütün verilerimi sil" erases it.
```

## 6. Gönder

1. Xcode'da üstten **Any iOS Device** seç, sonra *Product → Archive*.
2. Açılan pencerede *Distribute App → App Store Connect*.
3. Yapı App Store Connect'te görününce önce **TestFlight** ile kendi telefonunda dene.
4. Yapıyı sürüme ekle ve *Submit for Review*'a bas.

Her yeni yüklemede `CURRENT_PROJECT_VERSION` sayısını bir artır.

## Türkiye kuralları açısından durum

| Konu | Kodca'daki karşılığı |
|---|---|
| [KVKK aydınlatma yükümlülüğü](https://www.resmigazete.gov.tr/eskiler/2018/03/20180310-5.htm) | Uygulama içinde ve internette sade Türkçe metin |
| Açık rıza | Rıza gerektiren bir işlem yok, bu yüzden sorulmuyor |
| [Anlık bildirimler hakkında KVKK duyurusu](https://www.kvkk.gov.tr/Icerik/8578/mobil-uygulamalar-uzerinden-gonderilen-anlik-bildirimlere-iliskin-kamuoyu-duyurusu) | Tek amaçlı, kapalı gelen, istenince kapanan hatırlatma; pazarlama bildirimi yok |
| Ticari ileti izni (İYS) | Ticari ileti gönderilmiyor |
| Yurt dışına veri aktarımı | Geliştirici veri almıyor ve aktarmıyor |
| Sosyal ağlar için 15 yaş kuralları | Hesap, sohbet ve kullanıcı içeriği yok; kapsam dışında görünüyor |

Reklam, analiz, üyelik veya ücretli özellik eklersen bu tablo değişir: gizlilik metni, App Privacy cevapları ve vergi durumu yeniden değerlendirilmeli.

Bu rehber hukuki görüş değildir. Emin olmadığın noktada bir avukata danış.
