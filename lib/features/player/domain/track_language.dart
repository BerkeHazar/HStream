import 'player_service.dart';

/// Ses ve altyazı parçalarının dil adlarını ve kodek etiketlerini üretir.
///
/// Kaynaklardan gelen dil kodları (`tur`, `eng`, `ger`, `tr`, `en-US` ...) ve
/// başlıklar (`Turkish`, `Türkçe 5.1`, `Almanca`) tek bir kanonik koda indirgenir
/// ve arayüz diline göre tam adla gösterilir. Böylece listede `tur` gibi ham
/// kodlar görünmez.

/// Kanonik kod → (Türkçe ad, İngilizce ad).
const Map<String, (String, String)> _languageNames = {
  'tr': ('Türkçe', 'Turkish'),
  'en': ('İngilizce', 'English'),
  'de': ('Almanca', 'German'),
  'fr': ('Fransızca', 'French'),
  'es': ('İspanyolca', 'Spanish'),
  'it': ('İtalyanca', 'Italian'),
  'pt': ('Portekizce', 'Portuguese'),
  'ru': ('Rusça', 'Russian'),
  'ar': ('Arapça', 'Arabic'),
  'nl': ('Hollandaca', 'Dutch'),
  'pl': ('Lehçe', 'Polish'),
  'ja': ('Japonca', 'Japanese'),
  'ko': ('Korece', 'Korean'),
  'zh': ('Çince', 'Chinese'),
  'hi': ('Hintçe', 'Hindi'),
  'fa': ('Farsça', 'Persian'),
  'el': ('Yunanca', 'Greek'),
  'sv': ('İsveççe', 'Swedish'),
  'no': ('Norveççe', 'Norwegian'),
  'nb': ('Norveççe (Bokmål)', 'Norwegian Bokmål'),
  'nn': ('Norveççe (Nynorsk)', 'Norwegian Nynorsk'),
  'da': ('Danca', 'Danish'),
  'fi': ('Fince', 'Finnish'),
  'cs': ('Çekçe', 'Czech'),
  'hu': ('Macarca', 'Hungarian'),
  'ro': ('Romence', 'Romanian'),
  'uk': ('Ukraynaca', 'Ukrainian'),
  'bg': ('Bulgarca', 'Bulgarian'),
  'sr': ('Sırpça', 'Serbian'),
  'hr': ('Hırvatça', 'Croatian'),
  'bs': ('Boşnakça', 'Bosnian'),
  'sk': ('Slovakça', 'Slovak'),
  'sl': ('Slovence', 'Slovenian'),
  'he': ('İbranice', 'Hebrew'),
  'id': ('Endonezce', 'Indonesian'),
  'ms': ('Malayca', 'Malay'),
  'th': ('Tayca', 'Thai'),
  'vi': ('Vietnamca', 'Vietnamese'),
  'tl': ('Tagalogca', 'Tagalog'),
  'sw': ('Svahilice', 'Swahili'),
  'af': ('Afrikaanca', 'Afrikaans'),
  'sq': ('Arnavutça', 'Albanian'),
  'hy': ('Ermenice', 'Armenian'),
  'az': ('Azerbaycanca', 'Azerbaijani'),
  'be': ('Belarusça', 'Belarusian'),
  'bn': ('Bengalce', 'Bengali'),
  'ca': ('Katalanca', 'Catalan'),
  'et': ('Estonca', 'Estonian'),
  'eu': ('Baskça', 'Basque'),
  'gl': ('Galiçyaca', 'Galician'),
  'ka': ('Gürcüce', 'Georgian'),
  'gu': ('Güceratça', 'Gujarati'),
  'kn': ('Kannada dili', 'Kannada'),
  'kk': ('Kazakça', 'Kazakh'),
  'ky': ('Kırgızca', 'Kyrgyz'),
  'lv': ('Letonca', 'Latvian'),
  'lt': ('Litvanca', 'Lithuanian'),
  'mk': ('Makedonca', 'Macedonian'),
  'ml': ('Malayalam dili', 'Malayalam'),
  'mr': ('Marathi dili', 'Marathi'),
  'mn': ('Moğolca', 'Mongolian'),
  'ne': ('Nepalce', 'Nepali'),
  'pa': ('Pencapça', 'Punjabi'),
  'ps': ('Peştuca', 'Pashto'),
  'si': ('Seylanca', 'Sinhala'),
  'so': ('Somalice', 'Somali'),
  'ta': ('Tamilce', 'Tamil'),
  'te': ('Teluguca', 'Telugu'),
  'tg': ('Tacikçe', 'Tajik'),
  'tk': ('Türkmençe', 'Turkmen'),
  'ur': ('Urduca', 'Urdu'),
  'uz': ('Özbekçe', 'Uzbek'),
  'cy': ('Galce', 'Welsh'),
  'ga': ('İrlandaca', 'Irish'),
  'is': ('İzlandaca', 'Icelandic'),
  'mt': ('Maltaca', 'Maltese'),
  'la': ('Latince', 'Latin'),
  'eo': ('Esperanto', 'Esperanto'),
  'ku': ('Kürtçe', 'Kurdish'),
  'yi': ('Yidiş', 'Yiddish'),
  'jv': ('Cava dili', 'Javanese'),
  'su': ('Sunda dili', 'Sundanese'),
  'my': ('Burmaca', 'Burmese'),
  'km': ('Kmerce', 'Khmer'),
  'lo': ('Laoca', 'Lao'),
  'ast': ('Asturyasça', 'Asturian'),
};

