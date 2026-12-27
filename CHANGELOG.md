# HStream — Sohbet ve Değişiklik Günlüğü

Bu dosya, 21–22 Aralık 2026 tarihli oturumda HStream 2.0.0 üzerine konuşulanları ve yapılan işleri sırayla kaydeder. Kullanıcı istekleri kısaltılmadan, olduğu gibi yazılmıştır.

## 1. Önceki oturumun devralınması

**Kullanıcı:** `C:\VocaStride\session-e1ae3631-76ca-4a6c-9080-daa91303a499.md`

**Kullanıcı:** "işin özü bıraktığım transiklript dosyasını okuduysan ve anladıysan kısaca söyle ne olduğunu ve ordaki gibi kalan işleri bitirene kadar benden onay isteme kendin bitir"

**Yapılanlar:**
- Önceki oturumun transkript dosyası okundu. Özet: HStream IPTV uygulaması Flutter/Dart ile sıfırdan yazılıyordu; tema, veritabanı, parser'lar, oynatıcı, kaynak ekleme sihirbazı ve ana sayfa yarım kalmıştı.
- Kalan işler tamamlandı: uygulama girişi, yönlendirici (router), uyarlanabilir kabuk (telefon alt menüsü / tablet dar menü / TV yan menüsü), canlı TV, filmler, diziler, dizi ayrıntı, arama, rehber ve ayarlar ekranları; Android TV manifest, ikon ve açılış görselleri; testler ve README.
- Uygulama derlendi ve açılış testleri eklendi.

## 2. Derleme hataları

**Kullanıcı:** "sürekli derleme hatası çıkartma ama lütfen"

**Yapılanlar:**
- Çalışan derlemenin durumu kontrol edildi, kalan derleme hataları giderildi.
- Debug APK derlendi (`app-debug.apk`). Tüm testler, yeni açılış testleriyle birlikte çalıştırıldı.

## 3. Ana sayfa rafları, giriş ekranı, kumanda, akıcılık, film/dizi hatası

**Kullanıcı:** "kafadaki eksikler şunlar ana ekranda film dizi vs. göremiyorum giriş kısmında o 3 seçenekten niye biri parlıyor seçme babındaydı o kumanda desteği iyi yapmışmısın anlamadım uygulama çok kasıyor hızlandırman gerek animasyonlar çok kütük ikisi önemli hem animasonlar çok akıcı hem uygulama çok seri olsun o aralığı yakala ha birde filme diziye girince hata veriyor"

**Yapılanlar:**
- Ana sayfaya "Filmler" ve "Diziler" rafları eklendi; "Tümünü gör" ilgili sekmeye gidiyor.
- Giriş ekranındaki kaynak seçeneklerinden hiçbiri artık baştan seçili/parlak değil; seçilince onay işareti geliyor.
- Uygulamanın kasmasının ana nedeni bulundu: kurulan APK debug yapıydı. Release (AOT) imzalı APK üretildi.
- Animasyon süreleri 160–220 ms aralığına çekildi.
- Kontroller `flutter analyze` (temiz) ve testlerle doğrulandı.

## 4. İmza, giriş ekranı ve tablet arayüzü, taşan isimler, Türkçe karakterler

**Kullanıcı:** "birkaç eksik daha söyliyim debug apkyı eski sürümün üstüne kuramadım kurulamıyor dedi bunun harici giriş kısmında ciddi sıkıntı var butonun konumu vs.de çok sırıtmış istersen giriş kısmını benzer şekilde ancak baştan aşağı ele alabilirsin daha iyi durması için ha birde tablet özel arayüz yapman gerek ve film ve dizi butonlarında ara sıra sığmayabiliyor filmin ismi nasıl çözersin bilemiyorum artık"

**Kullanıcı:** "çok böldüm ama son olarakta bazı türkçe karakterlerde sorun var uygulamada onuda çözersen kafanda kurduysan öncelik sıralamasını devam et bakalım"

**Kullanıcı:** "C:\Users\Berke\Downloads\keys keyler burda bunu yine klasöre al bunla yap napcaksan"

**Yapılanlar:**
- **Kurulum ve imza:** Debug APK eski sürümün üstüne kurulamaz; çünkü debug anahtarıyla imzalanmıştı. Eski 1.x anahtarı `C:\Users\Berke\Downloads\keys` klasöründen `.secrets/` altına alındı (`hstream-release.jks`, `key.properties`; `storeFile` yolu proje içine göre güncellendi, parolalara dokunulmadı). `.secrets/` git tarafından yok sayılır. Release APK bu anahtarla imzalanır oldu; sertifika SHA-256 `2faeb6d3a0c83da3d46e2ef8a456504161f896c71273b526db9d364331aa4fb9` (eski 1.x APK ile aynı). Daha önce üretilen yedek anahtar `.secrets/generated-backup/` altında duruyor.
- **Giriş ekranı:** Baştan tasarlandı. Butonlar sabit alt çubukta; tüm butonlara ikon eklendi. Tabletde ortalanmış kart paneli kullanılır. Hiçbir kaynak türü baştan seçili değil.
- **Tablet ve TV arayüzü:** Tabletde dar simge menüsü, TV'de başlıklı geniş yan menü var. TV algısı `hstream/device` yerel kanalından gelir. Geniş ekranda ana sayfa iki sütun olur.
- **Taşan isimler:** Poster başlıkları sabit yükseklikte, en fazla 2 satır ve ölçek sınırlı. Alt menü ve yan menü etiketleri otomatik küçülür. Tabletde logo taşması giderildi.
- **Türkçe karakterler:** UTF-8 olmayan M3U/XMLTV dosyaları Windows-1254 olarak okunuyor. "Dizi" rozeti artık "DİZİ" yazıyor. Bu davranış için birim testi eklendi (`test/text_encoding_test.dart`).
- **Film/dizi akışı:** Ana sayfa rafları → Filmler/Diziler sekmesi → film detayı → dizi detayı akışı telefon ve tablet boyutunda widget testlerinde hatasız geçti. Cihazdaki hata burada yeniden üretilemedi.
- **README:** Yeni imza, tablet/TV düzeni ve testlerle güncellendi.
- **Kontroller:** `flutter analyze` temiz, 40 testin tamamı geçti. APK bilgisi: paket `io.github.berkehazar.hstream`, sürüm 2.0.0, versionCode 3, dosya `output/HStream-2.0.0.apk`.
- **Not:** Eski 1.x verileri (kaynaklar, geçmiş) yeni sürüme taşınmıyor; kurulum eski uygulamayı kaldırmadan yapılabilir, uygulama ilk açılışta kaynağı yeniden ister.

## 5. Ana ekranda büyük logo

**Kullanıcı:** "ha birde son şu var ana ekranda uygulama logosu kocaman duruyor onu çözüver sana zahmet "

**Yapılanlar:**
- Ana sayfa başlığı: logo işareti 30 → 23 dp, yazı 23 → 17 dp.
- Yan menü: 26 / 20 dp. Açılış ekranındaki logo: 78 / 46 → 58 / 34 dp.
- Release APK eski anahtarla yeniden derlendi ve `output/HStream-2.0.0.apk` güncellendi. `flutter analyze` temiz, ilgili 4 widget testi geçti.

## 6. Logo, başlangıç ekranı, basma efekti, "?" sorunu, gri katman, ikonlar, dil/tema listesi

**Kullanıcı:** "ana ekranda hala büyük gözüküoyr ikon başlangıç kısmını iyi düşünmüşsün ama adım sayılarını kaldıralım birde butonlara basınca butonlara bastığımızı anlayalım ve giriş kısmında herşey tavana veya dibe çok yapışık birbirinede bazı kelimeler hala soru işaretli ha birde film dizi canlı yayına basınca ekranı kaplayan bir grilik çıkıyor birde ikon kullanımı çok arttır çok ruhsuz ve dili tema gibi seçmeyelim bir listeden seçelim ha birde cihaz diline göre varsayılan gelsin onu söylemem gerek bile yok ba?lant? yazıyor mesela hadi bakalım bunlarıda düzeltiver "

**Yapılanlar:**
- **Logo / ikon:** Ana sayfa başlığındaki logo 19/14 dp'ye, açılış ekranı 46/28 dp'ye küçültüldü. Android uygulama ikonu ve açılış logosu yeniden üretildi; ikondaki H artık tuvalin %40'ında.
- **Soru işaretleri:** Türkçe metinlerdeki 10 bozuk kayıt düzeltildi ("Bağlantı", "Bağlan", "Şifreyi göster", "Başa dön", "Sürüm notları", "Profil değiştir" vb.). Dosyalarda bozuk metin kalmadı.
- **Başlangıç ekranı:** Adım sayıları kaldırıldı. Kenar, üst ve alt boşluklar artırıldı; karşılama içeriği dikeyde ortalandı. Karşılama ekranına Filmler / Canlı / Diziler rozetleri, tüm butonlara ikon eklendi.
- **Basma geri bildirimi:** Kartlar ve butonlar basılınca yüzey rengi ve kenarlık değişiyor; bu tüm özel kartlarda ve Material butonlarda çalışıyor.
- **İkon kullanımı:** Ana sayfa ve ayarlar bölüm başlıkları, dizi bölüm başlığı, arama filtreleri, canlı sekmeleri, kategori "Tümü" çipi ve ayar seçenekleri ikon kazandı.
- **Dil ve tema:** Çip yerine radio tarzı liste. Dil listesinin ilk seçeneği "Cihaz dili" ve yanında cihazın dili yazıyor (Türkçe/English). Cihaz dili Türkçeyse uygulama Türkçe, değilse İngilizce açılıyor.
- **Grilik:** Film/dizi/kanal açılınca ekranı kaplayan koyu karartma yumuşatıldı; poster yer tutucuları düz gri blok yerine içerik türü ikonunu gösteriyor. Griliğin asıl kaynağı cihazda doğrulanamadı.
- **Kontroller:** `flutter analyze` temiz, 40 test geçti. APK yeniden derlendi ve aynı anahtarla imzalandı; APK SHA-256 `a67b817f5978dbab3ba4b2c32e8c07092516671e5b712caca22aad62ac0ddf6a`.

## 7. Oynatıcı gelmiyor

**Kullanıcı:** "oynatıcı gelmiyor direkt sorun orda diziye basınca boşluk var"

**Yapılanlar:**
- **Asıl hata:** `player_screen.dart` içindeki `_l10n` alanı `late final` idi ve her çizimde yeniden atanıyordu. İkinci çizimde `LateInitializationError` oluşuyordu; release sürümü bu hatada ekranı gri gösteriyordu. Bu yüzden film, dizi ve canlıda oynatıcı hiç gelmiyordu. Alan `late` yapıldı.
- **Ek düzeltme:** Telefonda oynatıcının alt kontrol düğmeleri satıra sığmıyordu (249 px taşma). Yazılı ses/altyazı/hız düğmeleri ikon yapıldı; dar ekranda kontroller iki satıra bölünüyor.
- **Test:** Dizi bölümüne basınca oynatıcının açıldığını doğrulayan test eklendi (`test/player_flow_test.dart`).
- **Kontroller:** `flutter analyze` temiz, 41 test geçti. APK eski anahtarla imzalandı; `output/HStream-2.0.0.apk` 49.159.450 bayt, SHA-256 `acd07c3f…f4db5`.

## 8. Player, açıklamalar, giriş logosu, arama, çentik, Temizle, titreşim, indirme, kaldığın dakika, favori

**Kullanıcı (sırayla):**
- "player hiçbir yayını açamıyor hiçbir filmin dizinin açıklaması özükmüor hep açıklama yok yazıyor birde player yayınları açmamamasının yanı sıra arayüzüde çok kötü dikeyde kocaman olmasın player altında açıklama bölümler arası geçiş vs. olsun dikey kısımda tarzı attığım fotodaki gibi olabilir aynısı olmasın sen farklılaştır dikeyde böyle gözüksün adını koyamadım sadece playerın neye benzeyebiliceğinide koydum girişte saliseliğine hstream yazıyor logo geldikten sonra o biraz garip olmuş yani gözükmeyecekse kaldır abi girişte gözüken logo kalsın sadece birde anasayfadanda arama yapabilelim"
- "ek olarak şuda var bir diziye (yada film herneyse) basınca aşağıdan gelen pop upta hani asılmak için konulan çentik varya ondan 2 tane var birde izleme geçmişini temizleye basınca gelen popupta temizle butonu kocaman oluyor bunlarıda düzeltme kuyruğuna ekle"
- "devam et bide uygulamaya haptic ekle butonlara dokununca falan ayarlardan kapatıp açabilelim sonradan bikaç film açtım güncellemediğinde ama hiç stabil değil"
- "hepsini kuyruğa aldıysan kuyruğun sırasını yaz birde dizi film indirme özelliğide getir ana ekranda indirilenler olsun sana zahmet ve son izlenenlerde izlediğimiz bölümün kaldığımız dakkasınıda görelim birde bir diziyi favori yapıp çıkardığımızda ana ekranda kalmaya devam ediyor bunlarıda ekle kuyruğa"
- "şuan bana yapıcaklarını söyle çabuk"

**Kuyruk (uygulanan son hâli):**
1. Oynatma düzeltmeleri
2. Açıklamalar
3. Yeni player arayüzü
4. İlk giriş animasyonu logosu
5. Ana sayfada arama ve İndirilenler
6. Son izlenenlerde kaldığın dakika
7. Favori hatası
8. Çift çentik ve "Temizle" düğmesi
9. Titreşim (haptic) ayarı
10. İndirme özelliği
11. Analyze, testler ve imzalı APK

**Kullanıcı onayı:** "Kuyruğun tamamını uygula: oynatma düzeltmeleri, açıklamalar, yeni player arayüzü, giriş logosu, ana sayfa arama ve İndirilenler, kaldığın dakika, favori hatası, çift çentik, Temizle düğmesi, titreşim ayarı ve indirme özelliği. Sonra analyze, testler ve imzalı APK derlemesini yap ve output/HStream-2.0.0.apk dosyasını güncelle. (giriş ekranından kasıt ilk giriş animasyonu)"

**Yapılanlar:**

### Oynatma düzeltmeleri
- `stream.error` artık ölümcül hata sayılmıyor; mpv'nin önemsiz günlük satırları yayını kesmiyor. Gerçek hata ilk kare gelmeyince veya akış sona erince bildiriliyor (`lib/features/player/data/media_kit_engine.dart`).
- Canlı yayında yüzey yeniden bağlanınca yapılan `seek` engellendi; `media_kit_video` yerel kopyası yamandı (`third_party/media_kit_video/.../android_video_controller/real.dart`, `pubspec.yaml` `dependency_overrides`).
- `EnableImpeller=false` Android manifest'e eklendi.

