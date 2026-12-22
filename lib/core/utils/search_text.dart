/// Arama ve sıralama için metin normalizasyonu.
///
/// Türkçe'ye özgü büyük/küçük harf ve aksan farklarını tek biçime indirger:
/// `İ`, `I`, `ı`, `i` → `i`; `ç→c, ğ→g, ö→o, ş→s, ü→u, â→a`. Böylece FTS5
/// aramasında "ISTANBUL", "İstanbul" ve "istanbul" aynı sonucu verir.
library;

const Map<String, String> _foldMap = {
  'İ': 'i',
  'I': 'i',
  'ı': 'i',
  'Ç': 'c',
  'ç': 'c',
  'Ğ': 'g',
  'ğ': 'g',
  'Ö': 'o',
  'ö': 'o',
  'Ş': 's',
  'ş': 's',
  'Ü': 'u',
  'ü': 'u',
  'Â': 'a',
  'â': 'a',
  'Î': 'i',
  'î': 'i',
  'Û': 'u',
  'û': 'u',
  'É': 'e',
  'é': 'e',
  'È': 'e',
  'è': 'e',
  'Ê': 'e',
  'ê': 'e',
  'Á': 'a',
  'á': 'a',
  'À': 'a',
  'à': 'a',
  'Ä': 'a',
  'ä': 'a',
  'Ë': 'e',
  'ë': 'e',
  'Ï': 'i',
  'ï': 'i',
  'Ñ': 'n',
  'ñ': 'n',
};

/// Metni arama için sadeleştirir (küçük harf, aksansız, tek boşluklu).
String normalizeSearchText(String input) {
  final buffer = StringBuffer();
  var lastWasSpace = true;
  for (final rune in input.runes) {
    final ch = String.fromCharCode(rune);
    final mapped = _foldMap[ch];
    final out = mapped ?? ch.toLowerCase();
    if (out.trim().isEmpty) {
      if (!lastWasSpace) {
        buffer.write(' ');
        lastWasSpace = true;
      }
      continue;
    }
    buffer.write(out);
    lastWasSpace = false;
  }
  return buffer.toString().trim();
}

/// Türkçe kurallarına uygun büyük harfe çevirir.
///
/// Dart'ın [String.toUpperCase] metodu Türkçe'ye duyarsızdır: `i` harfini
/// `I` yapar. Bu yardımcı `i` → `İ`, `ı` → `I` dönüşümünü önce uygular.
String toLocaleUpperCase(String input) {
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    switch (rune) {
      case 0x69: // i
        buffer.write('İ');
      case 0x131: // ı
        buffer.write('I');
      default:
        buffer.write(String.fromCharCode(rune).toUpperCase());
    }
  }
  return buffer.toString();
}

/// FTS5 MATCH sorgusu üretir. Her kelime önek (`*`) olarak aranır; özel
/// karakterler temizlenir. Boş sorguda boş string döner.
String buildFtsQuery(String query) {
  final normalized = normalizeSearchText(query);
  if (normalized.isEmpty) return '';
  final tokens = normalized
      .split(' ')
      .map((t) => t.replaceAll(RegExp(r'[^a-z0-9]'), ''))
      .where((t) => t.isNotEmpty)
      .take(8)
      .toList();
  if (tokens.isEmpty) return '';
  return tokens.map((t) => '"$t"*').join(' ');
}

const List<String> _adultKeywords = [
  'adult',
  'xxx',
  'porn',
  'porno',
  'erotic',
  'erotik',
  'erotica',
  '18+',
  '+18',
  'yetiskin',
  'brazzers',
  'onlyfans',
  'hentai',
  'nsfw',
];

/// Kategori / içerik adı yetişkin içerik izlenimi veriyor mu?
///
/// Yalnızca öneri amaçlıdır; kilidi kullanıcı açıkça açar.
bool looksAdult(String text) {
  final n = normalizeSearchText(text);
  for (final keyword in _adultKeywords) {
    if (n.contains(keyword)) return true;
  }
  return false;
}