/// Yerlisi olduğu dildeki adlar (dil seçicide gösterilir).
const Map<String, String> _nativeLanguageNames = {
  'tr': 'Türkçe',
  'en': 'English',
};

/// Kanonik kod → tanınan tüm yazımlar (kodlar ve dil adları).
final Map<String, String> _aliases = _buildAliases();

Map<String, String> _buildAliases() {
  final map = <String, String>{};
  const extra = <String, List<String>>{
    'tr': ['tur', 'turkish', 'türkçe', 'turkce', 'türk'],
    'en': ['eng', 'english', 'ingilizce'],
    'de': ['ger', 'deu', 'german', 'deutsch', 'almanca'],
    'fr': [
      'fre',
      'fra',
      'french',
      'français',
      'francais',
      'fransızca',
      'fransizca',
    ],
    'es': ['spa', 'spanish', 'español', 'espanol', 'ispanyolca'],
    'it': ['ita', 'italian', 'italiano', 'italyanca'],
    'pt': [
      'por',
      'portuguese',
      'português',
      'portugues',
      'portekizce',
    ],
    'ru': ['rus', 'russian', 'русский', 'rusça', 'rusca'],
    'ar': ['ara', 'arabic', 'العربية', 'arapça', 'arapca'],
    'nl': ['dut', 'nld', 'dutch', 'nederlands', 'hollandaca'],
    'pl': ['pol', 'polish', 'polski', 'lehçe', 'lehce'],
    'ja': ['jpn', 'japanese', '日本語', 'japonca'],
    'ko': ['kor', 'korean', '한국어', 'korece'],
    'zh': ['chi', 'zho', 'chinese', '中文', 'mandarin', 'çince', 'cince'],
    'hi': ['hin', 'hindi', 'hintçe', 'hintce'],
    'fa': ['per', 'fas', 'persian', 'farsi', 'farsça', 'farsa'],
    'el': ['gre', 'ell', 'greek', 'ελληνικά', 'yunanca'],
    'sv': ['swe', 'swedish', 'svenska', 'isveççe', 'isvecce'],
    'no': ['nor', 'norwegian', 'norsk', 'norveççe', 'norvecce'],
    'nb': ['nob', 'bokmål', 'bokmal'],
    'nn': ['nno', 'nynorsk'],
    'da': ['dan', 'danish', 'dansk', 'danca'],
    'fi': ['fin', 'finnish', 'suomi', 'fince'],
    'cs': ['cze', 'ces', 'czech', 'čeština', 'cestina', 'çekçe', 'cekce'],
    'hu': ['hun', 'hungarian', 'magyar', 'macarca'],
    'ro': ['rum', 'ron', 'romanian', 'română', 'romana', 'romence'],
    'uk': ['ukr', 'ukrainian', 'українська', 'ukraynaca'],
    'bg': ['bul', 'bulgarian', 'български', 'bulgarca'],
    'sr': ['srp', 'serbian', 'srpski', 'српски', 'sırpça', 'sirpca'],
    'hr': ['hrv', 'croatian', 'hrvatski', 'hırvatça', 'hirvatca'],
    'bs': ['bos', 'bosnian', 'bosanski', 'boşnakça', 'bosnakca'],
    'sk': ['slo', 'slk', 'slovak', 'slovenčina', 'slovencina', 'slovakça'],
    'sl': ['slv', 'slovenian', 'slovenščina', 'slovenscina', 'slovence'],
    'he': ['heb', 'iw', 'hebrew', 'עברית', 'ibranice'],
    'id': ['ind', 'indonesian', 'bahasa indonesia', 'endonezce'],
    'ms': ['may', 'msa', 'malay', 'bahasa melayu', 'malayca'],
    'th': ['tha', 'thai', 'ไทย', 'tayca'],
    'vi': ['vie', 'vietnamese', 'tiếng việt', 'vietnamca'],
    'tl': ['tgl', 'tagalog', 'filipino', 'tagalogca'],
    'sw': ['swa', 'swahili', 'svahilice'],
    'af': ['afr', 'afrikaans', 'afrikaanca'],
    'sq': ['alb', 'sqi', 'albanian', 'shqip', 'arnavutça', 'arnavutca'],
    'hy': ['arm', 'hye', 'armenian', 'հայերեն', 'ermenice'],
    'az': ['aze', 'azerbaijani', 'azərbaycanca', 'azerbaycanca'],
    'be': ['bel', 'belarusian', 'belarusça', 'belarusca'],
    'bn': ['ben', 'bengali', 'bangla', 'bengalce'],
    'ca': ['cat', 'catalan', 'català', 'katalanca'],
    'et': ['est', 'estonian', 'eesti', 'estonca'],
    'eu': ['baq', 'eus', 'basque', 'euskara', 'baskça', 'baskca'],
    'gl': ['glg', 'galician', 'galego', 'galiçyaca', 'galicyaca'],
    'ka': ['geo', 'kat', 'georgian', 'ქართული', 'gürcüce', 'gurcuce'],
    'gu': ['guj', 'gujarati', 'güceratça', 'guceratca'],
    'kk': ['kaz', 'kazakh', 'қазақша', 'kazakça', 'kazakca'],
    'ky': ['kir', 'kyrgyz', 'kırgızca', 'kirgizca'],
    'lv': ['lav', 'latvian', 'latviešu', 'letonca'],
    'lt': ['lit', 'lithuanian', 'lietuvių', 'litvanca'],
    'mk': ['mac', 'mkd', 'macedonian', 'македонски', 'makedonca'],
    'mn': ['mon', 'mongolian', 'монгол', 'moğolca', 'mogolca'],
    'uz': ['uzb', 'uzbek', 'özbekçe', 'ozbekce'],
    'cy': ['wel', 'cym', 'welsh', 'galce'],
    'ga': ['gle', 'irish', 'irlandaca'],
    'is': ['ice', 'isl', 'icelandic', 'íslenska', 'izlandaca'],
    'ku': ['kur', 'kurdish', 'kurdî', 'kürtçe', 'kurtce'],
    'la': ['lat', 'latin', 'latince'],
    'my': ['bur', 'mya', 'burmese', 'burmaca'],
    'km': ['khm', 'khmer', 'kmerce'],
    'lo': ['lao', 'laoca'],
  };
  for (final code in _languageNames.keys) {
    map[code] = code;
    map[_fold(code)] = code;
  }
  extra.forEach((code, aliases) {
    for (final alias in aliases) {
      map[alias] = code;
      map[_fold(alias)] = code;
    }
  });
  // Tanınmayan/geçersiz kodlar dil adı sayılmaz.
  for (final ignored in ['und', 'unknown', 'mul', 'mis', 'zxx', 'none']) {
    map.remove(ignored);
  }
  return map;
}