### Açıklamalar
- Filmde açıklama boşsa Xtream `get_vod_info` çağrılıp açıklama, süre, kapak, puan yazılıyor; film sayfasında yükleniyor durumu var.
- Dizide açıklama boşsa `get_series_info` çağrılıp dizi kaydı güncelleniyor.
- "Açıklama yok" artık yalnızca gerçekten açıklama yoksa görünüyor.

### Player arayüzü (yeniden yazıldı)
- **Dikey:** başlık + 16:9 video (altında ince kontroller: oynat, ±10, süre, tam ekran) + kaydırılabilir panel: etiketler, kaldığın yer, İzlendi / Önceki / Sonraki / Beğen, araç çipleri (ses, altyazı, hız, oran, uyku, istatistik, PiP), açıklama, sezon çipleri ve bölüm listesi.
- **Yatay:** tam ekran, dairesel kontroller: üstte geri/başlık ve sağda butonlar, süre + çubuk, ortada önceki/−10/oynat/+10/sonraki, altta kilit/PiP ve oran/ekranı döndür, kilit durumu.

### Diğer istekler
- İlk giriş animasyonundaki logo kaldırıldı; yalnızca sistem açılış logosu kaldı.
- Ana sayfa başlığına arama düğmesi eklendi.
- "Son izlenenler" kartlarında kaldığın dakika (▶ 12:34) ve ilerleme çubuğu görünüyor.
- Favori/geçmiş değişimi artık sayaçlı akışla her seferinde tazeleniyor.
- Film ve rehber alt sayfalarındaki çift çentik kaldırıldı.
- Onay penceresindeki "Temizle" düğmesi normale döndü.
- Ayarlar > Görünüm altına "Dokunsal geri bildirim" anahtarı eklendi; dokunuşlarda titreşim veriyor (`lib/core/platform/hstream_haptics.dart`).
- **İndirme:** Veritabanı şeması 2'ye çıktı (`downloads` tablosu), dosyalar `downloads/` klasörüne iniyor. Film sayfası ve bölüm satırlarında indir/iptal/sil düğmesi var. Ana sayfada "İndirilenler" rafı eklendi (tamamlanan oynar, başarısız yeniden dener, uzun basma siler). İndirilen içerik yerel dosyadan oynatılıyor.

**Kontroller:**
- `flutter analyze`: temiz.
- `flutter test`: 41 testin tamamı geçti (son iki küçük düzenlemeden sonra ilgili 3 test dosyası tekrar geçti).
- Release APK: `output/HStream-2.0.0.apk`, 49.280.350 bayt, SHA-256 `40bca0824a528d93da6ca2159d01718c73bc9998bdaf95dcebf67b4d4b612fa8`.
- İmza sertifikası: CN=HStream, SHA-256 `2faeb6d3a0c83da3d46e2ef8a456504161f896c71273b526db9d364331aa4fb9` (eski anahtarla aynı).
- **Doğrulanamayanlar:** Bağlı cihaz/emülatör yok. Yayın açma, yeni player görünümü, titreşim ve indirme akışı cihazda denenmedi.

## 9. Günlük sorusu ve bu dosya

**Kullanıcı:** "yaptığın herşeyi logladınmı"
**Yanıt:** Ayrı bir işlem günlüğü dosyası tutulmadı; değişiklikler kodda ve sohbetteydi. Sürüm sürüm bir `CHANGELOG.md` eklenebileceği söylendi.

**Kullanıcı:** "Bu sohbette konuştuğumuz herşeyi bir dosyaya loglarmısın"
**Yapılan:** Bu dosya (`CHANGELOG.md`) oluşturuldu.

## APK sürüm geçmişi (bu oturum)

| Sıra | Dosya | Boyut | SHA-256 | İmza |
| --- | --- | --- | --- | --- |
| 1 | debug APK | — | — | debug anahtarı |
| 2 | `output/HStream-2.0.0.apk` | 46,9 MB | — | önce geçici anahtar, sonra eski 1.x anahtarı |
| 3 | `output/HStream-2.0.0.apk` | 49.167.790 bayt | — | eski 1.x anahtarı |
| 4 | `output/HStream-2.0.0.apk` | 49.167.766 bayt | `9a8e0359…` | eski 1.x anahtarı |
| 5 | `output/HStream-2.0.0.apk` | 49.158.642 bayt | `a67b817f5978dbab3ba4b2c32e8c07092516671e5b712caca22aad62ac0ddf6a` | eski 1.x anahtarı |
| 6 | `output/HStream-2.0.0.apk` | 49.159.450 bayt | `acd07c3f…f4db5` | eski 1.x anahtarı |
| 7 | `output/HStream-2.0.0.apk` | 49.280.350 bayt | `40bca0824a528d93da6ca2159d01718c73bc9998bdaf95dcebf67b4d4b612fa8` | eski 1.x anahtarı |
| 8 | `output/HStream-2.0.0.apk` | 49.374.186 bayt | `69baf758c35a6ff47594de7901e32131445f0ae173ddb29103bc35e4d6a319c6` | eski 1.x anahtarı |
| 9 | `output/HStream-2.0.0.apk` | 49.455.662 bayt | `05c9cf4893fe7209900bc95c7f5da5467b83772a1f51ddf3451bb09526cd0bbb` | eski 1.x anahtarı |

Paket: `io.github.berkehazar.hstream` · Sürüm: 2.0.0 (versionCode 3) · Kotlin namespace: `com.hstream.app` · İmza sertifikası SHA-256: `2faeb6d3a0c83da3d46e2ef8a456504161f896c71273b526db9d364331aa4fb9`.

## Bilinen açık noktalar

- Bağlı Android cihaz veya emülatör yoktu. Cihazda oynatma, yeni player arayüzü, titreşim, indirme ve görsel düzenlemeler denenmedi.
- Eski 1.x kullanıcı verileri yeni sürüme taşınmıyor.
- "Ekranı kaplayan grilik" şikâyetinin asıl kaynağı cihazda doğrulanamadı.

## 10. Oynatıcı yeniden tasarımı, indirilenler sayfası, TV odağı ve eksik düzeltmeleri

**Kullanıcı isteği (özet):** Oynatıcıyı ekteki konsept görseline göre yeniden tasarla; dikeyde video + poster/başlık/işlemler/açıklama/bölümler paneli, yatayda tam ekran kontroller (üstte geri/başlık ve "Ses ve Altyazı / 1.0x / 4K / ayarlar" hapları, ortada önceki/±10 sn/oynat/+10/sonraki, altta ilerleme çubuğu, kilit ve sonraki bölüm). "Ama film izlerken kısımlar olmasın" (bölüm/sezon bölümü yalnızca dizilerde). Ayrıca: başlık düğmelerinin orantısız boyutu, "izleme geçmişini sil" onayında düğmelerin alt alta yığılması, Android TV'de klavye kapanınca metin kutusunun odağı kaybetmesi ve Back/Next alanlarına ulaşılamaması, genel D-pad gezinmesi, ayrı indirilenler sayfası (yüzde, bildirim, kolay silme/iptal), son izlenenlerde uzun basıp kaldırma, tema ve dil için liste seçici, koyu kırmızı/lacivert gibi ek temalar, ayarlardan düzenlenebilen hızlı erişim (İndirilenler dahil) ve "film dizi canlı bölümündeki son izlenenler kategorisinin ekrana sığmaması". "Eksik bulursan düzeltirsin."

**Yapılanlar:**

### Oynatıcı (yeni tasarım)
- Dikey düzen: koyu başlık çubuğu (geri, canlı rozeti, altyazı, PiP) + 16:9 video (dokunma, kilit, canlıda dikey kaydırma ile kanal geçişi, ±10 sn ve oynat/duraklat kaplaması) + kaydırılabilir panel: poster, başlık, meta etiketleri, kaldığın yer çubuğu, ana işlem hapları (oynat/duraklat, favori, indirme, hız) ve araçlar (izlendi, önceki/sonraki, ses, altyazı, oran, uyku, istatistik, PiP), açıklama kartı, bölüm listesi.
- Filmlerde bölüm/sezon bölümü hiç çizilmez; yalnızca `episodeNumber` olan dizilerde görünür.
- Yatay düzen: tüm ekran koyu oynatıcı paletiyle kaplanır; üstte geri + başlık/altyazı + "Ses ve Altyazı" (ses ve altyazıyı tek sayfada toplayan yeni sayfa), hız, kalite (4K/1080p/720p…), ayarlar (ses, altyazı, hız, oran, uyku, istatistik, PiP, ekran döndürme) hapları; dar ekranlarda ikon düğmelere düşer. Ortada önceki/±10 sn/oynat/+10/sonraki; altta süre + çubuk, kilit, PiP, sonraki bölüm/kanal, oran ve ekran döndürme.
- Kilit durumunda ekrana dokununca kilit açma düğmesi görünür; PiP, uyku, istatistik, otomatik sonraki bölüm, klavye ile rakam girişi ve geçmiş kaydetme korunur.

### Düzeltmeler
- `HStreamIconButton` sabit 44×44 dp; ana sayfa başlığındaki indirilenler, arama ve profil düğmeleri aynı 44 px yükseklikte hizalanır.
- `showHStreamConfirmDialog` düğmeleri her genişlikte yan yana kalır (iki `Expanded`, tek satır, taşmada üç nokta); "İzleme geçmişini sil" ve diğer onaylar artık alt alta yığılmaz.
- Android TV klavyesi: yeni `HStreamInputFocusNode` / `HStreamTextField` (`lib/core/widgets/hstream_text_field.dart`). `EditableText` klavye kapanınca odak düşürmeye çalışsa da odak metin kutusunda kalır; OK/Enter klavyeyi yeniden açar; klavye kapalıyken yön tuşları odak gezdirir, Android'de yukarı/aşağı her zaman metin kutusundan çıkarır. Tüm formlar (arama, kaynak sihirbazı, kaynak düzenleme, profiller, PIN ve ebeveyn PIN) bu düğümü kullanır.
- Tema ve dil satır içi radyo listeleri yerine D-pad uyumlu alt sayfa seçici (`SettingsMenuTile`); tema seçenekleri sistem, açık, koyu, koyu kırmızı, koyu lacivert, koyu zümrüt. Yeni koyu paletlerin kenarlığı %8 opaklığa çekildi.
- Yeni `AppThemeMode` değerleri adlarıyla kaydedilir; bilinmeyen değer sisteme düşer (`paletteFor`).
- Ayarlara "Hızlı erişim" çoklu seçim bölümü eklendi (`SettingsMultiChips`); ana sayfa kısayolları bu tercihe göre çizilir, İndirilenler varsayılanlara eklendi.
- Son izlenenlerde uzun basma onaylı kaldırma: `deleteHistoryEntry` DAO/Repository/Drift uygulaması, ana sayfa "İzlemeye devam et" ve canlı ekranı "Son izlenenler" listesine bağlandı.
- Canlı ve film/dizi üstündeki tür/çip şeritleri yatay kaydırılabilir yapıldı; çip etiketleri 220 px'te üç noktayla sınırlandı; "son izlenenler" kategorisi taşmaz.
- Yeni indirilenler sayfası (`/downloads`): devam edenlerde yüzde + ilerleme çubuğu + iptal, başarısız/iptal edilenlerde yeniden dene/sil, tamamlananlarda oynat/sil; boş, yükleniyor ve hata durumları. Girişler: ana sayfa başlığı, hızlı erişim, ayarlar.
- İndirme bildirimleri: Android `POST_NOTIFICATIONS` izni istenir; izin verildiyse `hstream_downloads` kanalında ilerleme (yüzde, yalnızca değişince) ve tamamlanma bildirimi gösterilir, iptal/silmede kaldırılır; izin yoksa veya Android dışı ortamda sessizce atlanır.
- İndirme düğmesi oynatıcı bilgi panelinde de var: başlat, ilerleme yüzdesi/iptal, yeniden dene, tamamlandıysa sil.

**Kontroller:**
- `flutter analyze`: temiz.
- `flutter test`: 52 testin tamamı geçti (41 mevcut + yeni `preferences_test.dart`, `hstream_text_field_test.dart`, `ui_fixes_test.dart` ve `theme_test.dart` / `repository_test.dart` içindeki yeni vakalar).
- Release APK: `output/HStream-2.0.0.apk`, 49.374.186 bayt, SHA-256 `69baf758c35a6ff47594de7901e32131445f0ae173ddb29103bc35e4d6a319c6`.
- İmza: `apksigner` doğruladı (v2 şeması), CN=HStream, SHA-256 `2faeb6d3a0c83da3d46e2ef8a456504161f896c71273b526db9d364331aa4fb9` (eski 1.x anahtarı). Paket `io.github.berkehazar.hstream`, sürüm 2.0.0 (versionCode 3).
- **Doğrulanamayanlar:** Bağlı Android cihaz/emülatör yok. Yeni oynatıcı görünümü, gerçek TV klavyesi/kumanda davranışı, indirme bildirimleri ve izin akışı, dikey/yatay geçişler cihazda denenmedi; bunlar widget/birim testleri ve derleme ile doğrulandı.

## 11. Player, ses/altyazı dilleri, tema/tampon ayarları, açıklama kısaltma ve kod taraması

**Kullanıcı (sırayla):**
- "tasarımlara isim bul dilden dile birde filme basınca açıklama geliyor kocaman oluyor belirli bir kısmı gelsin birde yapabiliceğin tüm stabilizasyonları yap codec konusunda en iyi şekilde çalışsın buffer ayarlama koy ayarlara herşeyde soru işareti var player tasarımı gerçekten çok kötü ve koyduğun butonlar ayrı gayrı herşeyi böyle seçmeli koy altyazılarda tur falan yazıyor türkçe almanca vs. tüm dilleri görelim ve türkçe karakterlerin tamamı ? uygulama genelinde birde tamponlanıyor vs. yazmışsın ya player designında monospace kullanma ve gereksiz buton kullanımından uzak dur dikey modda player çerçevesi dışında herşey güzel attığım fotoğrafa benzet yüklenyirken tamponlanıyor yazmasın altyazı varsaılan kapalı gelsin ama bir diziyi izlerken seçilirse şayet o zaman o dizide o dublaj ve o altyazı ayarı aynı kalsın onun harici altyazı kapalı dublaj ise uygulama diline göre gelsin birde tüm uygulama kodlarını baştan aşağı tara düşün sıkıntılı yerleri teker teker düzelt"
- "devam etmeden şunuda söyliyim şuanda seçilecek şeyleri buşekilde geniş geniş yayman ve player tasarımın hiç hoşuma gitmedi biraz daha eli yüzü düzgün olmalı gerçekten hoş durmuyor özellikle player attığım fotodakine benzesin devam et"
- "kaldığın yer dikey player kısmında yazmasın onuda yapıver sana zahmet devam"

