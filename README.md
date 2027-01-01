<div align="center">

<img src="docs/kapak.svg" width="100%" alt="Kodca: Yapay zekanın ne dediğini anla. Commit, Branch, Migration ve Rollback terimleri sırayla açıklanıyor.">

**Yapay zekan “commit atıp deploy edeyim mi?” diyor. Tamam demeden önce ne dediğini anla.**

Kod yazmayı yapay zekayla öğrenenler için 400 terimlik Türkçe yazılım sözlüğü ve iPhone widget'ı.

[![Test](https://github.com/mwerrtt/kodca/actions/workflows/test.yml/badge.svg)](https://github.com/mwerrtt/kodca/actions/workflows/test.yml)
![iOS 18+](https://img.shields.io/badge/iOS-18%2B-1A1F4B)
![Swift 6](https://img.shields.io/badge/Swift-6-FFE14D)
[![MIT](https://img.shields.io/badge/lisans-MIT-86E6BA)](LICENSE)

[Nasıl çalışıyor?](#nasıl-çalışıyor) · [Kurulum](#kurulum) · [Gizlilik](#gizlilik) · [Terim ekle](#terim-eklemek-veya-düzeltmek) · [Geliştirme](#geliştirme)

<img src="docs/magaza/0-widget.jpg" width="24%" alt="Ana ekranda Kodca widget'ı"> <img src="docs/magaza/1-bugun.jpg" width="24%" alt="Bugün ekranı"> <img src="docs/magaza/4-terim.jpg" width="24%" alt="Node.js teriminin sayfası"> <img src="docs/magaza/7-profil.jpg" width="24%" alt="Unvanların göründüğü profil ekranı">

</div>

## Neden var?

Artık herkes yapay zekayla uygulama yapabiliyor. Ama yapay zeka “migration çalıştırayım mı?” diye sorduğunda çoğumuz ne olduğunu bilmeden “evet” diyoruz. Kodca, bu kelimeleri ders gibi değil, telefonuna her baktığında birer birer öğretir.

Her terimde şunlar var:

- **Okunuşu:** deploy → */diploy/*, istersen sesli dinle
- **Tek cümlelik anlamı** ve günlük hayattan bir benzetme
- **Yapay zeka şöyle der:** terimi karşına çıkacağı haliyle gör
- **Sen şöyle yazabilirsin:** kopyalayıp kendi yapay zekana yapıştırabileceğin bir cümle
- **Bunlara da bak:** ilgili dört terim

Sözlük yalnızca kod kelimelerinden ibaret değil. 15 konu var: temel kavramlar, diller, framework'ler, araçlar, web, tasarım, mobil, veri, Git, hata ve test, yayına alma, güvenlik, yapay zeka, mimari, ekip ve iş hayatı. “nodejs ne demek” ya da “crud nedir” diye sorar gibi arayabilirsin.

## Nasıl çalışıyor?

**1. Dokuz soruluk test seviyeni bulur.** Üçü deneyimini sorar, altısı bilgini ölçer. Bildikçe zor, bilemedikçe kolay soru gelir; unvanın ikisine birlikte bakılarak çıkar. Sonuca katılmazsan unvanını kendin seçebilirsin.

**2. Kelimeler seviyene göre gelir.** Beş unvan, her birinde 70-85 terim:

| Unvan | Neler öğrenirsin? |
|---|---|
| **Vibecoder** | prompt, commit, deploy, API, Node.js, CRUD… |
| **Junior Vibecoder** | branch, merge conflict, component, state, endpoint… |
| **Junior Developer** | CORS, JWT, migration, webhook, CI/CD, MCP… |
| **Developer** | race condition, idempotency, N+1, SQL injection, RAG… |
| **Senior Developer** | trade-off, saga, cache stampede, SLO, threat modeling… |

**3. Widget günde altı kez değişir.** 4 saatte bir yeni terim gelir. Beklemek istemezsen widget'taki oka bas, uygulama açılmadan sıradaki kelimeye geçer. Kelimeye dokunursan tam açıklaması açılır.

**4. Test bilgini sınar.** Her test 8 soru. Yanlış bildiğin aynı gün, doğru bildiğin 1, 3, 7, 14 ve 30 gün arayla yeniden sorulur. Bir kelimeyi farklı iki günde bilince öğrenmiş sayılırsın.

**5. Unvan atlarsın.** Seviyendeki terimlerden 40'ını öğrenince bir sonraki unvana geçersin. Aynı gün arka arkaya test çözerek atlanmaz.

<p align="center">
  <img src="docs/magaza/2-sozluk.jpg" width="24%" alt="Sözlük ekranı">
  <img src="docs/magaza/3-arama.jpg" width="24%" alt="Arama ekranı">
  <img src="docs/magaza/6-test.jpg" width="24%" alt="Test ekranı">
</p>

## Kurulum

Kodca henüz App Store'da değil; gönderme adımları [bu rehberde](docs/app-store.md). Mac'in ve Xcode'un (16 veya üstü) varsa kendin kurabilirsin:

```bash
git clone https://github.com/mwerrtt/kodca.git
```

```bash
open kodca/Kodca.xcodeproj
```

**Simülatörde denemek için** üstten bir iPhone seç ve ▶'ye bas, başka ayar gerekmez.

**Kendi telefonuna kurmak için:**

1. `Config/Kodca.xcconfig` dosyasındaki `KODCA_BUNDLE_ID` değerini sana ait bir şeyle değiştir, örneğin `com.adinsoyadin.kodca`.
2. Xcode'da `Kodca` ve `KodcaWidgetExtension` hedeflerinin *Signing & Capabilities* bölümünde kendi Apple hesabını seç.
3. Telefonunu bağla, üstten seç ve ▶'ye bas.

**Widget'ı eklemek için** ana ekranda Kodca ikonuna basılı tut ve boyutunu seç. Küçük, orta ve büyük boyların yanında kilit ekranı için de iki biçimi var.

## Gizlilik

Hesap yok, sunucu yok, reklam ve takip yok. Sözlük uygulamanın içinde gelir ve internetsiz çalışır. İlerlemen telefonundaki veritabanında durur, tek düğmeyle silinir. Ayrıntılar: [gizlilik politikası ve KVKK metni](docs/gizlilik.md).

## Terim eklemek veya düzeltmek

Swift bilmen gerekmiyor. Terimler [`KodcaKit/Sources/KodcaKit/Resources`](KodcaKit/Sources/KodcaKit/Resources) klasöründe, seviye başına bir JSON dosyasında:

```json
{
  "id": "commit",
  "name": "Commit",
  "say": "komit",
  "category": "git",
  "aka": "kaydetme, kayıt",
  "short": "Kodun o anki halini bir notla birlikte kaydetmek.",
  "detail": "Oyunda kayıt almak gibi. Yanına ne değiştiğini yazan kısa bir not eklersin...",
  "ai": "Değişiklikler hazır, commit atmamı ister misin?",
  "prompt": "Çalışan bu hali commit'le, mesajına ne değiştiğini kısaca yaz."
}
```

Testler şu kuralları senin yerine denetler:

- `short` en fazla 90 karakter olmalı (widget'a sığsın) ve terimin kendi adını içermemeli (testte cevabı vermesin).
- `ai` ve `prompt` terimi içermeli.
- `id`, `name` ve `short` benzersiz olmalı. `category` şunlardan biri: `temel`, `dil`, `cerceve`, `arac`, `web`, `tasarim`, `mobil`, `veri`, `git`, `hata`, `yayin`, `guvenlik`, `yz`, `mimari`, `ekip`.

İki alan isteğe bağlı: `aka` aramada bulunacak diğer adlar (virgülle ayrılır), `full` kısaltmanın açılımı. Dosyadaki sıra önemli: öğrenmeye baştaki terimlerden başlanır.

## Geliştirme

```
Kodca/          SwiftUI uygulaması: seviye testi, bugün, sözlük, test, profil
KodcaWidget/    Ana ekran ve kilit ekranı widget'ı
Shared/         İkisinin ortak renkleri, yazı tipi ve gizlilik bildirimi
KodcaKit/       Terimler, veritabanı, seviye testi, günlük test ve seviye mantığı (arayüzden bağımsız)
Config/         Uygulama kimliği, izinler ve iCloud ayarı
KodcaUITests/   İlk açılıştan teste kadar uçtan uca arayüz testleri
```

İlerleme SwiftData ile App Group içinde tutulur; uygulama yazar, widget okur. iCloud eşitlemesi hazır ama kapalı gelir, çünkü ücretli Apple Developer üyeliği ister. Açmak için `Config/Kodca.xcconfig` içindeki `KODCA_APP_VARIANT` değerini `App-iCloud` yapmak yeterli.

Dış paket kullanılmıyor. Mantık ve içerik testleri birkaç saniye sürer, simülatör istemez:

```bash
swift test --package-path KodcaKit
```

Arayüz testleri simülatörde yaklaşık üç dakika sürer (simülatör adını sende olanla değiştir):

```bash
xcodebuild test -project Kodca.xcodeproj -scheme Kodca -destination 'platform=iOS Simulator,name=iPhone 17'
```

Her gönderimde GitHub Actions mantık testlerini çalıştırır ve uygulamayı derler. Arayüz testleri orada çalışmaz, onları kendi bilgisayarında çalıştırman gerekir.

## Lisans

Kod ve terimler [MIT](LICENSE) lisanslı: al, değiştir, kullan. Yazı tipi [Geist](https://github.com/vercel/geist-font), [SIL Open Font License](Shared/Fonts/OFL.txt) ile kullanılıyor.

React, GitHub, Swift ve benzeri adlar sahiplerinin markasıdır. Kodca'nın bu şirketlerle bir bağlantısı yoktur.
