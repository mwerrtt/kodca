<div align="center">

<img src="docs/icon.png" width="112" alt="Kodca uygulama ikonu">

# Kodca

**Yapay zekan “commit atıp deploy edeyim mi?” diyor. Tamam demeden önce ne dediğini anla.**

Kod yazmayı yapay zekayla öğrenenler için iPhone widget'ı ve yazılım terimleri sözlüğü.

[![Test](https://github.com/mwerrtt/kodca/actions/workflows/test.yml/badge.svg)](https://github.com/mwerrtt/kodca/actions/workflows/test.yml)
![iOS 18+](https://img.shields.io/badge/iOS-18%2B-1A1F4B)
![Swift 6](https://img.shields.io/badge/Swift-6-FFE14D)
[![MIT](https://img.shields.io/badge/lisans-MIT-86E6BA)](LICENSE)

<img src="docs/widget.png" width="24%" alt="Ana ekranda Kodca widget'ı"> <img src="docs/bugun.png" width="24%" alt="Bugün ekranı"> <img src="docs/test.png" width="24%" alt="Test ekranı"> <img src="docs/sozluk.png" width="24%" alt="Sözlük ekranı">

</div>

## Neden var?

Artık herkes yapay zekayla uygulama yapabiliyor. Ama yapay zeka “migration çalıştırayım mı?” diye sorduğunda çoğumuz ne olduğunu bilmeden “evet” diyoruz. Kodca, bu kelimeleri ders gibi değil, telefonuna her baktığında birer birer öğretir.

Her terimde şunlar var:

- **Okunuşu:** deploy → */diploy/*
- **Tek cümlelik anlamı** ve günlük hayattan bir benzetme
- **Yapay zeka şöyle der:** terimi karşına çıkacağı haliyle gör
- **Sen şöyle yazabilirsin:** kopyalayıp kendi yapay zekana yapıştırabileceğin bir cümle

## Nasıl çalışıyor?

**1. Altı soruluk anket seviyeni bulur.** İkisi alışkanlığını, dördü bilgini ölçer. Sadece “kodu ben yazıyorum” demekle üst unvana çıkılmaz.

**2. Kelimeler seviyene göre gelir.** Dört unvan, her birinde 25 terim:

| Unvan | Neler öğrenirsin? |
|---|---|
| **Vibecoder** | prompt, commit, deploy, API, .env, localhost… |
| **Junior Vibecoder** | branch, merge conflict, component, state, endpoint… |
| **Junior Developer** | CORS, JWT, migration, webhook, CI/CD, MCP… |
| **Developer** | race condition, idempotency, N+1, SQL injection, RAG… |

**3. Widget günde altı kez değişir.** 4 saatte bir yeni terim gelir. Beklemek istemezsen widget'taki oka bas, uygulama açılmadan sıradaki kelimeye geçer. Kelimeye dokunursan tam açıklaması açılır.

**4. Test bilgini sınar.** Her test 8 soru. Yanlış bildiğin aynı gün, doğru bildiğin 1, 3, 7, 14 ve 30 gün arayla yeniden sorulur. Bir kelimeyi farklı iki günde bilince öğrenmiş sayılırsın.

**5. Unvan atlarsın.** Seviyendeki 25 terimin 20'sini öğrenince bir sonraki unvana geçersin. Aynı gün arka arkaya test çözerek atlanmaz.

## Kurulum

Kodca henüz App Store'da değil. Mac'in ve Xcode'un (16 veya üstü) varsa kendin kurabilirsin:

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

Hesap yok, sunucu yok, takip yok. Terimler uygulamanın içinde gelir, ilerlemen yalnızca telefonunda durur, hatırlatma bildirimi de telefonda kurulur. Kodca internetsiz çalışır.

## Terim eklemek veya düzeltmek

Swift bilmen gerekmiyor. Terimler [`KodcaKit/Sources/KodcaKit/Resources`](KodcaKit/Sources/KodcaKit/Resources) klasöründe, seviye başına bir JSON dosyasında:

```json
{
  "id": "commit",
  "name": "Commit",
  "say": "komit",
  "category": "git",
  "short": "Kodun o anki halini bir notla birlikte kaydetmek.",
  "detail": "Oyunda kayıt almak gibi. Yanına ne değiştiğini yazan kısa bir not eklersin...",
  "ai": "Değişiklikler hazır, commit atmamı ister misin?",
  "prompt": "Çalışan bu hali commit'le, mesajına ne değiştiğini kısaca yaz."
}
```

Testler şu kuralları senin yerine denetler:

- `short` en fazla 90 karakter olmalı (widget'a sığsın) ve terimin kendi adını içermemeli (testte cevabı vermesin).
- `ai` ve `prompt` terimi içermeli.
- `id` ve `short` benzersiz olmalı. `category` şunlardan biri: `temel`, `git`, `web`, `veri`, `hata`, `yz`, `yayin`, `guvenlik`, `mimari`.
- Her seviyede 25 terim bekleniyor. Yeni terim eklersen `ContentTests.swift` içindeki sayıları da güncelle.

## Geliştirme

```
Kodca/          SwiftUI uygulaması: anket, bugün, sözlük, test, profil
KodcaWidget/    Ana ekran ve kilit ekranı widget'ı
Shared/         İkisinin ortak renkleri
KodcaKit/       Terimler, anket, test ve seviye mantığı (arayüzden bağımsız)
KodcaUITests/   İlk açılıştan teste kadar uçtan uca arayüz testleri
```

Dış paket kullanılmıyor. Mantık ve içerik testleri birkaç saniye sürer, simülatör istemez:

```bash
swift test --package-path KodcaKit
```

Arayüz testleri simülatörde yaklaşık iki dakika sürer (simülatör adını sende olanla değiştir):

```bash
xcodebuild test -project Kodca.xcodeproj -scheme Kodca -destination 'platform=iOS Simulator,name=iPhone 17'
```

Her gönderimde GitHub Actions mantık testlerini çalıştırır ve uygulamayı derler. Arayüz testleri orada çalışmaz, onları kendi bilgisayarında çalıştırman gerekir.

## Lisans

[MIT](LICENSE). Al, değiştir, kullan.