const Map<String, String> _foldMap = {
  'ı': 'i',
  'İ': 'i',
  'i': 'i',
  'ş': 's',
  'Ş': 's',
  'ğ': 'g',
  'Ğ': 'g',
  'ü': 'u',
  'Ü': 'u',
  'ö': 'o',
  'Ö': 'o',
  'ç': 'c',
  'Ç': 'c',
  'â': 'a',
  'î': 'i',
  'û': 'u',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'ë': 'e',
  'á': 'a',
  'à': 'a',
  'ä': 'a',
  'ã': 'a',
  'å': 'a',
  'ñ': 'n',
  'ó': 'o',
  'ò': 'o',
  'ô': 'o',
  'õ': 'o',
  'ú': 'u',
  'ù': 'u',
  'ý': 'y',
  'ß': 'ss',
};

String _fold(String input) {
  final lower = input.toLowerCase();
  final buffer = StringBuffer();
  for (final rune in lower.runes) {
    // 'İ'.toLowerCase() bazı platformlarda 'i' + birleştirici nokta üretir.
    if (rune == 0x0307) continue;
    final ch = String.fromCharCode(rune);
    final mapped = _foldMap[ch] ?? ch;
    if (RegExp(r'[a-z0-9\s]').hasMatch(mapped)) {
      buffer.write(mapped);
    } else if (RegExp(r'[^\u0000-\u007F]').hasMatch(mapped)) {
      // Latin dışı alfabeler (Kiril, Yunan, CJK, Arapça...) olduğu gibi kalır.
      buffer.write(mapped);
    } else {
      buffer.write(' ');
    }
  }
  return buffer.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}