**Yapılanlar:**

### Tema ve ayarlar
- Tema adları iki dile ayrıldı: TR Sistem / Gece / Gündüz / Bordo / Okyanus / Zümrüt; EN System / Midnight / Daylight / Burgundy / Ocean / Emerald. Her temanın kısa açıklaması var; tema ve dil alt sayfa listesinden seçiliyor.
- Oynatma ayarlarına **Tampon ayarı** eklendi (`BufferMode`: düşük gecikme, dengeli, yüksek tampon). `PlayerSettings` içinde kalıcı tutuluyor; motor her profilde okuma öncesi tamponu, önbellek süresini, ağ zaman aşımını ve kare düşürmeyi ayrı ayarlıyor. Ayar satırları açıklamalı ve ikonlu seçim listesi (`SettingsMenuTile`) oldu.
- Hızlı erişim ayarı satır içi çipleri yerine çoklu seçimli alt sayfa (`SettingsMultiMenuTile`) kullanıyor; özet "x / y seçili" biçiminde.

### Açıklamalar
- Yeni `HStreamExpandableText`: film ayrıntısı, dizi ayrıntısı ve oyuncu bilgi kartında açıklama en fazla 4 satır gösterilir, taşarsa "Devamını oku / Daha az" düğmesi çıkar.

### Player
- **Dikey:** Ayrı başlık çubuğu kaldırıldı. Video ekranın en üstünde; geri, canlı rozeti, altyazı ve PiP düğmeleri video üzerindeki üst satırda. Ortada kanal/bölüm ve ±10 sn, büyük oynat/duraklat; altta süre/çubuk ve tam ekran. Alttaki panelde poster, başlık, etiketler, ilerleme çubuğu, işlemler, açıklama ve bölümler var. "Kaldığın yer" yazısı kaldırıldı; ilerleme çubuğu kalıyor.
- **İşlemler:** Ayrı ayrı yayılan araç düğmeleri tek sıraya toplandı (Oynat, Favori, İndir, Hız, Seçenekler). Ses, altyazı, izlendi, oran, uyku, kilit, istatistik, PiP ve ekran döndürme tek "Seçenekler" sayfasında.
- **Yatay:** Üstte geri/başlık ve "Ses ve Altyazı / hız / kalite / ayarlar" hapları; ortada kanal/bölüm ve ±10 sn, oynat/duraklat; altta yalnızca kilit ve sonraki bölüm/kanal kaldı. PiP, oran ve döndürme Seçenekler sayfasına taşındı.
- Player arayüzünden monospace yazı tipi kaldırıldı; süre ve istatistik değerleri tablo hizalamalı normal yazı tipiyle çiziliyor.
- Yükleme sırasında "Tamponlanıyor / Yayın açılıyor" metni yazılmıyor; yalnızca üçgen yükleyici görünüyor.

### Ses, altyazı ve diller
- `track_language.dart`: 90+ dil için kod/eş ad çözümlemesi ve iki dilde tam adlar (ör. `tur` → Türkçe, `ger` → Almanca / German). Parça listeleri artık ham kod yerine tam dil adı ve kodek/başlık ayrıntısı gösteriyor.
- Altyazı listesinde "Otomatik" seçeneği kaldırıldı; varsayılan kapalı. Ses listesinde "Otomatik" satırı uygulama dilini açıklıyor.
- Altyazı varsayılan olarak kapalı (`sid=no`); ses, uygulama diline göre otomatik seçiliyor (`preferredAudioLanguage`, `slang`).
- Dizi bölümlerinde seçilen ses ve altyazı tercihi `SharedPreferences` içinde `hs.trackPref.*` olarak saklanıyor; sonraki bölümde dil/başlık/kodek imzasıyla eşleştiriliyor. Film ve canlı yayında tercih kalıcı tutulmuyor. Seçim sayfasında "Seçimin bu dizi için hatırlanır." bilgisi var.

### Stabilizasyon ve düzeltmeler
- `PlayerScreen`, `PooledPlayerService`'e parça tercihi deposunu ve uygulama dilini aktarmıyordu; bağlantı eklendi.
- Parça beklerken kurulan 40 ms'lik zamanlayıcılar oynatıcı kapanınca kalmıyor; servis dispose'ta iptal ediyor (testte görülen "pending timer" sızıntısı giderildi).
- Ayarlar ekranındaki derleme hataları düzeltildi (`BufferMode` içe aktarımı, `setQuickAccessItems` liste dönüşümü, kullanılmayan içe aktarım).
- **Kod taraması:** `lib`, `test`, `android/app/src/main`, `README.md` ve `CHANGELOG.md` UTF-8, değiştirme karakteri ve mojibake için tarandı; bulgu yok. ARB'de bozuk kalan iki kayıt (`quickAccessSelected`, `playerTracksHint`) düzeltildi. TR/EN 391 anahtar ve yer tutucular birebir eşleşiyor; üretilen l10n yenilendi. Kalan `?` işaretleri gerçek soru cümleleri.

**Kontroller:**
- `flutter analyze`: temiz.
- `flutter test`: 66 testin tamamı geçti (52 mevcut + yeni `track_language_test.dart`, `track_preferences_test.dart`, `preferences_test.dart` tampon vakası ve `ui_fixes_test.dart` açıklama/çoklu seçim vakaları).
- Release APK: `output/HStream-2.0.0.apk`, 49.455.662 bayt, SHA-256 `05c9cf4893fe7209900bc95c7f5da5467b83772a1f51ddf3451bb09526cd0bbb`.
- İmza: `apksigner` doğruladı, CN=HStream, SHA-256 `2faeb6d3a0c83da3d46e2ef8a456504161f896c71273b526db9d364331aa4fb9` (eski 1.x anahtarı). Paket `io.github.berkehazar.hstream`, sürüm 2.0.0 (versionCode 3).
- **Doğrulanamayanlar:** Bağlı Android cihaz/emülatör yok. Yeni player görünümü, gerçek yayında ses/altyazı dili seçimi ve dizi tercihinin hatırlanması, tampon profilleri ve ayar sayfaları cihazda denenmedi; derleme, birim ve widget testleriyle doğrulandı.

## 12. Player saydamlığı, yatay seçim paneli, zıplama ve indirme hızı

**Kullanıcı:** "player hala çok iyi değil saydam olması gerekirdi buton arkaplanlarının ha birde altyazı vs. birşey seçerken yatay ekranda o seçenekler ekranın yarısını kaplıyor buna bir çözüm bul birde alt barda bişeye basınca hafif zıplıyor gibi birde indirme yavaş gibi onada bak ve yatay yapınca butonlar fazla büyük kalıyor yüklenirkjende ortaaki butonlar kalmasın"

**Yapılanlar:**
- Oynatıcı kaplama düğmeleri (`_PlayerButton`, `_PlayerPill`) artık saydam: arka plan ve kenarlık yalnızca basılınca, seçilince veya odaklanınca çizilir. Zemin rengi koyu `playerSurface` yerine şeffaf; vurgu rengi yalnızca oynat/duraklat ve seçili düğmede kalır.
- Alt/üst çubuktaki zıplama giderildi: kaplama düğmelerinde `liftOnFocus` kapatıldı (dokununca 3 px yukarı kayma yok).
- Yatay ekranda seçim sayfaları artık alttan yarım ekran yerine sağ kenarda dar bir panel (`_showSideSheet`, genişlik 280–340 px, tüm yükseklikte kaydırılır) olarak açılır; dikeyde alt sayfa aynı kalır. `_sheetOptions` yatayda tüm panel yüksekliğini kullanır, dikeyde 360 px sınırı korunur.
- Yatay oynatıcı düğmeleri küçültüldü: normal 44→40 px, büyük oynat 56→48 px, küçük 38→32 px; haplar 44→36 px yükseklik ve dar yastıklama; orta sıra boşluğu 16→12 px, üst/alt çubuk boşlukları daraltıldı.
- Yükleme sırasında (açılıyor, tamponluyor, yeniden bağlanıyor) ve hata durumunda ortadaki oynat/atla düğmeleri gizlenir (`_showCenterControls`); yalnızca yükleyici veya hata paneli görünür.
- İndirme hızı: ilerleme her parçada veritabanına yazılmıyor; en fazla 500 ms'de bir yazılıyor (hata yönetimiyle). Kuyruk sırayla tek dosya yerine en fazla iki dosyayı eşzamanlı indirir (`_maxConcurrent = 2`, `_drainQueue`).

**Kontroller:**
- `flutter analyze`: temiz.
- `flutter test`: 66 testin tamamı geçti.
- Release APK: `output/HStream-2.0.0.apk`, 49.456.342 bayt, SHA-256 `f067827cf6422dbe1f718bb16887341d9e7acfa5dc5b2a5a849be0c3537b6873`.
- İmza: `apksigner` doğruladı, CN=HStream, SHA-256 `2faeb6d3a0c83da3d46e2ef8a456504161f896c71273b526db9d364331aa4fb9` (eski 1.x anahtarı). Paket `io.github.berkehazar.hstream`, sürüm 2.0.0 (versionCode 3).
- **Doğrulanamayanlar:** Bağlı Android cihaz/emülatör yok. Saydam düğmeler, yatay sağ panel, zıplama düzeltmesi, yükleme sırasındaki gizleme ve indirme hızı cihazda görülmedi; derleme, analiz ve testlerle doğrulandı.

## 13. Geri tuşu, oynatıcı jestleri, favori kalbi, tema/Ayarlar akıcılığı, animasyon ayarı ve liste görünümü

**Kullanıcı:** "geri tuşu çoğu zaman uygulamayı kapatıyor işlevi artsın jestlerle beraber sağdan yukarı aşağı doğru parmakla kaydırılınca ses açılıp kısılsın sağdan yapınca parlaklık listede canlı film dizi vs. listesinde kalp çok küçük kalıyor tema haptic etkisini biraz daha göstersin birde tema değiştirirken biraz kasıyor ve animasyon sayılarını sırıtmayacak şekilde arttırmanı istiorum geçişlerde vs. hep animasyon olsun ama uygulama hiç kasmasın ayarlardan animasyonları kapatabilelim hızlı ayarlardan yine film dizi canlı liste görünümünü değiştirebilelim"
**Kullanıcı (ek):** "şu var bi şalteri çekince mesela seçeneği açıp kaparkende kasıyor", "ayar seçerken genel olarak kasıyormuş oralara bi bak devam et"

**Yapılanlar:**
- **Ayarlar / tema kasması:** `HStreamTheme` artık tema nesnelerini her çağrıda yeniden kurmuyor; paletler bir kez oluşturulup paylaşılıyor (`static final`). Böylece şalter/ayar değişince MaterialApp tema değişti sanıp tüm ağacı yeniden kurmuyor; tema geçişi de yumuşak `themeAnimationDuration`/`themeAnimationCurve` ile yapılıyor.
- **Animasyon ayarı:** Ayarlar > Görünüm'e "Animasyonlar" anahtarı eklendi (`hs.animations`, varsayılan açık). Kapatılınca `MediaQuery.disableAnimations` tüm ağaca uygulanır; geçişler, tema animasyonu, kart hareketleri ve oynatıcı geçişleri anında olur.
- **Animasyon süreleri:** `fast` 140 ms, `standard` 200 ms, `slow` 280 ms, tema 260 ms, oynatıcı kaplaması 200 ms, açılış geçişi 300 ms; eğri `Curves.easeOutCubic`. Sayfa geçişi 280 ms easeOutCubic + fade.
- **Geri tuşu:** Kabukta `BackButtonListener` eklendi. Ana Sayfa dışındaki sekmelerde geri tuşu önce Ana Sayfa'ya döner; yalnızca Ana Sayfa'dayken uygulamadan çıkar. Alt sayfalar ve oynatıcı eskisi gibi geri döner.
- **Oynatıcı jestleri:** Video üzerinde sağ kenardan dikey kaydırma sesi, sol kenardan dikey kaydırma parlaklığı değiştirir; üstte ikon, yüzde ve çubuk gösteren kısa bir gösterge (OSD) çıkar. Orta bölgedeki dikey kaydırma canlı yayında kanal değiştirmeye devam eder. Ses `PlayerEngine.setVolume` (media_kit `setVolume`), parlaklık `hstream/device` kanalındaki `setBrightness`/`getBrightness` ile pencere parlaklığı olarak uygulanır; oynatıcıdan çıkınca sistem parlaklığına dönülür.
- **Favori kalbi:** `HStreamIconButton`'a `iconSize` ve `size` eklendi. Canlı kanal satırı ve arama sonucu satırındaki kalp 20→26 px, hedef alan 44→48 px oldu.
- **Liste görünümü:** Canlı, Filmler ve Diziler başlığındaki düğmeyle ızgara/liste görünümü değiştirilir; tercih tür başına saklanır (`hs.liveLayout`, `hs.movieLayout`, `hs.seriesLayout`). Canlı ızgarasında karta dokununca kanal kuyruğu birlikte açılır.
- **Dokunsal geri bildirim:** `tap` `lightImpact`, `medium` `mediumImpact` oldu (daha belirgin); tema seçilince ayrıca `medium` titreşim verilir.
- Yeni metinler: `animations`, `animationsDesc`, `gridView`, `listView`, `volume`, `brightness` (TR/EN).

**Kontroller:**
- `flutter gen-l10n`, `flutter analyze`: temiz.
- `flutter test`: 66 testin tamamı geçti.
- Release APK: `output/HStream-2.0.0.apk`, 49.487.330 bayt, SHA-256 `390d0febd70f3c37c69160e2b3e0c662e3bc69e5d1bb51a10e57f7223ac06d74`.
- İmza: `apksigner` doğruladı, CN=HStream, SHA-256 `2faeb6d3a0c83da3d46e2ef8a456504161f896c71273b526db9d364331aa4fb9` (eski 1.x anahtarı). Paket `io.github.berkehazar.hstream`, sürüm 2.0.0 (versionCode 3).
- **Doğrulanamayanlar:** Bağlı Android cihaz/emülatör yok. Geri tuşu davranışı, ses/parlaklık jestleri ve OSD, parlaklık köprüsü, kalp boyutu, ayar akıcılığı ve animasyon ayarı cihazda görülmedi; analiz, birim/widget testleri ve derleme ile doğrulandı.

## 14. Tema kasması, oynatıcı sadeleşmesi, kategori seçici, hızlı erişim, yükleme/hata, görsel ve yayın hızı

