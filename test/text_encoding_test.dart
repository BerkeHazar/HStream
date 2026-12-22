import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hstream/core/utils/search_text.dart';
import 'package:hstream/core/utils/text_encoding.dart';

void main() {
  test('UTF-8 baytları Türkçe karakterlerle çözülür', () {
    final bytes = utf8.encode('Türkçe Şarkı ĞİŞğış');
    expect(decodeTextBytes(bytes), 'Türkçe Şarkı ĞİŞğış');
  });

  test('UTF-8 BOM atılır', () {
    final bytes = <int>[0xEF, 0xBB, 0xBF, ...utf8.encode('İstanbul')];
    expect(decodeTextBytes(bytes), 'İstanbul');
  });

  test('geçersiz UTF-8 Windows-1254 olarak çözülür', () {
    // "ĞİŞğışçöü" kelimesinin Windows-1254 baytları.
    final bytes = <int>[
      0xD0, 0xDD, 0xDE, 0xF0, 0xFD, 0xFE, 0xE7, 0xF6, 0xFC,
    ];
    expect(decodeTextBytes(bytes), 'ĞİŞğışçöü');
  });

  test('Türkçe büyük harf dönüşümü i ve ı harflerini korur', () {
    expect(
      toLocaleUpperCase('Dizi İstanbul ışık'),
      'DİZİ İSTANBUL IŞIK',
    );
  });
}