String? _resolveToken(String token) {
  final folded = _fold(token);
  if (folded.isEmpty) return null;
  return _aliases[folded] ?? _aliases[folded.replaceAll(' ', '')];
}

/// Ham dil kodunu (`tur`, `eng`, `tr-TR`, `ger` ...) kanonik iki harfli koda
/// çevirir. Tanınmıyorsa `null` döner.
String? canonicalLanguageCode(String? raw) {
  if (raw == null) return null;
  final value = raw.trim().toLowerCase();
  if (value.isEmpty) return null;
  // "en-US", "pt_BR", "zh-Hans" → birincil alt etiket.
  final primary = value.split(RegExp(r'[-_\s]')).first;
  final direct = _resolveToken(primary) ?? _resolveToken(value);
  if (direct != null) return direct;
  // Başlık biçimindeki değerler: "Turkish 5.1", "Almanca (AC3)".
  for (final token in value.split(RegExp(r'[^\p{L}\p{N}]+', unicode: true))) {
    final code = _resolveToken(token);
    if (code != null) return code;
  }
  // "Türkçe5.1" gibi bitişik yazımlar için harf dizilerini de dene.
  for (final match in RegExp(r'\p{L}+', unicode: true).allMatches(value)) {
    final code = _resolveToken(match.group(0)!);
    if (code != null) return code;
  }
  return null;
}

/// Dilin arayüz dilindeki tam adı (ör. `tr` → Türkçe / Turkish).
String? localizedLanguageName(String? raw, {required bool turkish}) {
  final code = canonicalLanguageCode(raw);
  if (code == null) return null;
  final names = _languageNames[code];
  if (names == null) return null;
  return turkish ? names.$1 : names.$2;
}

/// Dilin kendi dilindeki adı (`Türkçe`, `English`). Bilinmiyorsa `null`.
String? nativeLanguageName(String? code) {
  final canonical = canonicalLanguageCode(code);
  if (canonical == null) return null;
  return _nativeLanguageNames[canonical] ?? _languageNames[canonical]?.$1;
}

/// Dil kodunun bilinen bir dil olup olmadığını söyler.
bool isKnownLanguage(String? raw) => canonicalLanguageCode(raw) != null;

String? trackDisplayCodec(String? raw) {
  final value = raw?.trim().toLowerCase();
  if (value == null || value.isEmpty) return null;
  return switch (value) {
    'ac3' || 'a52' => 'AC-3',
    'eac3' || 'eac-3' => 'E-AC-3',
    'dts' => 'DTS',
    'dts-hd' || 'dtshd' || 'dts_hd' || 'dts-hd ma' || 'dts-hdma' =>
      'DTS-HD',
    'truehd' || 'true-hd' => 'TrueHD',
    'aac' || 'aac_latm' => 'AAC',
    'flac' => 'FLAC',
    'opus' => 'Opus',
    'mp3' => 'MP3',
    'mp2' => 'MP2',
    'vorbis' => 'Vorbis',
    'pcm' || 'pcm_s16le' || 'pcm_s24le' || 'pcm_s32le' => 'PCM',
    'subrip' || 'srt' => 'SRT',
    'ass' || 'ssa' => 'ASS',
    'webvtt' || 'vtt' => 'WebVTT',
    'mov_text' || 'tx3g' => 'TX3G',
    'hdmv_pgs_subtitle' || 'pgs' || 'sup' => 'PGS',
    'dvd_subtitle' || 'dvdsub' || 'dvd_sub' => 'DVD',
    'dvb_subtitle' || 'dvbsub' => 'DVB',
    'text' || 'plain' || 'unknown' || 'none' || 'auto' => null,
    _ => value.toUpperCase(),
  };
}