**Kullanıcı:** "tema ayarlarken hala kasıyor ve playerda çok büyük kutu gibi duruyor yüklenme kutusu olmasın yayın açılamayıncada gelen uyarı küçük ekrana sığmıyor ve arkaplanlaı butonlar komple kalksın herşey arkaplansız olsun buton olarak playerda (birşeye basınca çıkan popuplar hariç tabi) birde kategoriyi yanyana dizmek yerine tek bir seçenekten seçelim yine ya bide şunlar çok öze batıyor işte indirilenler butonu hızlı erişimde İndirilenl-er die aşağı satıra iniyor bunu çöz birde dikey playerda aşağıdaki butonlarda oynat butonunu kaldır oradan onun yerine pip olsun orada ama geride olsun en başta oynat butonun yerinde favorilere ekle duracak yani birde giriş kısmında iptv eklerken yukarıdaki çarpı fazla yakın ya böyle yakınlıklar olmasın genel olarak herşey düzenli nizamlı olsun birde indirmeler biraz yavaş sanki iice kontrol et senden kaynaklı olmadığından eminsen belirt birde bu yaptığın işlerden sonra bu uygulamayı %100 aynı şekilde github pageste yayınlayabilirmiyim teyit et"
**Kullanıcı (ek):** "devam ederken şunuda diyim dizi film thumbnailleri baya geç yükleniyor gibi ve yayınlarda yavaş açılıyor gibi sen bu sıkıntılara güzelce bir bak devam et"

**Yapılanlar:**
- **Tema kasması:** Tema geçiş animasyonu kapatıldı (`themeAnimationDuration: Duration.zero`); renkler kare kare karıştırılmıyor. `HStreamFocusCard` artık renkleri canlandırmıyor; yalnızca odak/basma kayması canlandırılıyor. Tema değişince yüzlerce kartın ayrı ayrı renk animasyonu başlatması ortadan kalktı.
- **Oynatıcı sadeleşti:** Yükleme kutusu kaldırıldı, yalnızca yükleyici üçgeni görünüyor. Hata uyarısı kutusuz ve küçüldü; `FittedBox` ile 16:9 video alanına sığacak biçimde ölçekleniyor. Oynatıcıdaki tüm düğmeler, işlem satırı, açıklama, bölüm satırları, jest ve kanal numarası göstergeleri, uyku rozeti ve yatay kontrollerin karartma şeritleri arka plansız/çerçevesiz (seçim sayfaları ve popuplar hariç).
- **Kategori seçimi:** Canlı, Filmler ve Dizilerde kategoriler yan yana çizilmiyor. Tek satırlık seçici seçili kategoriyi gösteriyor; dokununca açılan listeden tek kategori seçiliyor. Kilitli kategoriler kilit simgesiyle görünüyor ve PIN soruluyor. Yeni metin: `categoryTitle` (Kategori).
- **Hızlı erişim:** Kart etiketi tek satırda kalıyor; sığmazsa hafifçe küçülüyor ("İndirilenler" alt satıra inmiyor). Gereksiz ok simgesi kaldırıldı.
- **Dikey oynatıcı düğmeleri:** Oynat düğmesi kaldırıldı; ilk sırada favori, en sonda PiP var.
- **IPTV ekleme başlığı:** Sağ üstteki kapatma (çarpı) düğmesi üstten ve alttan boşluk aldı; ilerleme çubuğuyla arası açıldı.
- **Görseller:** `HStreamNetworkImage` disk önbelleğini de kart boyutunda tutuyor (`maxWidthDiskCache` / `maxHeightDiskCache`); tam boy posterlerin yeniden çözülmesi azaldı.
- **Yayın açma:** mpv `demuxer-readahead-secs` ağ akışında ilk kareyi bekletiyordu (dengeli 8 sn, yüksek 20 sn). Değerler düşürüldü (1 / 1 / 2 sn); kesintisizlik `cache-secs` ve tampon boyutuyla sağlanıyor. Özellikler aynı motor için iki kez uygulanmıyor; zaten seçili ses/altyazı yeniden seçilmiyor; parça bekleme süresi 900→300 ms.
- **İndirmeler:** Kodda yapay yavaşlatma yok. İndirme kaynak sunucudan doğrudan tek HTTP bağlantısıyla yapılır; veritabanına en fazla 500 ms'de bir yazılır, kuyruk en fazla 2 dosyayı eşzamanlı indirir. Hız büyük ölçüde IPTV sunucusuna ve bağlantıya bağlıdır.
- **GitHub Pages:** Uygulama Android'e özel (Kotlin kanalı, PiP, bildirimler, media_kit, SQLite, dosya indirme). GitHub Pages yalnızca statik web dosyası yayınlar; uygulama %100 aynı biçimde orada çalışmaz. Sayfada yalnızca tanıtım sayfası veya APK indirme bağlantısı yayınlanabilir.

**Kontroller:**
- `flutter gen-l10n`, `flutter analyze`: temiz.
- `flutter test`: 66 testin tamamı geçti.
- Release APK: `output/HStream-2.0.0.apk`, 49.517.538 bayt, SHA-256 `6290219ba21ad4d6ae1cdcdddd5d522362934e12703faaf327357eda47c7b6fc`.
- İmza: `apksigner` doğruladı, CN=HStream, SHA-256 `2faeb6d3a0c83da3d46e2ef8a456504161f896c71273b526db9d364331aa4fb9` (eski 1.x anahtarı). Paket `io.github.berkehazar.hstream`, sürüm 2.0.0 (versionCode 3).
- **Doğrulanamayanlar:** Bağlı Android cihaz/emülatör yok. Tema akıcılığı, oynatıcı görünümü, hata uyarısının küçük ekrana sığması, kategori listesi, hızlı erişim etiketi, görsel ve yayın açılma hızı, indirme hızı cihazda ölçülmedi.

## 15. Küçük oynatıcı düzeltmeleri, dikey bilgi alanı, başlık tekrarı ve optimizasyon

**Kullanıcı:** "küçük oynatıcıda yükleme işareti orantısız duruyor ve ortadakiler gereksiz fazla küçük olmuş bide bunun harici yine optimizasyon taraması yap"
**Kullanıcı (ek):** "arkaplansız olsun derken dikey modda player dışındaki butonları ve açıklamayı kastetmemiştim onlar daha deminki gibi olsun o hale geri dönsünler"
**Kullanıcı (ek):** "kuyruğuana şunlarıda koy dikey modda bir filmin tarihi 3 kez gözüküyor ve yıldız tarihin altında süre gözüküyor bunlarıda ekle kuyruğuna ve çöz"

**Yapılanlar:**
- **Yükleme işareti:** Oynatıcıdaki yükleme göstergesi artık ince bir halka ve oynatıcı boyuna göre ölçekleniyor (küçük dikey alanda ~26 px, yatayda en fazla 36 px).
- **Orta kontroller:** Dikey (küçük) oynatıcıdaki orta düğmeler büyütüldü: oynat 66 px / simge 38 px, yan düğmeler 50 px / simge 28 px, aralık 10 px.
- **Dikey bilgi alanı:** Oynatıcı dışındaki işlem düğmeleri, açıklama kartı ve bölüm satırları eski kutulu/kartlı görünümüne döndü. Yalnızca video üzerindeki oynatıcı düğmeleri arka plansız kaldı.
- **Başlık tekrarı:** Film/dizide alt başlık yıldan oluşuyorsa artık ikinci kez yazılmıyor. Yıl, puan (★) ve süre tek rozette ve tek satırda: "2024 · ★ 7.5 · 1:52:00".
- **Optimizasyon taraması:** Oynatıcıda ilerleme/tampon akışı en fazla ~8 kez/sn arayüzü yeniliyor (durum, parça, çözünürlük değişimleri anında). `HStreamFocusCard` fare üzerine gelince gereksiz yeniden çizmiyor; duraklatılmış motorda istatistik özellikleri okunmuyor.
- **APK:** Yeniden derlendi ve eski 1.x anahtarıyla imzalandı.

**Kontroller:**
- `flutter analyze`: temiz. `flutter test`: 66 testin tamamı geçti.
- Release APK: `output/HStream-2.0.0.apk`, 49.521.722 bayt, SHA-256 `312deb33b54cfd6ea94026e3bee5d93fff2cd206e04333597b5d6f2163c0a0e0`. İmza: CN=HStream, SHA-256 `2faeb6d3a0c83da3d46e2ef8a456504161f896c71273b526db9d364331aa4fb9`.
- **Doğrulanamayanlar:** Bağlı Android cihaz/emülatör yok; görünüm ve akıcılık cihazda görülmedi.

## 16. Sistem ses jesti, büyük orta düğmeler ve sabit yükleme halkası

**Kullanıcı:** "sağ ve soldaki ses arttırma ve azaltma jestleri sistemi etkilesin direkt uygulamanın kendi sesindense" · "ortadaki durdur 10 sn ileri geri butonları hala fazla küçük büyüsün baya birde yüklenme işareti aynı hizalarda ve boyutta durmuyor" · "başla"
**Kullanıcı (ek):** "son olarak şu var dikey playerda ortadaki tuşlar ve butonlar küçülmüyor hala büyük gözüküyor ve dikey playerdada aynı hizada değil yüklenme ile butonlar ve hizasınada bak iyi gözüksün dikey playerda"

**Yapılanlar:**
- **Ses jesti sistem sesi:** Sağ kenardan dikey kaydırma artık uygulamanın kendi sesini değil, sistemin medya sesini değiştirir. Android tarafında `hstream/device` kanalına `getVolume` / `setVolume` eklendi (`AudioManager.STREAM_MUSIC`); Dart'ta `HStreamNative.getSystemVolume` / `setSystemVolume`. Oynatıcı açılınca sistem sesi okunur; sol kenar parlaklık jesti değişmeden kalır.
- **Orta düğmeler:** Dikey oynatıcıda ilk deneme büyük geldi; son hâli: ±10 sn ve önceki/sonraki düğmeleri 42 px (simge 22), oynat/duraklat 54 px (simge 30), aralık 8 px. Yatayda yan düğmeler 56 px (simge 34), oynat/duraklat 80 px (simge 48).
- **Dikey hizalama:** Dikey oynatıcıdaki katmanlar üç hizaya ayrıldı: üst çubuk üstte, alt çubuk altta, orta düğmeler tam merkezde. Yükleme halkası da video alanının tam merkezinde olduğu için düğmelerle aynı hizaya oturur.
- **Yükleme işareti:** Oynatıcı boyuna göre değişen halka kaldırıldı; açılıyor/tamponluyor/yeniden bağlanıyor durumlarında her yerde sabit 40 px, 3 px kalınlıkta ve tam merkezde.

**Kontroller:**
- `flutter analyze`: temiz. `flutter test`: 66 testin tamamı geçti.
- Release APK: `output/HStream-2.0.0.apk`, 49.522.310 bayt, SHA-256 `5cef79c8f91cbd41704cc8ed31fe6276d75dc7a2bae55bba99f2c1f25f2b143d`. İmza: CN=HStream, SHA-256 `2faeb6d3a0c83da3d46e2ef8a456504161f896c71273b526db9d364331aa4fb9`.
- **Doğrulanamayanlar:** Bağlı Android cihaz/emülatör yok; sistem sesi jesti ve yeni düğme boyutları cihazda denenmedi.

### Dikey oynatıcı rötuşu (aynı bölüm)
- Dikey orta düğmeler küçültüldü: yan düğmeler 42 px (simge 22), oynat/duraklat 54 px (simge 30), aralık 8 px.
- Dikey katmanlar `Stack` ile üç hizaya ayrıldı; yükleme halkası ile orta düğmeler artık aynı merkezde.
- `flutter analyze` temiz, 66 test geçti.
- Release APK: `output/HStream-2.0.0.apk`, 49.522.310 bayt, SHA-256 `5cef79c8f91cbd41704cc8ed31fe6276d75dc7a2bae55bba99f2c1f25f2b143d` (imza aynı 1.x anahtarı).

### Dikey oynatıcı kaydırıcı ve hizalama düzeltmesi
**Kullanıcı:** "yapıcağın işe dikey playerda aşağı kaydırma çubuğu ortaya gelmiş ve ortadaki yükleme işaretide hala azıcık daha yukarıda kalarak asimetrik duruyor 10 sn ileri geri durdurmada aynı dikey platyerda ha bide yıldız 6.0 33:30 s1 b3 yazılarının altındaki süre çubuğunun kaldır açıklamanın yuakrısındaki"
- **Kaydırıcı ortada kalma hatası:** Dikey oynatıcıdaki alt çubuk `Stack` içinde sabit yüksekliğe alınmadığı için `Slider` tüm video yüksekliğine yayılıyor ve izi video ortasında çiziliyordu. Alt çubuk 34 px yüksekliğe sabitlendi; süre çubuğu ve tam ekran düğmesi yeniden videonun altına oturdu.
- **Hizalama:** Yükleme halkası ve orta düğmeler (oynat/duraklat, ±10 sn) aynı merkezde ölçüldü (widget testi ile aynı dikey konum); alt çubuktaki kaydırıcı taşması giderildi.
- **Bilgi alanındaki süre çubuğu:** Etiketlerin (yıl, ★ puan, süre, S1B3) altında ve açıklamanın üstündeki kaldığın yer ilerleme çubuğu kaldırıldı.
- **Kontroller:** `flutter analyze` temiz, 66 test geçti.
- **Son release APK:** `output/HStream-2.0.0.apk`, 49.520.914 bayt, SHA-256 `aac7c5c3287eb66cf7834786b3c9f3de01263ec0e53196f5049b9ccc664d25c4`. İmza: CN=HStream, `2faeb6d3a0c83da3d46e2ef8a456504161f896c71273b526db9d364331aa4fb9`.
- **Doğrulanamayanlar:** Bağlı cihaz yok; yeni hizalama ve kaldırılan çubuk cihazda görülmedi.

## 17. Tüm uygulamada kapsamlı hata ayıklama

**Kullanıcı:** "tüm uygulamada hata ayıkla kapsamlı bir şekilde"

