import 'dart:convert';

/// Baytlardan metin çözer.
///
/// Önce kesin UTF-8 dener. Veri geçerli UTF-8 değilse Windows-1254
/// (Latin-5) kod sayfasına düşer. Böylece UTF-8 olmayan M3U listeleri ve
/// XMLTV dosyalarındaki Türkçe karakterler bozulmaz.
String decodeTextBytes(List<int> bytes) {
  if (bytes.isEmpty) return '';
  var data = bytes;
  if (data.length >= 3 &&
      data[0] == 0xEF &&
      data[1] == 0xBB &&
      data[2] == 0xBF) {
    data = data.sublist(3);
  }
  try {
    return utf8.decode(data);
  } on FormatException {
    return decodeWindows1254(data);
  }
}

const Map<int, String> _cp1254Extras = {
  0x80: '€',
  0x82: '‚',
  0x83: 'ƒ',
  0x84: '„',
  0x85: '…',
  0x86: '†',
  0x87: '‡',
  0x88: 'ˆ',
  0x89: '‰',
  0x8A: 'Š',
  0x8B: '‹',
  0x8C: 'Œ',
  0x91: '‘',
  0x92: '’',
  0x93: '“',
  0x94: '”',
  0x95: '•',
  0x96: '–',
  0x97: '—',
  0x98: '˜',
  0x99: '™',
  0x9A: 'š',
  0x9B: '›',
  0x9C: 'œ',
  0xD0: 'Ğ',
  0xDD: 'İ',
  0xDE: 'Ş',
  0xF0: 'ğ',
  0xFD: 'ı',
  0xFE: 'ş',
};

/// Windows-1254 baytlarını metne çevirir. Türkçe'ye özgü altı harf dışında
/// 0xA0–0xFF aralığı Latin-1 ile aynıdır.
String decodeWindows1254(List<int> bytes) {
  final buffer = StringBuffer();
  for (final byte in bytes) {
    if (byte < 0x80) {
      buffer.writeCharCode(byte);
      continue;
    }
    final extra = _cp1254Extras[byte];
    if (extra != null) {
      buffer.write(extra);
    } else if (byte >= 0xA0 || byte == 0xA0) {
      buffer.writeCharCode(byte);
    } else {
      buffer.write(' ');
    }
  }
  return buffer.toString();
}