/// Başlıktaki dil adı/kodu dışındaki açıklayıcı kısmı ayıklar.
///
/// "Turkish 5.1" → "5.1", "English - SDH" → "SDH", "Türkçe" → `null`.
String? _extraTrackTitle(String title) {
  final trimmed = title.trim();
  if (trimmed.isEmpty) return null;
  final tokens = trimmed.split(RegExp(r'[\s\-–—/|,]+'));
  final kept = <String>[];
  var removedLanguage = false;
  for (final token in tokens) {
    if (token.trim().isEmpty) continue;
    if (_resolveToken(token) != null || canonicalLanguageCode(token) != null) {
      removedLanguage = true;
      continue;
    }
    kept.add(token);
  }
  final rest = kept.join(' ').trim();
  if (removedLanguage) {
    if (rest.isEmpty) return null;
    // Sadece sayı/noktalama kaldıysa ("(5.1)" gibi) yine de anlamlıdır.
    return rest;
  }
  // Dil kelimesi yoksa başlık olduğu gibi korunur.
  return trimmed;
}

/// Parça listesinde gösterilecek etiket ve alt açıklama.
///
/// - Etiket: arayüz dilinde tam dil adı (ör. "Almanca", "İngilizce").
/// - Alt satır: başlıktaki ek bilgi (5.1, SDH) ve kodek (AC-3, SRT).
({String label, String? subtitle}) trackDisplayInfo(
  PlayerTrackInfo track, {
  required bool turkish,
  required String fallback,
}) {
  final code =
      canonicalLanguageCode(track.language) ??
      canonicalLanguageCode(track.title);
  final languageName = code == null
      ? null
      : localizedLanguageName(code, turkish: turkish);
  final rawTitle = track.title?.trim();
  final extraTitle = (rawTitle == null || rawTitle.isEmpty)
      ? null
      : _extraTrackTitle(rawTitle);
  final codec = trackDisplayCodec(track.codec);

  final String label;
  final parts = <String>[];
  if (languageName != null) {
    label = languageName;
    if (extraTitle != null) parts.add(extraTitle);
    if (codec != null) parts.add(codec);
  } else if (extraTitle != null) {
    label = extraTitle;
    if (codec != null) parts.add(codec);
  } else if (codec != null) {
    label = codec;
  } else {
    label = fallback;
  }

  // Kodek başlıkta zaten yazıyorsa tekrar etme.
  final normalizedLabel = _fold(label);
  final normalizedExtra = extraTitle == null ? '' : _fold(extraTitle);
  final filtered = <String>[];
  for (final part in parts) {
    final folded = _fold(part);
    if (folded.isEmpty) continue;
    if (folded == normalizedLabel) continue;
    if (normalizedExtra.contains(folded) && part != extraTitle) continue;
    if (filtered.any((p) => _fold(p) == folded)) continue;
    filtered.add(part);
  }
  return (
    label: label,
    subtitle: filtered.isEmpty ? null : filtered.join(' · '),
  );
}

/// Uygulama diline uyan ilk ses parçasını bulur (önce dil koduna, sonra başlığa
/// bakar). Bulunamazsa `null`.
PlayerTrackInfo? findPreferredAudioTrack(
  List<PlayerTrackInfo> tracks,
  String languageCode,
) {
  final target = canonicalLanguageCode(languageCode);
  if (target == null) return null;
  for (final track in tracks) {
    if (canonicalLanguageCode(track.language) == target) return track;
  }
  for (final track in tracks) {
    if (canonicalLanguageCode(track.title) == target) return track;
  }
  return null;
}