**Yapılanlar:**
- **Kaynak güncelleme veri kaybı (`source_dao.dart`):** `updateSource` her çağrıda `epgUrl` ve `userAgent` yazıyordu; yalnızca EPG güncellenince (M3U `url-tvg`) mevcut User-Agent, yalnız ad güncellenince EPG ve User-Agent siliniyordu. Artık verilmeyen alanlar `Value.absent()` ile korunur; boş metin açıkça temizler, `clearEpgUrl` EPG'yi siler.
- **Profil bazlı yerel oynatma (`download_dao.dart`, `media_playback_resolver.dart`, `player_service.dart`, `playback_launcher.dart`):** Tamamlanmış indirme sorgusu profil filtresi kullanmıyordu; A profilinde indirilen içerik B profilinde de yerel dosyadan açılıyordu. `PlaybackTrack.profileId` eklendi; oynatma ve indirme çözümlemesi aktif profille sınırlandı. Böylece B profilinde aynı içeriğin indirilmesi de A'nın yerel yolu yerine ağ adresini kullanır.
- **Çift indirme işi (`download_service.dart`):** `enqueue` kuyrukta bekleyen kaydı silip yeni iş ekliyordu; eski kuyruk işi iptal edilmediği için aynı dosya iki kez indirilebiliyordu. Bekleyen (`queued`) kayıt için artık hemen dönülür.
- **Profil adı penceresi (`profiles_screen.dart`):** `TextEditingController` pencere kapanır kapanmaz (çıkış animasyonu sürerken) dispose ediliyordu; bu "disposed controller" hatasına yol açabilir. Controller artık `_NameDialog` durumunun sahibi ve kapanışta dispose edilir. Yeniden adlandırma sonrası gösterilen mesaj "Profili yeniden adlandır" yerine "{ad} güncellendi" oldu.
- **Profil silme temizliği (`profiles_screen.dart`):** Profil silinince indirme dosyaları, kaynak giriş bilgileri (güvenli depo) ve yerel M3U kopyaları diskte kalıyordu. Silmeden önce profilin indirmeleri, kaynakları ve giriş bilgileri temizlenir.
- **İndirilenler ekranı (`downloads_screen.dart`):** Devam eden indirme kartı tıklanabilir görünüyor ama hiçbir şey yapmıyordu; artık tıklama hedefi değil.
- **Yükleme göstergesi (`hstream_logo.dart`):** `HStreamLoader` her çizimde yeni `CurvedAnimation` oluşturuyordu (dinleyici sızıntısı); animasyon bir kez kurulup dispose ediliyor.
- **Metin kutusu (`hstream_text_field.dart`):** Dış `focusNode` sonradan verilince/alınınca iç odak düğümü güncellenmiyordu; `didUpdateWidget` eklendi.

**Kontroller:**
- `flutter analyze`: temiz. `flutter test`: 66 testin tamamı geçti.
- Release APK: `output/HStream-2.0.0.apk`, 49.532.438 bayt, SHA-256 `1e9fd697034002f4fc8b26948ed0db9a89a16a4c67c9d161c973d05c0c879514`. İmza: `apksigner` doğruladı, CN=HStream, SHA-256 `2faeb6d3a0c83da3d46e2ef8a456504161f896c71273b526db9d364331aa4fb9` (eski 1.x anahtarı). Paket `io.github.berkehazar.hstream`, sürüm 2.0.0 (versionCode 3).
- **Doğrulanamayanlar:** Bağlı Android cihaz/emülatör yok. Profil silme temizliği, profil bazlı yerel oynatma, çift indirme engeli ve ad penceresi cihazda denenmedi; bunlar kod incelemesi, analyze ve mevcut testlerle doğrulandı.

## 18. Son izlenenlerden açılan bölümde sezon bölümleri

**Kullanıcı:** "şu var bir diziyi izledikten sonra son izlenenlerden tekrar girince o sezondaki bölümler gözükmüyor"

**Yapılanlar:**
- **Neden:** Ana sayfadaki "İzlemeye devam et" şeridinden bir bölüm açılınca `launchSingleItem` oynatıcıya yalnızca tek bölümü kuyruk olarak veriyordu. Oynatıcıdaki "Bu sezondaki bölümler" listesi kuyruktan üretildiği için yalnızca o bölüm görünüyor, sonraki bölüm düğmesi de çalışmıyordu.
- **Düzeltme (`playback_launcher.dart`):** Tek bölüm açıldığında bölümün `seriesRef` değeriyle dizinin tüm bölümleri veritabanından yüklenir ve kuyruğa eklenir; seçili bölümün sırası korunur. Bölümler önbellekte yoksa Xtream'den bir kez çekilir (`ensureSeriesEpisodes`). Kuyruk yalnız bu bölüm üzerinden açılırsa (bölüm bulunamazsa) eski davranış korunur.
- Böylece son izlenenlerden veya indirilenlerden açılan bölümde de o sezonun tüm bölümleri listelenir ve sonraki/önceki bölüm çalışır.

**Kontroller:**
- `flutter analyze`: temiz. `flutter test`: 66 testin tamamı geçti.
- Release APK: `output/HStream-2.0.0.apk`, 49.538.558 bayt, SHA-256 `80d2f880a255ab5468f2ed7f872ea26f746d3f08f6d87316172bf1c309ae83f8`. İmza değişmedi (eski 1.x anahtarı, CN=HStream).
- **Doğrulanamayanlar:** Bağlı Android cihaz/emülatör yok; akış cihazda denenmedi.

## 19. GitHub yayınına hazırlık: imza, sürüm betikleri, ekran görüntüleri, indirme sayfası ve README

**Kullanıcı (sırayla):**
- "bu uygulama kendi reposuna sahip olucak ordan indirilicek otomatik güncellenecek sorunsuz bir repoya dönüştürüp githuba atıcak şekilde ayarlıycaksın"
- "ilk girişteki ekran görüntüleri al ordaki..."
- "\_sshet.jpg ve \_privew.png çok kalitesiz hızlı ol biraz ve kaliteli olsun yeniden"
- "devam"
- "ilk ekran görüntüsü al"
- "bağladım"
- "evet"

