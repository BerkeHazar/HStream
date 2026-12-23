// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get appTitle => 'HStream';

  @override
  String get retry => 'Tekrar dene';

  @override
  String get cancel => 'Vazgeç';

  @override
  String get save => 'Kaydet';

  @override
  String get delete => 'Sil';

  @override
  String get close => 'Kapat';

  @override
  String get back => 'Geri';

  @override
  String get next => 'İleri';

  @override
  String get done => 'Tamam';

  @override
  String get ok => 'Tamam';

  @override
  String get add => 'Ekle';

  @override
  String get edit => 'Düzenle';

  @override
  String get remove => 'Kaldır';

  @override
  String get search => 'Ara';

  @override
  String get all => 'Tümü';

  @override
  String get favorites => 'Favoriler';

  @override
  String get recent => 'Son izlenenler';

  @override
  String get settings => 'Ayarlar';

  @override
  String get on => 'Açık';

  @override
  String get off => 'Kapalı';

  @override
  String get loading => 'Yükleniyor…';

  @override
  String get more => 'Daha fazla';

  @override
  String get errorGeneric => 'Bir şeyler ters gitti.';

  @override
  String get errorNetwork =>
      'Bağlantı kurulamadı. Bağlantını kontrol edip tekrar dene.';

  @override
  String get notNow => 'Şimdi değil';

  @override
  String get liveBadge => 'CANLI';

  @override
  String get welcomeTitle => 'HStream\'e hoş geldin';

  @override
  String get welcomeSubtitle => 'İlk kaynak bağlantını kuralım';

  @override
  String get chooseSourceType => 'Bağlantı türünü seç';

  @override
  String get sourceXtreamDesc => 'Kullanıcı adı + şifre ile';

  @override
  String get sourceM3uUrlDesc => 'Link ile ekle';

  @override
  String get sourceM3uFileDesc => 'Cihazındaki liste dosyası';

  @override
  String get sourceNameTitle => 'Kaynağa bir isim ver';

  @override
  String get sourceNameLabel => 'İsim (örn. Salon TV)';

  @override
  String get sourceNameRequired => 'Bir isim gir';

  @override
  String get serverTitle => 'Sunucu adresin nedir?';

  @override
  String get serverLabel => 'Sunucu Adresi (http://...:port)';

  @override
  String get serverHint => 'http://sunucu:port';

  @override
  String get serverInvalid =>
      'Geçerli bir sunucu adresi gir (http:// veya https://)';

  @override
  String get usernameTitle => 'Kullanıcı adın nedir?';

  @override
  String get usernameLabel => 'Kullanıcı Adı';

  @override
  String get usernameRequired => 'Kullanıcı adını gir';

  @override
  String get passwordTitle => 'Şifren nedir?';

  @override
  String get passwordLabel => 'Şifre';

  @override
  String get passwordRequired => 'Şifreni gir';

  @override
  String get m3uLinkTitle => 'M3U bağlantın nedir?';

  @override
  String get m3uLinkLabel => 'M3U Bağlantısı (http://.../liste.m3u)';

  @override
  String get m3uLinkInvalid =>
      'Geçerli bir M3U bağlantısı gir (http:// veya https://)';

  @override
  String get m3uFileTitle => 'Liste dosyanı seç';

  @override
  String get chooseFile => 'Dosya Seç';

  @override
  String get changeFile => 'Dosyayı Değiştir';

  @override
  String get fileRequired => 'Bir M3U dosyası seç';

  @override
  String get filePickError => 'Dosya seçilemedi';

  @override
  String get connectingTitle => 'Kaynağın hazırlanıyor';

  @override
  String get syncStageConnecting => 'Sunucuya bağlanılıyor…';

  @override
  String get syncStageFetching => 'İçerik indiriliyor…';

  @override
  String get syncStageParsing => 'Liste çözümleniyor…';

  @override
  String get syncStageSaving => 'Kanal ve filmler kaydediliyor…';

  @override
  String get syncStageEpg => 'Yayın akışı güncelleniyor…';

  @override
  String get syncStageDone => 'Tamamlandı';

  @override
  String get syncFailedTitle => 'Bağlantı kurulamadı';

  @override
  String get errorAuth => 'Kullanıcı adı veya şifre hatalı.';

  @override
  String get errorServer => 'Sunucuya ulaşılamadı. Adresi kontrol et.';

  @override
  String get errorParse => 'Sunucu yanıtı okunamadı.';

  @override
  String get errorEmpty => 'Bu kaynakta içerik bulunamadı.';

  @override
  String get errorStorage => 'Dosya okunamadı veya kaydedilemedi.';

  @override
  String syncSummary(int live, int movie, int series) {
    return '$live canlı kanal, $movie film, $series dizi eklendi';
  }

  @override
  String get epgSkippedNote =>
      'Yayın akışı alınamadı; sonra Ayarlar\'dan güncelleyebilirsin.';

  @override
  String get finish => 'Bitir';

  @override
  String get sourceAddedTitle => 'Kaynak eklendi';

  @override
  String get navHome => 'Ana Sayfa';

  @override
  String get navLive => 'Canlı';

  @override
  String get navMovies => 'Filmler';

  @override
  String get navSeries => 'Diziler';

  @override
  String get navGuide => 'Yayın Akışı';

  @override
  String get navSearch => 'Arama';

  @override
  String get navSettings => 'Ayarlar';

  @override
  String get continueWatching => 'İzlemeye devam et';

  @override
  String get recentChannels => 'Son izlenen kanallar';

  @override
  String get favoriteChannels => 'Favori kanallar';

  @override
  String get quickAccess => 'Hızlı erişim';

  @override
  String get openGuide => 'Yayın akışı';

  @override
  String get openSearch => 'Tüm içerikte ara';

  @override
  String get homeMoviesEmpty => 'Filmler burada görünecek';

  @override
  String get homeSeriesEmpty => 'Diziler burada görünecek';

  @override
  String get noSourcesTitle => 'Henüz kaynak yok';

  @override
  String get noSourcesMessage =>
      'İzlemeye başlamak için bir M3U listesi veya Xtream hesabı ekle.';

  @override
  String get addSource => 'Kaynak ekle';

  @override
  String get summaryLive => 'Canlı kanallar';

  @override
  String get summaryMovies => 'Filmler';

  @override
  String get summarySeries => 'Diziler';

  @override
  String get browseAll => 'Göz at';

  @override
  String get seeAll => 'Tümünü gör';

  @override
  String get getStarted => 'Başlayalım';

  @override
  String get chooseSourceHint => 'Kaynağını nasıl eklemek istersin?';

  @override
  String get allCategories => 'Tümü';

  @override
  String get categoryTitle => 'Kategori';

  @override
  String searchIn(String section) {
    return '$section içinde ara';
  }

  @override
  String get searchHint => 'Kanal, film veya dizi…';

  @override
  String get searchEmptyTitle => 'Sonuç yok';

  @override
  String get searchEmptyMessage => 'Farklı bir ad veya yazım dene.';

  @override
  String get searchPromptTitle => 'HStream\'de ara';

  @override
  String get searchPromptMessage =>
      'Canlı kanalları, filmleri ve dizileri ada göre bul.';

  @override
  String get noChannelsTitle => 'Kanal yok';

  @override
  String get noChannelsMessage => 'Bu kategoride içerik yok.';

  @override
  String get noMoviesTitle => 'Film yok';

  @override
  String get noMoviesMessage => 'Bu görünümde film bulunamadı.';

  @override
  String get noSeriesTitle => 'Dizi yok';

  @override
  String get noSeriesMessage => 'Bu görünümde dizi bulunamadı.';

  @override
  String get noFavoritesTitle => 'Henüz favori yok';

  @override
  String get noFavoritesMessage =>
      'Bir kanalın, filmin veya dizinin kalbine dokunarak burada sakla.';

  @override
  String get noRecentsTitle => 'Henüz bir şey izlenmedi';

  @override
  String get noRecentsMessage => 'İzlediğin kanallar burada görünecek.';

  @override
  String get noDescription => 'Açıklama yok.';

  @override
  String get now => 'Şimdi';

  @override
  String get nextProgram => 'Sırada';

  @override
  String get addFavorite => 'Favorilere ekle';

  @override
  String get removeFavorite => 'Favorilerden çıkar';

  @override
  String get play => 'Oynat';

  @override
  String get resume => 'Devam et';

  @override
  String resumeFrom(String time) {
    return '$time konumundan devam et';
  }

  @override
  String get episodes => 'Bölümler';

  @override
  String season(int number) {
    return 'Sezon $number';
  }

  @override
  String episode(int number) {
    return 'Bölüm $number';
  }

  @override
  String seasonEpisode(int season, int episode) {
    return 'S$season B$episode';
  }

  @override
  String get episodesLoading => 'Bölümler yükleniyor…';

  @override
  String get episodesError => 'Bölümler yüklenemedi.';

  @override
  String get loadingMore => 'Daha fazla yükleniyor…';

  @override
  String watchProgress(int percent) {
    return '%$percent izlendi';
  }

  @override
  String get watched => 'İzlendi';

  @override
  String get typeLive => 'Canlı';

  @override
  String get typeMovie => 'Film';

  @override
  String get typeSeries => 'Dizi';

  @override
  String get typeEpisode => 'Bölüm';

  @override
  String get filterAll => 'Tümü';

  @override
  String get filterLive => 'Canlı';

  @override
  String get filterMovies => 'Film';

  @override
  String get filterSeries => 'Dizi';

  @override
  String get guideTitle => 'Yayın akışı';

  @override
  String get guideEmptyTitle => 'Yayın akışı verisi yok';

  @override
  String get guideEmptyMessage =>
      'Ayarlar\'dan yayın akışını yenile veya bir kaynağa EPG bağlantısı ekle.';

  @override
  String get guideNoChannels => 'Yayın akışı verisi olan kanal yok';

  @override
  String get guideNoChannelsMessage =>
      'Kanallar, EPG kimlikleri yayın akışıyla eşleştiğinde burada görünür.';

  @override
  String get refreshGuide => 'Yayın akışını yenile';

  @override
  String get guideRefreshing => 'Yayın akışı yenileniyor…';

  @override
  String guideRefreshed(int count) {
    return 'Yayın akışı güncellendi: $count program';
  }

  @override
  String get guideRefreshFailed => 'Yayın akışı yenilenemedi.';

  @override
  String get noEpgSources =>
      'Hiçbir kaynakta yayın akışı bağlantısı yok. Kaynak ayarlarından ekleyebilirsin.';

  @override
  String get programDetails => 'Program ayrıntıları';

  @override
  String get watchChannel => 'Kanalı aç';

  @override
  String get noChannelsForGuide =>
      'Yayın akışını görmek için bir canlı kaynak ekle.';

  @override
  String get playerLoading => 'Yayın açılıyor…';

  @override
  String get playerBuffering => 'Tamponlanıyor…';

  @override
  String playerReconnecting(int attempt, int max) {
    return 'Bağlantı koptu. Yeniden bağlanılıyor ($attempt/$max)…';
  }

  @override
  String get playerErrorTitle => 'Yayın açılamadı';

  @override
  String get playerErrorMessage =>
      'Kaynak çevrimdışı veya engelli olabilir. Tekrar dene ya da başka bir kanal seç.';

  @override
  String get playerRetry => 'Tekrar dene';

  @override
  String get playPause => 'Oynat veya duraklat';

  @override
  String get seekBack => '10 saniye geri';

  @override
  String get seekForward => '10 saniye ileri';

  @override
  String get prevChannel => 'Önceki';

  @override
  String get nextChannel => 'Sonraki';

  @override
  String get audioTrack => 'Ses';

  @override
  String get subtitleTrack => 'Altyazı';

  @override
  String get videoSpeed => 'Hız';

  @override
  String get aspectRatio => 'En boy oranı';

  @override
  String get aspectContain => 'Ekrana sığdır';

  @override
  String get aspectCover => 'Ekranı doldur';

  @override
  String get aspect16x9 => '16:9';

  @override
  String get aspect4x3 => '4:3';

  @override
  String get subtitlesOff => 'Kapalı';

  @override
  String get audioAuto => 'Otomatik';

  @override
  String get stats => 'Yayın bilgisi';

  @override
  String get statsResolution => 'Çözünürlük';

  @override
  String get statsVideoCodec => 'Video kodek';

  @override
  String get statsAudioCodec => 'Ses kodek';

  @override
  String get statsBitrate => 'Bit hızı';

  @override
  String get statsFps => 'Kare hızı';

  @override
  String get statsBuffer => 'Tampon';

  @override
  String get statsDroppedFrames => 'Düşen kare';

  @override
  String get statsDecoder => 'Çözücü';

  @override
  String get statsHwdec => 'Donanım';

  @override
  String get statsSwdec => 'Yazılım';

  @override
  String get statsChannel => 'Kanal';

  @override
  String get sleepTimer => 'Uyku zamanlayıcı';

  @override
  String get sleepTimerOff => 'Kapalı';

  @override
  String sleepTimerMinutes(int minutes) {
    return '$minutes dakika';
  }

  @override
  String sleepTimerSet(int minutes) {
    return 'Uyku zamanlayıcısı $minutes dk sonraya kuruldu';
  }

  @override
  String get sleepTimerEnded =>
      'Uyku zamanlayıcısı doldu. Oynatma duraklatıldı.';

  @override
  String sleepTimerMinutesLeft(int minutes) {
    return 'Uyku zamanlayıcısı: $minutes dk';
  }

  @override
  String get pip => 'Küçük pencere';

  @override
  String get pipUnsupported => 'Bu cihazda küçük pencere modu desteklenmiyor.';

  @override
  String upNext(String title) {
    return 'Sıradaki: $title';
  }

  @override
  String get noStreamUrl => 'Bu içerik için yayın adresi bulunamadı.';

  @override
  String channelNumberShort(int number) {
    return 'No. $number';
  }

  @override
  String get settingsTitle => 'Ayarlar';

  @override
  String get appearance => 'Görünüm';

  @override
  String get theme => 'Tema';

  @override
  String get themeSystem => 'Sistem';

  @override
  String get themeDark => 'Gece';

  @override
  String get themeLight => 'Gündüz';

  @override
  String get language => 'Dil';

  @override
  String get languageSystem => 'Sistem';

  @override
  String get languageDevice => 'Cihaz dili';

  @override
  String get languageTurkish => 'Türkçe';

  @override
  String get languageEnglish => 'English';

  @override
  String get playback => 'Oynatma';

  @override
  String get hardwareDecoding => 'Donanım hızlandırmalı çözme';

  @override
  String get hardwareDecodingDesc =>
      'Uygun olduğunda cihaz çözücüsünü kullanır. Görüntü bozuksa kapat.';

  @override
  String get hwAuto => 'Otomatik (önerilen)';

  @override
  String get hwSoftware => 'Yalnızca yazılım';

  @override
  String get bufferMode => 'Tampon';

  @override
  String get bufferLowLatency => 'Düşük gecikme';

  @override
  String get bufferLowLatencyDesc =>
      'Daha hızlı kanal geçişi; kararlı bağlantı gerektirir.';

  @override
  String get bufferBalanced => 'Dengeli';

  @override
  String get bufferBalancedDesc => 'Dengeli bellek kullanımı ve akıcı oynatma.';

  @override
  String get autoPlayNext => 'Sonraki bölümü otomatik oynat';

  @override
  String get autoPlayNextDesc =>
      'Bir bölüm bitince dizinin sonraki bölümüyle devam et.';

  @override
  String get defaultSpeed => 'Varsayılan hız';

  @override
  String get audioDelay => 'Ses gecikmesi';

  @override
  String get audioDelayDesc =>
      'Ses görüntüyle eşleşmiyorsa ayarlayın. Artı değer sesi geciktirir, eksi değer öne alır.';

  @override
  String get defaultAspect => 'Varsayılan en boy oranı';

  @override
  String get profilesSection => 'Profiller';

  @override
  String get profilesDesc =>
      'Her profilin kendi kaynakları, favorileri, geçmişi ve ebeveyn kilidi vardır.';

  @override
  String get manageProfiles => 'Profilleri yönet';

  @override
  String get sourcesSection => 'Kaynaklar';

  @override
  String get sourcesDesc => 'Bu profildeki M3U listeleri ve Xtream hesapları.';

  @override
  String get manageSources => 'Kaynakları yönet';

  @override
  String get guideSection => 'Yayın akışı';

  @override
  String get guideSectionDesc => 'Kaynaklarının program verilerini güncelle.';

  @override
  String get refreshAllGuides => 'Tüm yayın akışlarını yenile';

  @override
  String get parentalSection => 'Ebeveyn denetimi';

  @override
  String get parentalDesc => 'Kategorileri 4 haneli PIN ile gizle.';

  @override
  String get manageParental => 'Ebeveyn denetimini ayarla';

  @override
  String get storageSection => 'Depolama';

  @override
  String get clearHistory => 'İzleme geçmişini temizle';

  @override
  String get clearHistoryDesc =>
      'Bu profildeki izlemeye devam et ve son kanallar listesini siler.';

  @override
  String get clearHistoryDone => 'İzleme geçmişi temizlendi.';

  @override
  String get clearHistoryConfirm => 'İzleme geçmişi temizlensin mi?';

  @override
  String get clearHistoryConfirmMessage =>
      'Bu profildeki film ve bölüm ilerlemeleri kaybolur.';

  @override
  String get aboutSection => 'Hakkında';

  @override
  String versionLabel(String version) {
    return 'Sürüm $version';
  }

  @override
  String get checkUpdates => 'Güncellemeleri denetle';

  @override
  String get updateTitle => 'Yazılım güncellemesi';

  @override
  String get updateChecking => 'Güncellemeler denetleniyor…';

  @override
  String get updateUpToDate => 'En son sürümü kullanıyorsun.';

  @override
  String updateAvailable(String version) {
    return '$version sürümü mevcut';
  }

  @override
  String get updateNotes => 'Yenilikler';

  @override
  String get updateDownload => 'Güncellemeyi indir';

  @override
  String updateDownloading(int percent) {
    return 'İndiriliyor… %$percent';
  }

  @override
  String get updateReady => 'Güncelleme indirildi. Kuruluma geçebilirsin.';

  @override
  String get updateInstall => 'Güncellemeyi kur';

  @override
  String get updateInstalling => 'Yükleyici açılıyor…';

  @override
  String get updateFailed => 'Güncelleme denetlenemedi.';

  @override
  String get updateDownloadFailed => 'İndirme başarısız. Tekrar dene.';

  @override
  String get updateVerifyFailed => 'İndirilen dosya doğrulanamadı.';

  @override
  String get updatePermissionNeeded =>
      'Güncellemeleri yüklemek için HStream\'e izin ver, sonra yeniden Kur\'a dokun.';

  @override
  String get updateInstallStarted => 'Kurulum için sistem istemini izle.';

  @override
  String get updateNoAsset => 'Bu sürümde kurulacak APK yok.';

  @override
  String get updateInstallBlocked => 'Yükleyici başlatılamadı.';

  @override
  String get updateNetworkError => 'Güncelleme sunucusuna ulaşılamadı.';

  @override
  String get licenses => 'Açık kaynak lisansları';

  @override
  String get releaseNotesTitle => 'HStream 2\'de neler değişti';

  @override
  String get releaseNotesBody =>
      'HStream 2 baştan yazıldı. Eski ayarlar ve listeler aktarılmaz; kaynaklarını yeniden ekle ve eski liste dosyalarını cihazından kaldır.';

  @override
  String get server => 'Sunucu';

  @override
  String lastSync(String when) {
    return 'Son güncelleme: $when';
  }

  @override
  String get neverSynced => 'Hiç güncellenmedi';

  @override
  String get refresh => 'Yenile';

  @override
  String get refreshSource => 'İçeriği ve yayın akışını yenile';

  @override
  String get editSource => 'Kaynağı düzenle';

  @override
  String get deleteSource => 'Kaynağı sil';

  @override
  String deleteSourceConfirm(String name) {
    return '\"$name\" silinsin mi?';
  }

  @override
  String get deleteSourceConfirmMessage =>
      'Kanalları, filmleri, dizileri, favorileri ve geçmişi bu profilden kaldırılır.';

  @override
  String sourceRefreshed(String name) {
    return '$name güncellendi';
  }

  @override
  String sourceRefreshFailed(String name) {
    return '$name güncellenemedi';
  }

  @override
  String get addSourceSource => 'Kaynak ekle';

  @override
  String get epgUrlLabel => 'Yayın akışı bağlantısı (isteğe bağlı)';

  @override
  String get epgUrlInvalid =>
      'Geçerli bir http(s) bağlantısı gir veya boş bırak.';

  @override
  String get userAgentLabel => 'User-Agent (isteğe bağlı)';

  @override
  String get credentialsNote =>
      'Giriş bilgileri yalnızca cihazın güvenli deposunda tutulur.';

  @override
  String get changeCredentials => 'Kullanıcı adını veya şifreyi değiştir';

  @override
  String get credentialsUpdated => 'Giriş bilgileri güncellendi.';

  @override
  String get kindXtream => 'Xtream Codes';

  @override
  String get kindM3uUrl => 'M3U Listesi (Bağlantı)';

  @override
  String get kindM3uFile => 'Yerel Dosya (M3U)';

  @override
  String get noSourcesMessageShort => 'İzlemeye başlamak için bir kaynak ekle.';

  @override
  String get resyncAll => 'Tüm kaynakları yenile';

  @override
  String get resyncAllDone => 'Tüm kaynaklar yenilendi.';

  @override
  String get syncRunning => 'Yenileniyor…';

  @override
  String get profilesTitle => 'Profiller';

  @override
  String get addProfile => 'Profil ekle';

  @override
  String get profileNameLabel => 'Profil adı';

  @override
  String get profileNameRequired => 'Bir profil adı gir.';

  @override
  String get renameProfile => 'Profili yeniden adlandır';

  @override
  String get deleteProfile => 'Profili sil';

  @override
  String deleteProfileConfirm(String name) {
    return '\"$name\" silinsin mi?';
  }

  @override
  String get deleteProfileConfirmMessage =>
      'Bu profilin kaynakları, favorileri, geçmişi ve ebeveyn kilidi kaldırılır.';

  @override
  String get lastProfileHint => 'Tek profili silemezsin.';

  @override
  String profileSwitched(String name) {
    return '$name profiline geçildi';
  }

  @override
  String get parentalTitle => 'Ebeveyn denetimi';

  @override
  String get parentalCreatePin => '4 haneli PIN oluştur';

  @override
  String get parentalEnterPin => 'PIN\'ini gir';

  @override
  String get parentalConfirmPin => 'PIN\'i yinele';

  @override
  String get parentalPinMismatch => 'PIN\'ler eşleşmiyor.';

  @override
  String get parentalPinInvalid => 'Tam 4 hane gir.';

  @override
  String get parentalPinWrong => 'PIN yanlış.';

  @override
  String get parentalPinTooMany => 'Çok fazla deneme. Biraz bekle.';

  @override
  String get parentalPinSet => 'PIN kaydedildi.';

  @override
  String get parentalPinChanged => 'PIN değiştirildi.';

  @override
  String get parentalPinRemoved => 'PIN kaldırıldı. Kilitler temizlendi.';

  @override
  String get parentalChangePin => 'PIN\'i değiştir';

  @override
  String get parentalRemovePin => 'PIN\'i kaldır';

  @override
  String get parentalLockCategories => 'Kilitli kategoriler';

  @override
  String get parentalLockCategoriesDesc =>
      'Kilitli kategoriler ve içerikleri Canlı, Filmler, Diziler ve Aramada gizlenir.';

  @override
  String get parentalNoCategories =>
      'Henüz kilitlenecek kategori yok. Önce bir kaynak ekle.';

  @override
  String get parentalIntro =>
      '4 haneli bir PIN belirle, ardından gizlemek istediğin kategorileri seç. PIN bu cihazda tuzlu özet olarak saklanır.';

  @override
  String get parentalUnlockedNote => 'Kategoriler bu oturum için açık.';

  @override
  String get parentalCategoryKindLive => 'Canlı';

  @override
  String get parentalCategoryKindMovies => 'Filmler';

  @override
  String get parentalCategoryKindSeries => 'Diziler';

  @override
  String get removePinConfirm => 'Ebeveyn PIN\'i kaldırılsın mı?';

  @override
  String get removePinConfirmMessage =>
      'Bu profildeki tüm kategori kilitleri kaldırılır.';

  @override
  String get pinContinue => 'Devam et';

  @override
  String sleepTimerChip(int minutes) {
    return '$minutes dk';
  }

  @override
  String get active => 'Etkin';

  @override
  String get noEpisodes => 'Bu dizi için bölüm bulunamadı.';

  @override
  String nowPlaying(String channel) {
    return '$channel kanalında şimdi';
  }

  @override
  String channelsCount(int count) {
    return '$count kanal';
  }

  @override
  String moviesCount(int count) {
    return '$count film';
  }

  @override
  String seriesCount(int count) {
    return '$count dizi';
  }

  @override
  String get backToTop => 'Başa dön';

  @override
  String get allFavorites => 'Favoriler';

  @override
  String get unlockCategory => 'Kilitli kategori. Görmek için PIN gir.';

  @override
  String get switchProfile => 'Profil değiştir';

  @override
  String get releaseNotes => 'Sürüm notları';

  @override
  String get updateLater => 'Daha sonra';

  @override
  String get connect => 'Bağlan';

  @override
  String get showPassword => 'Şifreyi göster';

  @override
  String get hidePassword => 'Şifreyi gizle';

  @override
  String get syncStageReadingFile => 'Dosya okunuyor…';

  @override
  String get descriptionTitle => 'Açıklama';

  @override
  String get episodesInSeason => 'Bu sezondaki bölümler';

  @override
  String get hapticFeedback => 'Dokunsal geri bildirim';

  @override
  String get hapticFeedbackDesc => 'Düğmelere dokununca hafif titreşim verir.';

  @override
  String get download => 'İndir';

  @override
  String get downloads => 'İndirilenler';

  @override
  String downloading(int percent) {
    return 'İndiriliyor… %$percent';
  }

  @override
  String get downloaded => 'İndirildi';

  @override
  String get downloadQueued => 'Sırada';

  @override
  String get downloadFailed => 'İndirilemedi';

  @override
  String get deleteDownload => 'İndirmeyi sil';

  @override
  String get downloadDeleted => 'İndirme silindi.';

  @override
  String get downloadStarted => 'İndirme başladı.';

  @override
  String leftOffAt(String time) {
    return 'Kaldığın yer: $time';
  }

  @override
  String get fullscreen => 'Tam ekran';

  @override
  String get exitFullscreen => 'Küçük ekran';

  @override
  String get lockControls => 'Kontrolleri kilitle';

  @override
  String get unlockControls => 'Kilidi aç';

  @override
  String get themeDarkRed => 'Bordo';

  @override
  String get themeDarkNavy => 'Okyanus';

  @override
  String get themeDarkEmerald => 'Zümrüt';

  @override
  String get quickAccessDesc => 'Ana ekranda göstereceğin kısayolları seç.';

  @override
  String get activeDownloads => 'Aktif indirmeler';

  @override
  String get completedDownloads => 'Tamamlananlar';

  @override
  String get downloadEmptyTitle => 'Henüz indirme yok';

  @override
  String get downloadEmptyMessage =>
      'İndirdiğin film ve bölümler burada görünür.';

  @override
  String get otherDownloads => 'Diğer indirmeler';

  @override
  String get removeRecent => 'Listeden kaldır';

  @override
  String get removeRecentTitle => 'Listeden kaldırılsın mı?';

  @override
  String get removeRecentMessage => 'Bu içerik izleme geçmişinden kaldırılır.';

  @override
  String get removedFromRecents => 'Listeden kaldırıldı.';

  @override
  String get qualityLabel => 'Kalite';

  @override
  String get playerSettings => 'Oynatıcı ayarları';

  @override
  String get nextEpisode => 'Sonraki bölüm';

  @override
  String get previousEpisode => 'Önceki bölüm';

  @override
  String get audioAndSubtitles => 'Ses ve Altyazı';

  @override
  String get pause => 'Duraklat';

  @override
  String get downloadInProgress => 'İndiriliyor…';

  @override
  String get themeSystemDesc => 'Cihazının temasını izler.';

  @override
  String get themeLightDesc => 'Aydınlık, sade arayüz.';

  @override
  String get themeDarkDesc => 'Koyu mor gece görünümü.';

  @override
  String get themeDarkRedDesc => 'Koyu kırmızı tonlar.';

  @override
  String get themeDarkNavyDesc => 'Koyu lacivert tonlar.';

  @override
  String get themeDarkEmeraldDesc => 'Koyu zümrüt tonlar.';

  @override
  String get readMore => 'Devamını oku';

  @override
  String get showLess => 'Daha az';

  @override
  String get bufferHighStability => 'Yüksek tampon';

  @override
  String get bufferHighStabilityDesc =>
      'Yavaş veya dalgalı bağlantılarda takılmayı azaltır; daha fazla bellek kullanır.';

  @override
  String get activeProfile => 'Aktif profil';

  @override
  String get moreOptions => 'Seçenekler';

  @override
  String get bufferSettings => 'Tampon ayarı';

  @override
  String quickAccessSelected(int count, int total) {
    return '$count / $total seçili';
  }

  @override
  String audioAutoDesc(String language) {
    return 'Uygulama dili: $language';
  }

  @override
  String get playerTracksHint => 'Seçimin bu dizi için hatırlanır.';

  @override
  String get animations => 'Animasyonlar';

  @override
  String get animationsDesc =>
      'Yumuşak geçişler ve hareket efektleri. En yüksek hız için kapatın.';

  @override
  String get gridView => 'Izgara görünümü';

  @override
  String get listView => 'Liste görünümü';

  @override
  String get volume => 'Ses';

  @override
  String get brightness => 'Parlaklık';
}
