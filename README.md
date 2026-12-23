<p align="center">
  <img src="docs/assets/icon.png" alt="HStream" width="104" height="104">
</p>

<h1 align="center">HStream</h1>

<p align="center">
  Android telefon, tablet ve Android TV için sade, hızlı IPTV oynatıcı.
</p>

<p align="center">
  <a href="https://github.com/BerkeHazar/HStream/releases/latest"><img alt="Son sürüm" src="https://img.shields.io/github/v/release/BerkeHazar/HStream?label=s%C3%BCr%C3%BCm&color=7c5cfc"></a>
  <a href="LICENSE"><img alt="Lisans" src="https://img.shields.io/badge/lisans-AGPL--3.0-blue"></a>
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-3.50%2B-02569B">
  <img alt="Platform" src="https://img.shields.io/badge/Android-7%2B-3DDC84">
</p>

<p align="center">
  <a href="https://berkehazar.github.io/HStream/"><b>İndirme sayfası</b></a> ·
  <a href="https://github.com/BerkeHazar/HStream/releases/latest"><b>APK indir</b></a> ·
  <a href="https://github.com/BerkeHazar/HStream/releases"><b>Sürümler</b></a>
</p>

---

## İndirme

| Yol | Bağlantı |
| --- | --- |
| En son APK | [`releases/latest/download/HStream.apk`](https://github.com/BerkeHazar/HStream/releases/latest/download/HStream.apk) |
| Tüm sürümler | [Releases](https://github.com/BerkeHazar/HStream/releases) |
| Tanıtım sayfası | [berkehazar.github.io/HStream](https://berkehazar.github.io/HStream/) |

1. APK'yı indir.
2. Telefon sorarsa tarayıcı için "Bilinmeyen uygulamaları yükle" iznini aç.
3. Kur ve uygulamayı aç. M3U bağlantısı, yerel M3U dosyası ya da Xtream Codes bilgilerini gir.

> **1.x sürümünden güncelleme:** Yeni APK aynı paket adı ve aynı imza ile gelir; eski sürümün üzerine kurulur. Eski kaynaklar taşınmaz, ilk açılışta kaynağı yeniden eklersin.

## Ekran görüntüleri

| Ana Sayfa | Canlı | Filmler |
| :---: | :---: | :---: |
| <img src="docs/screenshots/home.webp" width="240" alt="Ana Sayfa"> | <img src="docs/screenshots/live.webp" width="240" alt="Canlı"> | <img src="docs/screenshots/movies.webp" width="240" alt="Filmler"> |
| **Diziler** | **Dizi ayrıntısı** | **Ayarlar** |
| <img src="docs/screenshots/series.webp" width="240" alt="Diziler"> | <img src="docs/screenshots/series_detail.webp" width="240" alt="Dizi ayrıntısı"> | <img src="docs/screenshots/settings.webp" width="240" alt="Ayarlar"> |

## Özellikler

### Kaynaklar ve rehber
- **M3U/M3U8:** bağlantı veya yerel dosya; kategoriler, favoriler, arama.
- **Xtream Codes:** canlı kanallar, filmler, diziler ve bölümler.
- **XMLTV EPG:** `.xml` ve `.xml.gz`; yatay zaman çizelgeli rehber.
- **Kodlama:** M3U ve XMLTV dosyaları önce UTF-8, geçersizse Windows-1254 olarak çözülür; Türkçe karakterler korunur.

### Oynatıcı
- **Motor:** media_kit (libmpv/FFmpeg), donanım çözme (`hwdec=auto-safe`), HLS, MPEG-TS, DASH, RTMP, RTSP, MP4/MKV.
- **Hızlı kanal geçişi:** önceki kare ekranda kalır, sonraki/önceki kanal önceden bağlanır, kopan canlı yayın üstel geri çekilmeyle yeniden bağlanır.
- **Dikey düzen:** en üstte 16:9 video (kontroller video üzerinde: geri, canlı, altyazı, PiP; ortada kanal/bölüm ve ±10 sn, altta süre/çubuk) + poster/başlık/progress/tek sıra işlemler/açıklama/bölümler paneli (bölümler yalnızca dizilerde).
- **Yatay düzen:** tam ekran, üstte geri/başlık ve "Ses ve Altyazı / hız / kalite / ayarlar" hapları, ortada ±10 sn ve oynat/duraklat, altta ilerleme çubuğu, kilit ve sonraki bölüm. Seçim sayfaları sağ kenarda dar panel olarak açılır.
- **İşlemler:** tek sıradadır (Oynat, Favori, İndir, Hız, Seçenekler). Diğer araçlar (ses, altyazı, izlendi, oran, uyku, kilit, istatistik, PiP, ekran) Seçenekler sayfasında toplanır. Kaplama düğmeleri saydamdır; dokunuşta zıplamaz. Yükleme ve hata sırasında ortadaki düğmeler gizlenir.
- **Jestler:** sağ kenardan yukarı/aşağı kaydırınca ses, sol kenardan kaydırınca parlaklık değişir. Gösterge ekranın ilgili kenarında dikey ince bir şerit olarak çıkar; bu sırada oynatıcı kumandası gizlenir. Orta bölgede canlıda dikey kaydırma kanal değiştirir.
- **Ses ve altyazı:** parça listesinde ham kodlar yerine arayüze göre tam dil adları görünür. Altyazı varsayılan olarak kapalıdır; ses, uygulama diline göre seçilir. Dizi bölümlerinde seçilen ses/altyazı tercihi o dizi için hatırlanır.
- **Tampon ayarı:** Ayarlar > Oynatma içinde Düşük gecikme / Dengeli / Yüksek tampon profilleri; donanım çözme ve varsayılan hız/oran da burada ayarlanır.

### Kitaplık ve kişiselleştirme
- **Kaldığın yerden devam**, son izlenenler (uzun basıp kaldırma, kaldığın dakika ve ilerleme çubuğu), favoriler.
- **Çoklu profil:** ayrı profiller, profil başına kaynak ve indirmeler, profil silince temizlik.
- **Ebeveyn kontrolü:** PIN ile kilitli kategoriler; PIN tuzlu özet olarak saklanır.
- **Resim içinde resim (PiP)**, uyku zamanlayıcısı, kanal numarasıyla geçiş.
- **Liste görünümü:** Canlı, Filmler ve Diziler başlığındaki düğmeyle ızgara/liste görünümü değiştirilir; tercih tür başına hatırlanır.
- **Kategori seçici:** kategoriler yan yana dizilmez; tek satırlık seçiciden tek kategori seçilir. Kilitli kategoriler kilit simgesiyle görünür.
- **Temalar:** Sistem, Gece, Gündüz, Bordo, Okyanus, Zümrüt. Tema adları iki dilde yerelleştirilmiştir. Tema nesneleri paylaşıldığı için tema değişimi takılmaz.
- **Dil:** Cihaz dili (Türkçe / English), Türkçe veya İngilizce; liste seçiciden seçilir.
- **Dokunsal geri bildirim**, animasyonlar ve hızlı erişim kısayolları ayarlardan düzenlenebilir; animasyonlar kapatılabilir.
- **Geri tuşu:** Ana Sayfa dışındaki sekmelerde geri tuşu önce Ana Sayfa'ya döner; yalnızca Ana Sayfa'dayken uygulamadan çıkar.
- **Tasarım:** Bricolage Grotesque + Instrument Sans + JetBrains Mono, düz yüzeyler, gradyan/gölge/blur yok.

### İndirmeler
- Film ve bölüm indirme: sunucu HTTP Range destekliyorsa dosya en fazla dört paralel bağlantıya bölünür; veriler 256 KB'lık tamponlarla diske yazılır. Tek bağlantıyı yavaşlatan sunucularda hız artar, küçük yazma çağrılarının yol açtığı takılma azalır.
- Bağlantı kopunca yalnızca eksik parça kaldığı bayttan yeniden istenir. Ağ hatası veya uygulamanın kapanması durumunda indirme kaldığı yerden sürer; Range desteklemeyen sunucularda tek akışa düşer.
- En fazla iki dosya eşzamanlı; ilerleme saniyede en fazla bir kez veritabanına kaydedilir. Yüzdelik ilerleme, iptal/yeniden dene/silme ve ayrı indirilenler sayfası (`/downloads`).
- Tamamlanan içerik yerel dosyadan, yalnızca indirildiği profilde oynatılır.
- İzin verildiyse Android bildirimlerinde ilerleme ve tamamlanma bildirimi gösterilir (`POST_NOTIFICATIONS`).

### Kumanda / Android TV
- `LEANBACK_LAUNCHER` ve `android:banner`; TV ana ekranında görünür.
- Geniş yan menü; kumanda odağı seçili menü öğesinde başlar.
- Metin kutuları klavye kapandığında odağı korur; yön tuşlarıyla form alanlarından düğmelere geçilir.
- Tüm başlık ikon düğmeleri 44×44 dp.

### Güncelleme
- Uygulama içi güncelleme GitHub Releases'teki `/releases/latest` yayınını okur.
- `HStream.apk` eki indirilir, SHA-256 özeti ve imza sertifikası doğrulanır, sonra sistem yükleyicisi açılır.

## Cihaz düzenleri

- **Telefon (< 600 dp):** alt gezinme çubuğu (5 sekme), tek sütunlu ana sayfa.
- **Tablet (en kısa kenar ≥ 600 dp):** solda dar simge menüsü (7 bölüm); yatayda ana sayfa iki sütun olur.
- **Android TV / geniş ekran:** solda başlıklı geniş yan menü.
- Giriş sihirbazı tablette ortalanmış kart panelinde, telefonda tam ekran gösterilir. Hiçbir kaynak türü baştan seçili değildir.

## Kurulum ve derleme

Gereksinimler:

- Flutter 3.50+ (Dart 3.14+)
- JDK 17
- Android SDK: platform 36, build-tools 36
- İlk derlemede internet (pub paketleri ve Gradle bağımlılıkları)

Bu depoda taşınabilir bir geliştirme araç seti `.toolchain/` altında tutulur. PowerShell oturumunda ortamı etkinleştirmek için:

```powershell
. .\tool\env.ps1
```

Kendi Flutter kurulumunu kullanıyorsan bu adım gerekmez.

```bash
flutter pub get

# Yerelleştirme ve üretilen kodları yenile (gerektiğinde)
flutter gen-l10n
dart run build_runner build --delete-conflicting-outputs

# Hata ayıklama APK'sı
flutter build apk --debug

# Sürüm APK'sı
flutter build apk --release
```

Çıktı: `build/app/outputs/flutter-apk/app-debug.apk` veya `app-release.apk`.

Cihaza kurmak için:

```bash
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

Android TV'de `adb connect <tv-ip>:5555` sonrası aynı komutla yüklenebilir veya bir dosya yöneticisiyle açılabilir.

## Paket adı ve güncelleme kimliği

- Kotlin namespace ve kaynak kodu paketi: `com.hstream.app`
- Kurulum kimliği (`applicationId`): `io.github.berkehazar.hstream`

Kurulum kimliği, eski HStream 1.x kurulumlarının üzerine güncelleme kurulabilmesi için korunmuştur.

## İmzalama (release APK)

Release derlemesi kalıcı anahtarı şu sırayla arar:

1. `android/key.properties`
2. `.secrets/key.properties`

Dosya `storeFile`, `keyAlias`, `storePassword`, `keyPassword` ve isteğe bağlı `storeType` alanlarını içerir. Anahtar bulunamazsa derleme hata ayıklama anahtarına düşer; böyle bir APK eski sürümün üzerine kurulamaz.

Projede eski HStream 1.x APK'sını imzalayan kalıcı anahtar kullanılır: `.secrets/hstream-release.jks` ve `.secrets/key.properties` (sertifika SHA-256: `2faeb6d3a0c83da3d46e2ef8a456504161f896c71273b526db9d364331aa4fb9`, CN=HStream). `.secrets/` git tarafından yok sayılır; klasörü ve parolayı yedekle.

Daha önce üretilen yedek anahtar `.secrets/generated-backup/` altında durur. Bu yedek anahtarla imzalanan APK eski 1.x sürümünün üzerine kurulamaz; yalnızca eski anahtar kaybolursa kullanılır.

## Sürüm yayınlama ve otomatik güncelleme

Eski HStream 1.x istemcileri güncellemeyi `https://api.github.com/repos/BerkeHazar/HStream/releases/latest` adresinden okur. Bu istemciler:

- `tag_name` değerini kurulu sürümle sayısal olarak karşılaştırır,
- yayındaki ilk `*.apk` ekini indirir.

Bu yüzden yayın etiketi kurulu sürümden büyük olmalı (ör. `v2.0.0`) ve yayında `HStream.apk` adlı bir ek bulunmalıdır.

İki yol var:

**1. GitHub Actions (önerilen):** `v*` etiketi push edilince `.github/workflows/android-release.yml` analyze + test + imzalı APK derler ve GitHub Release oluşturur. Gerekli depo secret'ları:

| Secret | İçerik |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | `hstream-release.jks` dosyasının base64 hâli |
| `KEYSTORE_PASSWORD` | Depo parolası |
| `KEY_ALIAS` | Anahtar takma adı |
| `KEY_PASSWORD` | Anahtar parolası |

**2. Yerel betik:** Derlenmiş APK'yı yükler.

```powershell
$env:GITHUB_TOKEN = "ghp_..."   # repo yetkili token
.\tool\publish-release.ps1 -Tag v2.0.0 -ApkPath output\HStream-2.0.0.apk
```

Betik `HStream.apk` ve `HStream.apk.sha256` dosyalarını yayına yükler.

## GitHub Pages

Tanıtım ve indirme sayfası `docs/` klasöründedir ve GitHub Pages ile yayınlanır:

- Depo ayarlarında **Pages > Source: Deploy from a branch**, branch `main`, klasör `/docs`.
- Adres: `https://berkehazar.github.io/HStream/`

Sayfa statik HTML/CSS/JS'tir (`docs/index.html`, `style.css`, `script.js`); ekran görüntüleri `docs/screenshots/`, ikon ve yazı tipleri `docs/assets/` altındadır. İndirme düğmesi `/releases/latest/download/HStream.apk` adresine gider; sürüm ve boyut bilgisi GitHub API'den okunur.

## Klasör yapısı

```text
lib/
  app/           # giriş, tema/dil sağlayıcıları, yönlendirici, kabuk, açılış
  core/          # tema, hareket, veritabanı (drift), ağ, yerel köprü, ortak widget'lar
  features/
    onboarding/  # ilk kurulum sihirbazı
    home/        # ana sayfa
    live/        # canlı TV
    catalog/     # filmler, diziler, bölümler, arama
    downloads/   # indirme hizmeti, sağlayıcılar ve indirilenler sayfası
    epg/         # XMLTV ayrıştırıcı ve rehber ekranı
    player/      # PlayerService arayüzü, motor havuzu, oynatıcı ekranı
    sources/     # M3U/Xtream ayrıştırıcıları ve senkronizasyon
    profiles/    # profil değiştirme
    settings/    # ayarlar, kaynaklar, profiller, ebeveyn denetimi, hakkında
    updater/     # GitHub sürüm denetimi, indirme ve doğrulama
  l10n/          # Türkçe + İngilizce ARB dosyaları ve üretilen yerelleştirmeler
android/         # com.hstream.app Kotlin namespace, PiP/güncelleme köprüleri, TV manifest
assets/          # marka görselleri ve paketlenmiş yazı tipleri
docs/            # GitHub Pages indirme sayfası ve ekran görüntüleri
test/            # birim ve widget testleri
third_party/     # yamalı media_kit_video kopyası
tool/            # marka/Android kaynak üreticileri, ortam ve yayın betikleri
```

## Testler

```bash
flutter analyze
flutter test
```

| Dosya | Kapsam |
| --- | --- |
| `test/m3u_parser_test.dart` | M3U öznitelikleri, BOM/CRLF, tür sınıflandırma |
| `test/xmltv_parser_test.dart` | XMLTV tarih/saat dilimi, gzip, CDATA, kanal adları |
| `test/repository_test.dart` | Keyset sayfalama, FTS5 Türkçe arama, favoriler, geçmiş, ebeveyn kilidi, bölümler, silme |
| `test/theme_test.dart` | Tema renk değerleri, kontrast (okunabilirlik), yazı tipleri, canlı rozeti |
| `test/pin_test.dart` | PIN'in tuzlu özet olarak saklanması, ayarların kalıcılığı |
| `test/widget_test.dart` | Odak kartının 3 px kayması, "hareketi azalt" desteği, dokunma |
| `test/design_guard_test.dart` | Gradyan, gölge, blur ve tema dışı renk literali taraması |
| `test/text_encoding_test.dart` | UTF-8 / Windows-1254 çözümü, Türkçe büyük harf |
| `test/app_smoke_test.dart` | İlk açılış sihirbazı ve ana kabuk |
| `test/catalog_browser_test.dart` | Film tarayıcısı ve kategori çipleri |
| `test/home_catalog_test.dart` | Ana sayfa film/dizi rafları, sekmeler, detaylar, tablet düzeni |
| `test/player_flow_test.dart` | Dizi bölümünden oynatıcıya geçiş |
| `test/player_audio_sync_test.dart` | Dizi/filmin duraklatılmış açılması, canlı yayının doğrudan açılması, ses gecikmesi |
| `test/segmented_downloader_test.dart` | Paralel indirme, Range'siz sunucuda tek akış, kaldığı yerden sürme, kopan bağlantıda yeniden deneme, iptal |
| `test/preferences_test.dart` | Tema modları, hızlı erişim kalıcılığı, ayar denetleyicisi, tampon profili |
| `test/hstream_text_field_test.dart` | TV klavyesi kapanınca odak koruma, D-pad ile metin kutusundan çıkış |
| `test/ui_fixes_test.dart` | Onay diyaloğu düğmeleri, indirilenler sayfası, açıklama, çoklu seçim |
| `test/track_language_test.dart` | Dil kodu/eş ad çözümlemesi, iki dilde dil adları |
| `test/track_preferences_test.dart` | Dizi bazlı ses/altyazı tercihi |

## Tasarım ve marka

- Tema renkleri yalnızca `lib/core/theme/hstream_colors.dart` içindeki `HStreamColors` uzantısında tutulur; widget'larda sabit renk kullanılmaz.
- Palet nötr mürekkep zeminler ve tek bir amber vurgu kullanır; vurgu yalnızca odak, seçili durum ve ana eylem içindir. Gradyan, gölge, blur ve ikon kutucuğu kullanılmaz.
- Marka görselleri `python tool/generate_brand.py`, Android ikon/afiş/açılış görselleri `python tool/generate_android_res.py` ile yeniden üretilebilir.
- Yazı tipleri `assets/fonts/` altında OFL lisanslarıyla paketlenmiştir.
- Hareket 140–300 ms ve `Curves.easeOutCubic` kullanır; sistemde "hareketi azalt" açıkken veya Ayarlar > Animasyonlar kapalıyken animasyonlar ve odak kayması kapanır.

## Yerel köprüler (Android)

`MainActivity` beş kanal sağlar:

- `hstream/pip`: PiP desteği, PiP'ye girme, otomatik PiP
- `hstream/pipEvents`: PiP mod değişiklikleri
- `hstream/updater`: kurulum izni, ayar ekranı, SHA-256 + imza doğrulamalı APK kurulumu
- `hstream/device`: cihazın Android TV olup olmadığı (`isTv`), oynatıcı penceresinin parlaklığı (`setBrightness`, `getBrightness`)
- `hstream/notifications`: indirme bildirim izni (`POST_NOTIFICATIONS`), ilerleme/tamamlanma bildirimi ve iptal (`hstream_downloads` kanalı)

`FileProvider` yetkisi `${applicationId}.fileprovider` değeridir; APK'lar önbellekteki `updates/` klasöründen paylaşılır.

## Lisans

HStream, [GNU Affero General Public License v3.0](LICENSE) (AGPL-3.0) ile lisanslanmıştır.