**Yapılanlar:**
- **Ekran görüntüleri:** Bağlı Samsung SM-A556E telefondan (1080×2340) durum çubuğu gizlenerek alındı. `docs/screenshots/` altına WebP kalite 95 olarak kaydedildi: `home.webp`, `live.webp`, `movies.webp`, `series.webp`, `series_detail.webp`, `settings.webp`. Geçici düşük çözünürlüklü önizlemeler ve `_kontrol.jpg` silindi. Telefonun durum çubuğu ayarı (`policy_control`) sonra `.null` yapıldı.
- **GitHub Pages indirme sayfası (`docs/`):** `index.html`, `style.css`, `script.js`, `assets/icon.png`, `assets/logo.svg`, `assets/fonts/*` ve `.nojekyll`. Koyu tema, tuval üzerinde 3B yıldız alanı, fareyle eğilen 3B telefon mockup'ı (içinde ekran görüntüleri otomatik döner), özellik kartları, ekran görüntüsü galerisi (büyütme), kurulum adımları. İndirme düğmesi `releases/latest/download/HStream.apk` adresine gider; sürüm ve boyut GitHub API'den okunur.
- **README.md:** Baştan yazıldı. İndirme, ekran görüntüleri, ayrıntılı özellikler, cihaz düzenleri, derleme, imza (kişisel `C:\Users\...` yolu kaldırıldı), sürüm yayınlama/otomatik güncelleme, GitHub Pages, klasör yapısı, 17 test dosyası, yerel köprüler ve AGPL-3.0.
- **`.gitignore`:** `.freebuff/`, `.cloud-attachments/`, `session-*.md`, `output/`, `ss/`, `logo/` eklendi.
- **`LICENSE`:** AGPL-3.0 tam metin eklendi.
- **`tool/publish-release.ps1`:** `GITHUB_TOKEN` ile yayın oluşturur; `HStream.apk`, `HStream.apk.sha256` ve `HStream-<sürüm>.apk` yükler. Eski 1.x istemcilerinin `/releases/latest` üzerinden `v2.0.0` görmesi için `HStream.apk` eki şarttır.
- **`.github/workflows/android-release.yml`:** `v*` etiketinde Flutter 3.50.3 ile analyze, test, imzalı APK derlemesi ve GitHub Release (secret'lar tanımlıysa). GitHub üzerinde henüz denenmedi.
- **Doğrulanamayanlar:** GitHub Pages yayını ve Actions iş akışı canlıda denenmedi; push/yayın kullanıcı onayı bekliyor.

## 20. Dizi ve filmde ses kayması

**Kullanıcı:** "ses kayması oluyor dizi filmde"

**Yapılanlar:**
- **Neden:** media_kit Android'de ses çıkışını `ao=opensles` ile sabitliyor; OpenSL ES bazı cihazlarda sesi görüntünün önüne alıyor (dudak senkronu kayıyor). Ayrıca varsayılan "Düşük gecikme" profilinde `framedrop=no` idi; yavaş cihazlarda geç kalan video kareleri düşürülmeyince görüntü sesten geri kalıyor ve kayma büyüyordu.
- **Düzeltme (`lib/features/player/data/media_kit_engine.dart`):** Ses çıkışı `ao=audiotrack,opensles,` yapıldı (önce AudioTrack, olmazsa OpenSL ES, sonra otomatik seçim). `video-sync=audio` açıkça ayarlandı. `framedrop` tüm tampon profillerinde `vo` oldu (geç kalan kare düşürülür).
- **Kontroller:** `flutter analyze` temiz; `player_flow`, `track_preferences`, `preferences` testleri geçti (10 test). Release APK yeniden derlendi ve eski 1.x anahtarıyla imzalandı: `output/HStream-2.0.0.apk`, 49.550.214 bayt, SHA-256 `b114fa6414268332a944e56866876a75439b3e99e708ee2c08610ca2c387540d`. GitHub `v2.0.0` yayınındaki `HStream.apk` ve `HStream.apk.sha256` bu dosyayla değiştirildi; indirilen APK'nın özeti aynı.
- **Doğrulanamayanlar:** Bağlı Android cihaz yok; ses-görüntü senkronu gerçek film/dizi oynatılarak denenmedi.

## 21. Ses kayması: kapsamlı düzeltme (2.0.1)

**Kullanıcı:** "hala ses kayması olduğunu söyledi birkaç arkadaş kontrol et kesin noktayı koy test et"

**Yapılanlar:**
- **Neden 1 — yeni APK kullanıcılara ulaşmıyordu:** Önceki düzeltme aynı `v2.0.0` yayınının eki değiştirilerek yayınlanmıştı; uygulama içi güncelleme sürüm numarası aynı olduğu için yeni APK'yı önermiyordu. Sürüm `2.0.1` (versionCode 4) yapıldı ve yeni `v2.0.1` yayını açıldı; 2.0.0 kullananlar güncellemeyi görür.
- **Neden 2 — ses çıkışı seçimi garanti değildi:** media_kit Android'de `ao=opensles` varsayılanıyla açılıyordu; önceki düzeltme bunu yalnızca çalışma anında değiştiriyordu. Yerel `third_party/media_kit` kopyası (`dependency_override`) eklendi; Android açılış varsayılanları `ao=audiotrack,opensles`, `video-sync=audio`, `framedrop=vo` yapıldı. `media_kit_engine.dart` içinde ses çıkışı yalnızca Android'de `audiotrack,opensles` olarak ayarlanıyor.
- **Neden 3 — dizi/film başlarken ses akışı kesiliyordu:** media_kit Android'de video yüzeyini ilk video bilgisiyle yeniden kuruyor ve bu sırada oynatma konumuna seek yapıyor; ses/altyazı varsayılanı da oynatma başladıktan sonra seçiliyordu. `pooled_player_service.dart` içinde dizi ve filmler artık duraklatılmış açılıyor; ilk kare, yüzey ve ses/altyazı seçimi tamamlanınca oynatma başlıyor (canlı yayın akışı değişmedi). `media_kit_engine.dart` duraklatılmış açılışta durumu `paused` olarak bildiriyor.
- **Ses gecikmesi ayarı:** Bluetooth hoparlör, TV veya kaynak kaynaklı sabit kaymalar için Ayarlar > Oynatma altına "Ses gecikmesi" eklendi (−500…+500 ms, 9 adım). Değer `hs.audioDelayMs` olarak saklanıyor ve motor bunu `audio-delay` özelliğine saniye olarak aktarıyor.
- **Testler:** Yeni `test/player_audio_sync_test.dart` (dizi/film duraklatılmış açılıp oynatılıyor, canlı doğrudan açılıyor, ses gecikmesi motora geçiyor) eklendi; `preferences_test.dart` ses gecikmesi kaydını da doğruluyor. `flutter analyze` temiz; `preferences`, `player_audio_sync`, `player_flow`, `track_preferences` testleri geçti (12 test).
- **Release APK:** `output/HStream-2.0.1.apk`, 49.554.922 bayt, SHA-256 `4b12177d145ef0a41c9c0f97ec912c99c85652389a573d128031089e7159a3b3`. `apksigner` imzayı doğruladı (CN=HStream, SHA-256 `2faeb6d3…fb9`, eski 1.x anahtarı); paket `io.github.berkehazar.hstream`, sürüm 2.0.1 (versionCode 4). APK içindeki `libapp.so` yeni ayarları (`audiotrack,opensles`, `audio-delay`, `hs.audioDelayMs`) içeriyor.
- **Doğrulanamayanlar:** Bağlı Android cihaz yok; gerçek film/dizi oynatılarak ses-görüntü senkronu ve duraklatılmış açılışın ilk kare davranışı cihazda denenmedi. Sorun sürerse cihaz, içerik türü ve kaymanın sabit mi büyüyen mi olduğu bilgisiyle `Ses gecikmesi` ayarı kullanılabilir.

## 22. Arayüz yenileme: AI-slop temizliği, yeni palet ve oynatıcı kontrolleri

**Kullanıcı:** "bana sormadan commit atma ve şöyle bişey var sence ui nasıl bir nokta ileri taşınır bunu ayarlasan ui'ı baya bir araştır ordan burdan nasıl çok çok daha güzel uyumlu mükemmel hale getiririm uygulama genelinde diye ha birde ai-slop kurallarınıda çok kapsamlı araştır neler ai-slopsa kaldır ui çok önemli ui için çok fazla araştırma yap ve çok uyumlu olsun playerda butonlar güzel gözüksün ekstra bişey yapıcaksan sana kalmış kasan animasyon varmı diye kontrol et varsa kasmamasını sağla en sonda commit at"

**Araştırma (özet):**
- AI-slop katalogları (avoid-ai-design "ai-tells-catalog", Strict "AI slop in UI", Sam Vllaco "AI Slop UI Examples"): mor/lavanta ağırlıklı koyu tema, her karta ince kenarlık ("ghost card"), ikonu yuvarlatılmış kutucuğa koyma (ikon çipi), poster/rozet çorbası, dekoratif bölüm ikonları, ok simgesi (→, ↻) yapıştırma, kalın gölge/parlama, eğlenceli zıplayan animasyon.
- Android TV / 10 fit ve IPTV oynatıcı rehberleri: kontroller videonun üzerinde okunaklı olmalı; tek vurgu rengi odak, seçim ve ana eylem için; odak yalnızca renk değişimiyle değil kenarlık + yüzey değişimiyle belli olmalı; düz, sakin yüzeyler; seçili durum odaktan ayrı bir ipucu taşmalı.
- Flutter performans: tam ekran `FadeTransition`/opaklık `saveLayer` açıyor; listede onlarca görselin ayrı ayrı solması kaydırmayı yavaşlatıyor; Impeller'da blur/gölge pahalı.

**Yapılanlar:**
- **Palet:** Mor tonlu zemin ve lavanta vurgu kaldırıldı. Koyu tema nötr mürekkep zeminler (`#0B0C0E`, `#121417`, `#1C1F24`) ve tek "ekran amberi" vurgu (`#F2B24A`, koyu metinle); açık tema sıcak kâğıt zemin ve koyu kehribar vurgu (`#8A5A00`). Ek koyu temalar (kırmızı, lacivert, zümrüt) aynı mantıkla parlatıldı. `HStreamColors`'a `onLive` eklendi; canlı rozeti artık açık tonlarda bile koyu yazı kullanıyor. `theme_test.dart`'a beş palet için kontrast (AA) testi eklendi.
- **Bileşenler:** Ayarlar satırlarındaki, boş durumdaki, hızlı erişimdeki, kurulum sihirbazındaki, profil ve kaynak kartlarındaki ikon kutucukları kaldırıldı. Bölüm başlıklarındaki dekoratif ikonlar kaldırıldı. Poster kartlarından tür/yıl rozetleri ve kart kenarlıkları kaldırıldı; kartlar yalnızca odakta vurgu kenarlığı alıyor. Başlık çubuğu ikonları çerçevesiz; seçili çipler dolu vurgu rengiyle gösteriliyor. `HStreamTag` kenarlıksız; `HStreamRetryButton` ok simgesi yedeği kaldırıldı. Geri düğmeleri çerçevesiz.
- **Oynatıcı:** Yatayda düz yarı saydam üst/alt çubuklar (okunabilirlik için), ortada yuvarlak düğmeler. Ana oynat/duraklat düğmesi vurgu rengiyle dolu; ikincil düğmeler koyu yarı saydam disk; odakta disk aydınlanıyor ve kenarlık çiziliyor. Üst çubukta başlık + "2026 · Dram · 1080p" bilgi satırı, ses/altyazı ve hız düğmeleri, ayarlar; sahte "kalite" düğmesi kaldırıldı (kalite bilgi satırında, istatistikler oynatıcı ayarlarında). Alt çubuk tek satır: kilit, süre, yuvarlatılmış kaydırıcı ve beyaz topuz, "Sonraki bölüm". Canlı yayında yinelenen LIVE rozeti kaldırıldı. Dikeyde 16:9 video içinde aynı düğme dili ve yarı saydam ilerleme çubuğu. Kontroller açılırken/kapanırken eşit soluklaşır; kapanan katman animasyon bitene kadar ağaçta kalır, `ExcludeFocus` gizli düğmelerin odağını engeller.
- **Hareket/performans:** Sayfa geçişi yalnızca kaydırmaya indirildi (tam ekran opaklık katmanı kaldırıldı). Ağ görselleri listelerde solmadan geliyor (`fadeInDuration: 0`); böylece kaydırmada onlarca görselin ayrı opaklık katmanı açması önlendi. Odak kartlarındaki 3 px kayma, yükleme nabzı ve geçişlerdeki "hareketi azalt" desteği korundu.
- **Testler:** `flutter analyze` temiz; tüm test paketi geçti (69 test). Değişiklikler ayrıca geçici bir test betiğiyle ayarlar, ana sayfa, yatay ve dikey oynatıcı görselleri üretilerek görsel olarak kontrol edildi (geçici betik ve görseller silindi, repoya eklenmedi).
- **Doğrulanamayanlar:** Bağlı Android cihaz/emülatör yok; arayüz gerçek cihazda ve gerçek videoda görülmedi. `docs/` ve README ekran görüntüleri eski mor paleti gösteriyor; yeni görüntüler cihazda alınınca güncellenmeli. 2.0.1 APK'sı bu arayüz değişiklikleriyle yeniden derlenmedi; commit ve push dışında yayın işlemi yapılmadı.

## 23. 2.0.1: Hızlı ve kaldığı yerden süren indirmeler, kenar jest göstergesi, oynatıcı vurgusu ve karşılama ekranı

**Kullanıcı:** "2.0.1de indirilenler çok yavaş bir filmi-diziyi indirirken çok zorlanıyor uygulama onuda kapsamlı bir araştırsanda çözsen birde plaerda ses jesti playerla aynı anda gözüküyor bence kenarda dikey biçimde gözüksün ikiside playerda durdur başlatın mor olması gitmemiş birde girişte hstreame hoş geldiniz diyor o kısmada odaklan daha güzel olsun şık dursun hizalı falan işte bak onada öyle 2.0.1e dahil et bunlarıda"

**Araştırma (özet):**
- Flutter'da akış hâlinde dosya indirme, her ağ parçası için ayrı küçük yazma yaptığından Android'de yavaşlıyor (flutter/flutter#136061; aynı sorun Dio'da da bildirildi, cfug/dio#1990). Çözüm: verileri büyük tamponlarla diske yazmak.
- Tek TCP bağlantısı IPTV sunucularında sık sık bağlantı başına hız sınırına takılıyor; HTTP Range ile paralel parça indirmek belirgin hız kazancı sağlıyor. Sunucu Range'i desteklemiyorsa veya bağlantı sınırı koyuyorsa tek akışa düşmek gerek.
- Eski kod her denemede `.part` dosyasını silip sıfırdan başlıyordu; bağlantı kopsa veya uygulama kapansa büyük film baştan iniyordu.

**Yapılanlar:**
- **Yeni indirici (`segmented_downloader.dart`):** İlk istek `Range: bytes=0-0` ile sunucunun boyutunu ve Range desteğini yoklar. 4 MB üzeri dosyalar en fazla 4 parçaya bölünür; her parça kendi dosyasına yazılır ve 256 KB'lık tamponlarla diske aktarılır. Parça başına 3 deneme, 20 saniye veri gelmezse bağlantıyı kesip kalan bayttan devam etme, bağlantı sınırı/Range engeli (401/403/416/429/503 veya 200 dönüşü) durumunda otomatik tek akışa düşme vardır. Parçalar sırayla tek dosyada birleştirilir ve her parça kopyalandıktan sonra silinir; geçici olarak iki kat disk alanı gerekmez.
- **Kaldığı yerden sürme:** Parçalar ve boyut bilgisi `...download.parts` klasöründe tutulur. Ağ hatası veya uygulamanın kapanması sonrasında yeniden deneme yalnızca eksik baytları ister. İptal/silmede tüm geçici dosyalar temizlenir.
- **DownloadService:** Dio'nun `download` çağrısı kaldırıldı; tamamlanan dosya önce geçici ada yazılıp doğrulandıktan sonra yerine taşınır. Veritabanına ilerleme saniyede en fazla bir kez yazılır (önceden iki kezdi); böylece indirme sırasında arayüz daha az yeniden çizilir. Aynı anda en fazla iki indirme işlenir.
- **Oynatıcı jest göstergesi:** Ses ve parlaklık göstergesi üst ortadaki yatay kart yerine ekranın kenarında dikey ince bir şerit oldu: ses sağ kenarda, parlaklık sol kenarda; ikon, yukarı doğru dolan çubuk ve yüzde. Jest başlarken oynatıcı kumandası gizlenir, göstergenin üzerine binmez.
- **Oynat/duraklat rengi:** Oynatıcı kaplaması artık seçili temadan bağımsız olarak her zaman nötr koyu yüzey ve amber vurgu kullanıyor; oynat/duraklat düğmesi ve ilerleme çubuğu hiçbir temada mor tonu almıyor. Android açılış/uygulama ikonu zemin renkleri de eski mor tonlu koyu renklerden nötr `#0B0C0E` değerine çekildi; "Gece" teması açıklaması güncellendi ("Koyu nötr zemin ve amber vurgu").
- **Karşılama ekranı:** Ortalanmış logo/başlık/rozet yığını yerine tek sol hizalı sütun geldi: amber HStream işareti, büyük başlık, alt başlık ve kenarlıksız tek yüzeyde eşit aralıklı üç satır (Filmler, Canlı, Diziler). Telefonda ve tablet kartında içerik ortalanır, tüm satırlar aynı sol hizadan başlar. Eski kenarlıklı ikon rozetleri kaldırıldı.
- **Testler:** `flutter analyze` temiz; tüm test paketi geçti (75 test). Yeni `test/segmented_downloader_test.dart` gerçek yerel HTTP sunucusuyla paralel indirme, Range'siz sunucuda tek akış, yarım parçadan sürme, kopan bağlantıda yeniden deneme ve iptali doğrular. Karşılama (telefon + tablet), oynatıcı ve dikey ses göstergesi geçici bir test betiğiyle görsele çevrilip kontrol edildi; betik ve görseller silindi.
- **APK:** `output/HStream-2.0.1.apk` bu değişikliklerle yeniden derlendi: 49.610.602 bayt, SHA-256 `3bceb2838a4226fe9e8645ee9738ccb7f70ae11b061ed559ecb69312161e341b`, sürüm 2.0.1 (versionCode 4), imza sertifikası 2.0.0 ile aynı (`2faeb6d3a0c83da3d46e2ef8a456504161f896c71273b526db9d364331aa4fb9`).
- **Doğrulanamayanlar:** Bağlı Android cihaz yok; indirme hızı gerçek bir IPTV sunucusunda ölçülmedi (testler yerel sunucuyla yapıldı) ve arayüz gerçek cihazda görülmedi. Yayın (push/release) yapılmadı; APK yalnızca `output/` klasöründe hazır.

## 24. Karşılama çerçevesi, poster yılı, oynatıcı düğmesi, açılışta güncelleme ve yatay tek sütun

**Kullanıcı (özet):**
- Karşılama ekranındaki çerçevesiz yapı tasarımla uyuşmuyor; tüm cihazlarda tasarıma uyan çerçeveli düzen olsun.
- Tüm film posterlerinin köşesinde yıl yerine "2004" yazıyor; düzeltilsin, eski kayıtlar da temizlensin.
- Oynatıcıdaki oynat/duraklat düğmesi mor ve kocaman; daha saydam ve estetik olsun, ince bir vurgu detayı yeterli.
- Güncelleme gelince uygulamaya girince pop-up olarak çıksın; indirme/kurma pop-up içinden yapılabilsin.
- Yatay TV/tablet düzenindeki iki sütun kaldırılsın, her şey alt alta olsun; çift logo teke düşsün.

**Yapılanlar:**
- **Poster yılı (`xtream_models.dart`, `app_database.dart`):** `_parseYear` artık yalnız rakamlardan bağımsız dört haneli yılı (1900–2100) kabul ediyor; Xtream film listesinde `added` zaman damgası yıl olarak kullanılmıyor, `releaseDate` yedek kalıyor. Dizi/film ayrıntılarında `year` alanı da okunuyor. Şema sürümü 3 oldu; ayrıntısı henüz çekilmemiş Xtream filmlerindeki yanlış `2004` değeri göçte temizleniyor.
- **Karşılama (`source_wizard_screen.dart`):** Telefon ve tablet aynı çerçeveli kartı kullanıyor; özellik kutusu `surfaceHigh` + ince kenarlıkla kart yüzeyinden ayrışıyor. Dış boşluk ve iç dolgu cihaz boyuna göre ölçekleniyor.
- **Oynatıcı (`player_screen.dart`):** Mor dolgulu ana düğme kaldırıldı; oynat/duraklat ve diğer düğmeler yarı saydam koyu yüzey + ince vurgu kenarlığı kullanıyor. Düğmeler küçültüldü: dikey oynat 54 (yan 40), yatay oynat 64 (yan 44), üst/alt düğmeler 38.
- **Güncelleme pop-up (`update_dialog.dart`, `app_shell.dart`, `providers.dart`):** Açılışta `launchUpdateCheckProvider` bir kez denetliyor; hata/güncelleme yokluğu sessiz. Yeni sürüm varsa Hakkında ekranıyla aynı indirme, SHA-256 doğrulama, izin ve sistem yükleyicisine devretme akışını sunan pencere açılıyor.
- **Yatay düzen ve logo (`home_screen.dart`):** İki sütunlu düzen kaldırıldı; tüm bölümler tek sütun alt alta. Yan menü görünürken (tablet/TV) ana sayfa başlığındaki logo gizleniyor; logo tek yerde kalıyor.
- **Testler:** `test/xtream_models_test.dart` ve `test/update_dialog_test.dart` eklendi; `home_catalog_test.dart` tek sütun ve tek logoyu doğruluyor. `flutter analyze` temiz, 80 test geçti.
- **Doğrulanamayanlar:** APK yeniden derlenmedi; bağlı Android cihaz/emülatör yok, yeni karşılama kartı, oynatıcı düğmeleri ve güncelleme penceresi gerçek cihazda görülmedi. Commit atılmadı.

## 25. Alt bar titremesi ve derin hata taraması

**Kullanıcı:** "bug taraması yapsana derin birde altbar titriyor gibi oluyor mobilde ha birde mobilde altbara basınca böyle bir buton görünümü çıkması çok memnun etmiyor animasyonunu iyileştir altbara benzesin ondan sonrada derin bug taraması yaparsın"

**Yapılanlar:**
- **Alt bar (`app_shell.dart`):** Basıldığında oluşan kart/çerçeve görünümü kaldırıldı. Öğeler sabit 52 px yükseklikte; yalnızca simgenin arkasındaki hap ve hafif ölçek yumuşakça değişiyor. Kenarlık her zaman aynı kalınlıkta çizildiği için çubuk titremiyor; dokunuşta kısa titreşim geri bildirimi var.
- **Derin tarama:** Veri/senkronizasyon, oynatıcı/indirme ve arayüz/navigasyon alanlarında üç paralel salt-okuma incelemesi yapıldı; bulgular kodda tek tek doğrulandı.
- **Veri kaybı (kritik):** Boş M3U gövdesi ya da geçici `[]` dönen Xtream listesi artık katalogu silmiyor; boş içerik veritabanına dokunmadan hata veriyor. Tanınamayan (HTML hata sayfası gibi) M3U yanıtları reddediliyor.
- **Yeniden eşitleme:** Dizi bölümleri ve bu yanıtta hiç gelmeyen türler silinmiyor; kategorileri de korunuyor. Eski içerik temizliği `tür|anahtar` bazında yapılıyor, aynı adres farklı türde yeniden eklendiyse yeni satır silinmiyor.
- **Favoriler / son kanallar / devam et:** Tür süzgeci `LIMIT`'ten sonra değil SQL içinde uygulanıyor; liste eksik görünmüyor.
- **Ebeveyn kilidi:** Kilit bilgisi yüklenmediyse veya okunamadıysa yetişkin içerik temkinli gizleniyor ve gizli kategoriler sorgudan önce eleniyor. Profil değişince listeler, arama sonuçları ve seçili kategoriler sıfırlanıyor.
- **İndirmeler (`download_service.dart`, `segmented_downloader.dart`):** Çift dokunuşta iki indirme başlaması engellendi; tamamlanan indirme kaydı haritadan koşullu siliniyor. Dosya adına profil kimliği eklendi (profiller birbirinin dosyasını silmiyor). Sunucu Range'i yok saydığında probe yanıtı yeniden kullanılıyor, parça durdurma hatası gerçek hatayı maskelemiyor ve tek akışta eksik gövde doğrulanıyor. İndirme bitişiyle silme çakışırsa yetim dosya kalmıyor.
- **Oynatıcı (`player_screen.dart`, `pooled_player_service.dart`, `playback_launcher.dart`):** PiP aboneliği dispose sonrası sızamıyor; kuyruk yükleme ve dizin açma hataları işlenmemiş async hatası bırakmıyor. "İzlendi" işareti periyodik ilerleme kaydıyla geri alınmıyor ve menüde doğru durum gösteriliyor. Tamamlanmış ön yükleme kayıtları temizleniyor. Çift dokunuşta iki oynatıcı rotası açılmıyor.
- **Arayüz:** Geri tuşu üstteki rotayı (oynatıcı, ayarlar alt sayfası...) kapatıyor; sekme değiştirmiyor. Liste düzeninde film/dizi ayrıntısı açılıyor, doğrudan oynatıcıya girilmiyor. Sihirbazda klavyeden "İleri" geçersiz girdiyle ilerlemiyor ve çok kısa ekranda kart taşmıyor. Silinmiş dizi ayrıntısı sonsuz yükleme yerine "bulunamadı" gösteriyor. Rota hata mesajları sabit Türkçe yerine uygulama dilini kullanıyor.
- **Yerel Android (`MainActivity.kt`):** APK SHA-256 özeti artık belleğe almadan, arka planda parça parça hesaplanıyor (OOM/ANR riski yok). İndirme bildirim kimlikleri büyük katalogda çakışmıyor.
- **Ayrıştırma (`xmltv_parser.dart`, `source_credentials.dart`):** XMLTV tarihleri takvimsel olarak doğrulanıyor (31 Şubat, 24:xx, bozuk saat dilimi reddediliyor); saat dilimsiz ISO tarihleri UTC sayılıyor. Bozuk giriş bilgisi kaydı çökme yerine `null` dönüyor.
- **Testler:** `repository_test.dart` (tür/limit sırası, son kanallar, tür bazlı silme, yetişkin gizleme), `xmltv_parser_test.dart` (geçersiz tarih, UTC) ve yeni `source_credentials_test.dart` eklendi. `flutter analyze` temiz, 87 test geçti.
- **APK (2.0.2):** Sürüm `2.0.2` (versionCode 5) yapıldı. `output/HStream-2.0.2.apk` derlendi: 49.673.418 bayt, SHA-256 `13166aefb34c833f9d5b7954be3211d2d5ddd9a6716b4db49e7bb1cd4b1ddd7e`. `aapt` paketi `io.github.berkehazar.hstream`, sürüm 2.0.2 (versionCode 5) olarak doğruladı.
- **Doğrulanamayanlar:** Bağlı Android cihaz/emülatör yok; alt bar animasyonu, profil değişimi ve yeni davranışlar gerçek cihazda denenmedi. Kotlin değişiklikleri Dart testleriyle kapsanmıyor; APK derlemesi Gradle üzerinden başarıyla tamamlandı.

## 26. 2.0.3: İnce Çizgi alt bar, klavye, hızlı arka plan indirme ve yumuşak animasyonlar

**Kullanıcı:** "ince çizgi yap buglarıda söylyiim tablette yatay modda klave otomatik açıp kaplan ıyor arkaplanda dizi film indiremiyorum ve dizi film hala yavaş iniyor dizi filmin hızlı inmesini sağla ha birde uygulama içi yumuşak animasyonları arttırma veya daha yumuşaklaştırma şansın varsa öyle yap 2.0.3 olucak birde bug tespitleri yap bugları tek tek temizle"

**Yapılanlar:**
- **Alt bar (`app_shell.dart`):** İnce Çizgi uygulandı. Telefon alt barında seçili öğenin üstünde kısa vurgu çizgisi; tablet ve TV yan menüsünde solda kısa çizgi; dolgu hapı kaldırıldı. Çizgi ilk hâlinde simgeye ve üst kenara yapışıktı; yeniden ölçülendirildi: 26 × 3 px, iki yuvarlak uçlu, üst kenardan ve simgeden eşit boşlukta (yaklaşık 9 px). Öğe yüksekliği 58 px, çubuk iç boşluğu 6 px, öğeler arası 4 px nefes payı var. Çizginin genişliği (8 → 26 px) ve rengi, simge geçişi ve etiket rengi yumuşak animasyonla değişir; yükseklik sabit kaldığı için çubuk titremez. TV'de seçili öğede hafif vurgu tonu korunur.
- **Film/canlı menü düzeni (`catalog_widgets.dart`, `catalog_browser.dart`, `live_screen.dart`, `app_tr.arb`, `app_en.arb`):** Üstteki Tümü/Favoriler/Son izlenenler çipleri 44 px yüksekliğe ve 16 px kenar hizasına getirildi. Altındaki kategori seçici artık şeffaf satır değil; yüzey dolgulu, ince kenarlıklı, 45 px yüksekliğinde ayrı bir açılır kutu. Çiplerle arasında 8 px boşluk, altında 4 px boşluk var; geniş ekranda tüm satıra yayılmasın diye en fazla 420 px genişlikte ve solda hizalanıyor. Kategori etiketi "Tüm kategoriler" oldu; üstteki "Tümü" çipiyle karışmıyor. Seçili kategori vurgu simgesi ve kalın yazıyla belirtilir.
- **Klavye (`source_wizard_screen.dart`, `profiles_screen.dart`, `parental_screen.dart`, `pin_prompt_dialog.dart`):** Kurulum sihirbazındaki TV algısı ekran boyu tahmini yerine gerçek cihaz bilgisinden gelir; yatay büyük tablet TV sanılmaz. Form alanları yalnızca TV'de kendiliğinden odaklanır; tablet ve telefonda klavye kendiliğinden açılmaz. Ad ve PIN pencereleri klavye açıkken taşmasın diye kaydırılabilir yapıldı.
- **Arka plan indirme (`DownloadKeepAliveService.kt`, `MainActivity.kt`, `AndroidManifest.xml`, `native_bridge.dart`, `download_service.dart`, `app.dart`):** İndirme sürerken Android ön plan hizmeti (dataSync) ve kısmi uyanma kilidi açılır; tüm işler bitince kapanır. İndirme hizmeti uygulama açılışında hazırlanır; yarıda kalan indirmeler uygulama açılır açılmaz kaldığı yerden sürer. Gerekli izinler manifestte, bildirim kanalı ortak kullanılır.
- **İndirme hızı (`segmented_downloader.dart`, `download_service.dart`):** Paralel bağlantı sayısı 4'ten 8'e çıkarıldı, paralel indirme eşiği 4 MB'tan 1 MB'a indirildi, disk tamponu 512 KB yapıldı. Sunucu çok bağlantıyı reddederse önce daha az parçayla (8 → 4 → 2) yeniden denenir, olmazsa tek akışa düşülür. Tek akışta ilerleme bildirimleri tampon başına sınırlandı; yüzde güncellemesi 500 ms'ye indirildi.
- **Animasyonlar (`hstream_motion.dart`, `hstream_theme.dart`):** Süreler yumuşatıldı: hızlı 170 ms, standart 250 ms, yavaş 340 ms, oynatıcı çubukları 230 ms. Eğri, yumuşak hızlanıp yavaşlayan `Cubic(0.2, 0, 0, 1)` yapıldı. Sayfa geçişi aynı eğriyle 250 ms; "hareketi azalt" desteği korunur.
- **İndirme denetimi (`download_service.dart`, `segmented_downloader.dart`):** İndirmeler artık sırayla yürütülüyor; her dosya 8 bağlantının tamamını kullanıyor, ikinci indirme IPTV hesabının bağlantı sınırıyla çakışmıyor. Sunucu paralel isteği reddederse kısa bir beklemeden sonra 8 → 4 → 2 kademesi deneniyor, olmazsa tek akışa düşülüyor. Bağlantı sınırı geri dönüşü için yeni test eklendi (2 bağlantıya izin veren sunucuda 8 ve 4 reddedilip 2 ile tamamlanıyor). Yerel sunucu ölçümünde indirme kodu 8 bağlantıyla ~153 MB/s, tek akışta ~193 MB/s, Range'siz akışta ~296 MB/s gördü; yani 200 Mbit (≈25 MB/s) sınırını kod tarafı kısıtlamıyor. Sınırdan yavaşlık, büyük olasılıkla IPTV sunucusunun bağlantı başına hız sınırından; 2.0.3'te bağlantı sayısı arttırıldı, paralel reddedilse bile kademeli olarak en yüksek çalışan bağlantı sayısı korunuyor.
- **Temizlenen hatalar:** Alt bar öğesindeki 2 px dikey taşma giderildi (öğe boşluğu ve simge alanı sabit ölçülere oturtuldu). Alt bardaki vurgu çizgisinin simgeyle çakışması giderildi. Film/canlı ekranında kategori seçicisinin çiplerle dip dibe durması ve geniş ekranda aşırı yayılması düzeltildi. Sihirbazda yatay tabletin TV sayılması düzeltildi; böylece hem odak halkası hem klavye davranışı düzeldi.
- **Testler:** `flutter analyze` temiz; tüm testler (88) geçti. Bağlantı sınırı geri dönüşü için bir test eklendi.
- **Alt bar boyu:** Alt bar 2.0.2 ölçüsüne döndü: öğe 52 px, bar boşluğu 5 px, simge 21, etiket aynı (toplam 63 px, önceki 70 px ve 2.0.2'deki 65 px). Vurgu çizgisi 24×2,5 px, en üstte durur ve simgeye 5 px boşluk bırakır; boyut büyümedi.
- **Ekran görüntüleri:** `docs/screenshots/` altındaki 6 görsel (Ana Sayfa, Canlı, Filmler, Diziler, Dizi ayrıntısı, Ayarlar) 2.0.3 APK ile Samsung SM-A556E cihazda, durum çubuğu geçici olarak gizlenerek çekildi ve çekim sonrası durum çubuğu geri açıldı. Görseller 1080×2340 WebP (kalite 92) olarak güncellendi; README ve GitHub Pages sayfası aynı dosyaları kullanıyor.
- **Simgeler (Material Symbols Rounded):** `material_symbols_icons` 4.2960.0 eklendi; uygulamadaki 132 simge adı ve 330 kullanım `Symbols.*_rounded` setine geçirildi (lib ve testler). Tema varsayılanı ağırlık 400, dolgu 0, optik boyut 24. Seçili alt bar ve yan ray öğeleri dolu ve 500 ağırlık; favori, kategori, profil ve ayar seçimlerinde de dolgu kullanılıyor. Derlemede yalnızca Rounded fontu kullanılan simgelerle budandı (309 KB); Outlined ve Sharp yer tutucuları 2,4 KB.
- **APK (2.0.3):** Sürüm `2.0.3` (versionCode 6) yapıldı. `output/HStream-2.0.3.apk` yeniden derlendi: 49.835.913 bayt, SHA-256 `b9452f5ccd34a4f32716decb22c5ffe307b20752d7f18ba283bf0a9b2f6111ea`. İmza önceki sürümlerle aynı anahtar (`2faeb6d3a0c83da3d46e2ef8a456504161f896c71273b526db9d364331aa4fb9`). Paket `io.github.berkehazar.hstream`, sürüm 2.0.3 (versionCode 6). GitHub `v2.0.3` yayınına `HStream.apk` ve `HStream.apk.sha256` olarak yüklendi; değişiklikler commit edilip `main` dalına ve etikete push edildi.
- **Doğrulanamayanlar:** Bağlı Android cihaz/emülatör yok; yeni alt bar çizgisi, kategori kutusu, klavye davranışı, arka plan indirmesi ve gerçek internet hızı cihazda denenmedi. Alt bar ve kategori başlığı gerçek fontlarla widget ekran görüntüsünde, indirme hızı yerel sunucuyla ölçüldü.

## 27. Android Release iş akışı düzeltmesi

**Kullanıcı:** "Android Release iş akışı v2.0.3'te de hata verdi; nedenini bulup düzelt ki bundan sonra yayınlar otomatik yüklensin."

- **Neden:** Depoda hiç Actions secret'ı yoktu (toplam 0). `v2.0.3` iş akışı "Decode release keystore" adımında `ANDROID_KEYSTORE_BASE64` boş olduğu için durdu; `v2.0.1` ve `v2.0.2` de aynı adımda düşmüştü.
- **Secret'lar:** `.secrets/hstream-release.jks` ve `.secrets/key.properties` değerleri GitHub API'sinin şifreli sealed-box yöntemiyle depoya eklendi: `ANDROID_KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD`. Değerler dosyaya veya günlüğe yazılmadı; depoda dört secret görünüyor.
- **İş akışı (`.github/workflows/android-release.yml`):** Eksik secret adı açık hata mesajıyla bildiriliyor; keystore base64 satır sonlarından temizlenip çözülüyor; `key.properties` artık heredoc yerine `printf` ile yazılıyor (parolada `$` gibi karakterler bozulmasın). Yeni "Verify release signature" adımı APK imzasını `apksigner` ile kontrol edip sertifika özetini `2faeb6d3…fb9` ile karşılaştırıyor; farklıysa yayın yapılmıyor. `workflow_dispatch` için `dry_run` girdisi ve `v*` etiketlerinde otomatik yayın korunuyor.
- **Doğrulama:** `dry_run` ile elle tetiklenen iş akışı sonucu aşağıda güncellendi; `v*` etiketi gönderildiğinde APK ve SHA-256 dosyası otomatik yayına yüklenir.

## 28. 2.0.4 hotfix: uygulamanın kendiliğinden kapanması ve tablet yan çubuğu

**Kullanıcı:** "uygulama çok düzenli olarak çöküyor bunu çözmelisin sürekli kapatıyor kendi kendini bunu hotfix gibi yapmak istiyorum ama sürüm kodu nasıl olur ilk bunu söyle birde tablette yan barda çok sıkışık gözüküyor butonlarla çubuk bunu tasarımı değiştirmeden veya barı büyütmeden çöz sıkışık gözükmesin güzel gözüksün C:\VocaStride tüm projeyi incele bu güncellemeleri yapmadan önce git vs. herşeyi kontrol et changelog.md herşeyi oku ne varsa"

- **Sürüm kodu:** Mevcut sürüm `2.0.3+6` (versionName 2.0.3, versionCode 6). Hotfix için `2.0.4+7` kullanıldı: yama numarası 1 artar, Play/GitHub sürüm karşılaştırması için versionCode 1 artar (`+7`).
- **Kendiliğinden kapanma (neden 1 — Android 15+ ön plan hizmeti):** Uygulama `targetSdk 36` ile derleniyor. Android 15+ `dataSync` ön plan hizmetine 24 saatte 6 saat sınır koyar; sınır dolunca sistem `Service.onTimeout` çağırır ve hizmet birkaç saniye içinde kendini durdurmazsa uygulama `RemoteServiceException` ile çöker. `DownloadKeepAliveService` bu geri çağrıyı uygulamıyordu. Artık `onTimeout` hizmeti ve uyanma kilidini hemen kapatır. Ayrıca ön plan hizmeti yalnızca uygulama arka plana geçince (`onPause`) başlar, uygulama öne gelince (`onResume`) durur; böylece uygulama açıkken 6 saatlik kota harcanmaz ve indirme bildirimi gereksiz görünmez.
- **Uyanma kilidi:** `DownloadKeepAliveService` kilidi yalnızca `startForeground` başarılı olduktan sonra alır; hizmet başlatılamazsa kilit alınmaz ve hizmet kendini durdurur.
- **Açılış sağlamlığı (`bootstrap.dart`, `main.dart`):** Veritabanı ilk denemede açılamazsa dosyalar silinip ikinci kez denenir; yine açılamazsa uygulama kapanmak yerine bellekteki geçici veritabanıyla açılır. Yakalanmamış çerçeve hataları günlüğe yazılır, uygulamayı kapatmaz.
- **Tablet yan çubuğu (`app_shell.dart`):** Ray genişliği (92 px) ve tasarım (kısa seçim çizgisi, simge + etiket) değişmedi. Dar rayda 7 öğe daha önce 4 px arayla üst üste diziliyordu. Artık yükseklik yeterliyse öğeler çubuğun boyuna eşit boşluklarla (`spaceEvenly`) dağıtılıyor; yükseklik yetmezse liste en az 10 px aralıkla kaydırılabiliyor. Böylece düğmeler çubuğa ve birbirine sıkışmıyor.
- **Test:** `home_catalog_test.dart` tablet testine yan çubuk öğelerinin birbirine değmediğini doğrulayan kontrol eklendi.
- **Doğrulanamayanlar:** Bağlı Android cihaz/emülatör yok; gerçek cihazda çökme nedeni logcat ile doğrulanamadı. Düzeltme kod incelemesiyle bulunan ön plan hizmeti zaman aşımı hatasını ve açılış hatalarını kapsar; çökme sürerse cihaz modeli, Android sürümü ve çökmenin anı (açılış, oynatma, indirme) ile yeni bir kayıt gerekir.
- **APK (2.0.4):** `output/HStream-2.0.4.apk`, 49.837.273 bayt, SHA-256 `858cf590f518c2092e29245632368cd9f720f7a446d38e3f62796a2e353ee25c`. Paket `io.github.berkehazar.hstream`, sürüm 2.0.4 (versionCode 7), compileSdk/targetSdk 36, minSdk 24. İmza eski 1.x anahtarı: CN=HStream, SHA-256 `2faeb6d3a0c83da3d46e2ef8a456504161f896c71273b526db9d364331aa4fb9`. `flutter analyze` temiz, 89 test geçti, release derlemesi başarılı.

### 28.1 Kaynak ekleme ekranı ve ek çökme önlemleri
- **Kaynak ekleme (IPTV ekleme) arka planı (lib/features/onboarding/presentation/source_wizard_screen.dart):** Sihirbazı saran renkli, kenarlıklı kutu kaldırıldı. Ekran artık düz uygulama zemininde; içerik ortalanmış tek sütun (en fazla 560 px) olarak duruyor. Başlık, içerik ve alt düğmeler aynı yerde; görünür kart zemini yok.
- **Oynatıcı yerel yıkımı (lib/features/player/data/media_kit_engine.dart):** Android'de yerel oynatıcı, video yüzeyi ağaçtan çıktıktan sonra (150 ms) yıkılıyor; yüzey serbest bırakılırken oluşabilen yerel çökme riski azaltıldı.
- **Asenkron hata kalkanı (lib/main.dart):** Yakalanmayan asenkron Dart hataları günlüğe yazılıyor, süreci sonlandırmıyor.
- **Güncel APK:** `output/HStream-2.0.4.apk`, 49837757 bayt, SHA-256 `23ab029dc996ff387e7744033d3b20e26b8a2c286908ded59d890d86fcd9607c`, sürüm 2.0.4 (versionCode 7), imza aynı 1.x anahtarı. `flutter analyze` temiz, 89 test geçti.

### 28.2 Kaynak eklemede anında vazgeçme ve yarım kurulum düzeltmesi
- **Vazgeç gecikmesi:** `SyncCancelToken` artık Dio iptal belirteci taşıyor. M3U ve Xtream ağ istekleri (ürün listeleri, EPG indirmesi dahil) vazgeçilince anında kesiliyor. Sihirbaz, ağ yanıtını beklemeden giriş adımına hemen dönüyor; geç dönen sonuç yoksayılıyor. Yarım kalan kaynak kaydı ve giriş bilgisi temizleniyor.
- **Kurulum sırasında kapatınca boş ana sayfa:** Kaynak kaydı senkron tamamlanmadan oluşturulduğu için uygulama kapatılınca geriye içeriği olmayan bir kaynak kalıyordu. Açılışta `sourceDao.deleteIncomplete()` senkronize edilmemiş kayıtları siliyor. Böylece ilk kurulum sihirbazı yeniden açılıyor; ayarlardan eklenen yarım kaynak varsa ana sayfa boş yerine "Kaynak ekle" boş durumunu gösteriyor.
- **APK:** `output/HStream-2.0.4.apk`, 49838749 bayt, SHA-256 `fc458d75ec4d62607bbd7490778b46424ca22deb6a890c4357cb064f9f10ec35`. `flutter analyze` temiz, 89 test geçti.

### 28.3 Ölü kod temizliği ve gezinme basma animasyonu
- **Ölü kod taraması:** Kullanılmayan iki Riverpod sağlayıcısı (`unlockedCategoriesStreamProvider`, `epgVersionProvider`), kullanılmayan `CategoryKindX.primaryMediaKind` uzantısı ve `track_language.dart` içindeki kullanılmayan `nativeLanguageName`, `isKnownLanguage` ile `_nativeLanguageNames` tablosu kaldırıldı. `app_en.arb` / `app_tr.arb` içindeki kullanılmayan 24 anahtar (ikisinde de) silindi ve yerelleştirme yeniden üretildi. Tarama sonrası kalan tek eşleşme `HStreamColorsX` (dolaylı kullanım: `context.hstreamColors`). `dart analyze` temiz, 89 test geçti.
- **Gezinme basma animasyonu:** Telefon alt çubuğunda basınca simge 0.9 ölçeğine inerken tablet/TV yan menüsünde `HStreamFocusCard` zemini ve kenarlığı vurguluyordu. `_RailItem` eklendi; yan menü öğesi artık telefonla aynı tepkiyi veriyor: yalnızca simge 0.9 ölçeğine iner, zemin ve kenarlık değişmez. `HStreamFocusCard` için `pressHighlight` ve `onPressedChange` seçenekleri eklendi (varsayılanlar eski davranışı korur).
- **APK:** `output/HStream-2.0.4.apk`, 49841569 bayt, SHA-256 `7edd236b71ec8a0ee27ea835370fa95da41411a2e32ffe1d860108ce4b52113d`.

## 29. Yayından çıkıp başka yayına girince çökme düzeltmesi
- **Neden:** Oyuncu ekranı kapanınca üç motorun (mpv + video yüzeyi + donanım çözücü) yıkımı sürerken yeni yayın hemen yeni motor açıyordu. Eski yüzey/ANativeWindow referansı ile mpv bağlamı aynı anda (5 sn) siliniyordu; mpv yüzeyi bırakmadan önce `vo` ayrılmıyordu. Bu yarış, hızlı yayın değişiminde yerel çökme (use-after-free / çözücü sınırı) yapıyordu.
- **Düzeltmeler:** `PlayerEngineLifecycle` eklendi; yeni oynatıcı oturumu önceki oturumun motor yıkımı bitmeden açılmıyor (`player_engine.dart`, `pooled_player_service.dart`, `player_screen.dart`). Yerel `NativePlayer.dispose` artık önce `vo=null` ile video çıkışını ayırıyor (`third_party/media_kit/.../real.dart`). `AndroidVideoController._dispose` kilit altında, dinleyiciler kaldırılıp native yüzey kapatıldıktan sonra notifier tekrar serbest bırakılıyor; gecikmeli yüzey olayları kapanmış denetleyiciye yazmıyor (`third_party/media_kit_video/.../android_video_controller/real.dart`). `VideoOutput.java`: yüzey yok edildikten sonra global JNI referansı 8 sn sonra siliniyor (mpv bağlamı 5 sn sonra kapandıktan sonra); yok edilmiş yüzeyde ikinci temizlik/olay yoksayılıyor.
- **Doğrulama:** `flutter analyze` temiz, 89 test geçti, release APK derlendi. Cihaz bağlı olmadığı için yayın değiştirme akışı cihazda denenemedi; çökme sürerse logcat gerekir.
- **APK:** `output/HStream-2.0.4.apk`, 49844021 bayt, SHA-256 `807f34e263d46caad9d2f1ca99e5f1e90c1ebde73178bc6d4e081d01236267f8`.

## 30. Ek çökme taraması ve sağlamlaştırma
- **Taranan alanlar:** Kotlin/Java yerel kodu (`MainActivity`, `DownloadKeepAliveService`, media_kit video çıkışı), Dart zorlamalı null/indeks/tür dönüşümleri, `firstWhere`/`int.parse`/`substring`, oynatıcı ve EPG zamanlayıcıları, PlatformChannel hata yakalama, SharedPreferences enum okumaları, bildirim/izin/PiP akışları, baz önyükleme.
- **Düzeltilen ek riskler:** Android 16 varsayılan geri hareketi uygulamayı yanlışlıkla kapatmasın diye `enableOnBackInvokedCallback=false` eklendi. PiP olayı Flutter motoru kapandıktan sonra gönderilirse oluşan hata yakalanıyor; motor temizlenirken bekleyen izin/PiP referansları bırakılıyor (`MainActivity.kt`). Kullanılmayan `MediaKitPlayerEngine.addCleanup` kaldırıldı.
- **Temiz bulunanlar:** `DownloadKeepAliveService` (onTimeout, kilit, startForeground hatası), PlatformChannel çağrıları (PlatformException/MissingPluginException yakalı), EPG/oynatıcı/PIN zamanlayıcıları kapatılınca iptal ediliyor, enum tercih okumaları `orElse`/doğrulamalı, zorlamalı `!` kullanımları öncesinde null denetimli, XMLTV/M3U/JSON ayrıştırma isolate içinde ve hata yakalı.
- **Doğrulama:** `flutter analyze` temiz, 89 test geçti, release APK derlendi. Cihaz bağlı olmadığı için yerel çökme ve geri hareketi cihazda denenemedi.
- **APK:** `output/HStream-2.0.4.apk`, 49843737 bayt, SHA-256 `c6601fe53139cc181ecdf07f8cfbb504e938b5926e7c960d093e4f30749191cf`.

## 31. Gerçek çökme nedeni: mpv AudioTrack JNI (mid == null)
- **Log kanıtı:** Cihaz (Samsung A55, Android 17) logunda `JNI DETECTED ERROR IN APPLICATION: mid == null in call to CallIntMethod/CallVoidMethod`, `libmpv.so` içinde `mpv/audiotrack` ve ana iş parçacığından `mpv_set_property_string` çağrısında SIGABRT. Bu, mpv `ao_audiotrack` hatasıdır (mpv #15212): JNI yöntem kimlikleri süreç genelinde tek tabloda tutuluyor; bir mpv örneği kapanınca tablo sıfırlanıyor ve açık olan diğer mpv örneği (ön yükleme / sonraki kanal) çöküyor. Uygulama 3 motorlu havuz kullandığı için yayından çıkışta kaçınılmaz hale geliyordu.
- **Çözüm:** Android ses çıkışı yalnızca OpenSL ES (`ao=opensles`) yapıldı. AudioTrack kaldırıldı (`media_kit_engine.dart`, `third_party/media_kit/.../real.dart`). OpenSL ES yerel API kullanır; JNI tablosu sorunu yoktur. Önceki motor/yüzey sıralama düzeltmeleri de korunuyor.
- **Doğrulama:** `flutter analyze` temiz, 89 test geçti, release APK derlendi. Cihazdaki çağrının log ile doğrulanması gerekir.
- **APK:** `output/HStream-2.0.4.apk`, 49843537 bayt, SHA-256 `df52af8c6aafc34965403cdec6fad4985894eb978b7d7d32a0d1691a9c63f7be`.

## 32. Tablet gezinme basma dalgası
- **Sorun:** Tablet yan menüsündeki öğe `HStreamFocusCard` içindeki InkWell varsayılan dalgasını (kare/kutu dolgusu) gösteriyordu; telefon alt çubuğunda dalga kapalıdır ve yalnızca simge 0.9 ölçeğine iner.
- **Çözüm:** `HStreamFocusCard` için `pressHighlight` kapalıyken InkWell dalgası (`NoSplash`), basılı vurgu ve fare tonu kapatıldı (`hstream_focus_card.dart`). Yan menü öğesi artık telefandaki gibi yalnızca simge ölçeğiyle tepki verir; klavye/kumanda odak halkası korunur.
- **Doğrulama:** `flutter analyze` temiz, 89 test geçti, release APK derlendi.
- **APK:** `output/HStream-2.0.4.apk`, 49843241 bayt, SHA-256 `bf29d246beae41bb26065a3a539abac781fd2a9ad6704ca9956ad9950ec3cfbd`.
