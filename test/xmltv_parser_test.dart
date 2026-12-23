import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hstream/features/epg/data/xmltv_parser.dart';

const _sampleXml = '''
<?xml version="1.0" encoding="UTF-8"?>
<tv generator-info-name="HStreamTest">
  <channel id="TRT1.tr">
    <display-name>TRT 1</display-name>
    <display-name>TRT 1 HD</display-name>
  </channel>
  <channel id="Star">
    <display-name>Star TV</display-name>
  </channel>
  <programme start="20261221200000 +0300" stop="20261221210000 +0300" channel="TRT1.tr">
    <title>Ana Haber</title>
    <desc>Günün gelişmeleri</desc>
    <category>Haber</category>
  </programme>
  <programme start="20261221190000 +0300" stop="20261221200000 +0300" channel="trt1.TR">
    <title lang="tr">Gündüz Kuşağı</title>
  </programme>
  <programme start="20261221200000 +0300" stop="20261221200000 +0300" channel="star">
    <title>Geçersiz süre</title>
  </programme>
  <programme start="notadate" stop="20261221210000 +0300" channel="star">
    <title>Bozuk tarih</title>
  </programme>
  <programme start="20261221210000 +0300" stop="20261221220000 +0300" channel="star">
    <title><![CDATA[Yıldız <Özel>]]></title>
  </programme>
</tv>
''';

void main() {
  group('parseXmltvDate', () {
    test('saat dilimli XMLTV tarihini UTC ye çevirir', () {
      expect(
        parseXmltvDate('20261221200000 +0300'),
        DateTime.utc(2026, 12, 21, 17, 0, 0),
      );
      expect(
        parseXmltvDate('20261221190000 -0230'),
        DateTime.utc(2026, 12, 21, 21, 30, 0),
      );
      expect(parseXmltvDate('20261221200000'), DateTime.utc(2026, 12, 21, 20));
      expect(
        parseXmltvDate('2026-12-21T20:00:00+03:00'),
        DateTime.utc(2026, 12, 21, 17),
      );
    });

    test('geçersiz tarihlerde null döner', () {
      expect(parseXmltvDate(null), isNull);
      expect(parseXmltvDate(''), isNull);
      expect(parseXmltvDate('notadate'), isNull);
      // Takvimde olmayan gün, geçersiz saat/dakika/saniye ve bozuk ofset.
      expect(parseXmltvDate('20260231120000'), isNull);
      expect(parseXmltvDate('20261221240000'), isNull);
      expect(parseXmltvDate('20261221206000'), isNull);
      expect(parseXmltvDate('20261221200060'), isNull);
      expect(parseXmltvDate('20261221200000 +9999'), isNull);
    });

    test('saat dilimsiz ISO tarihi yerel saat değil UTC kabul edilir', () {
      expect(
        parseXmltvDate('2026-12-21T20:00:00'),
        DateTime.utc(2026, 12, 21, 20),
      );
      expect(
        parseXmltvDate('2026-12-21 20:00:00'),
        DateTime.utc(2026, 12, 21, 20),
      );
    });
  });

  group('parseXmltv', () {
    test('kanal adlarını ve programları ayrıştırır', () {
      final parsed = parseXmltv(_sampleXml);

      expect(parsed.channelNames, {
        'trt1.tr': 'TRT 1',
        'star': 'Star TV',
      });
      expect(parsed.programmes, hasLength(3));

      final first = parsed.programmes[0];
      expect(first.channelId, 'trt1.tr');
      expect(first.startUtc, DateTime.utc(2026, 12, 21, 17));
      expect(first.endUtc, DateTime.utc(2026, 12, 21, 18));
      expect(first.title, 'Ana Haber');
      expect(first.description, 'Günün gelişmeleri');
      expect(first.category, 'Haber');

      final second = parsed.programmes[1];
      expect(second.channelId, 'trt1.tr');
      expect(second.title, 'Gündüz Kuşağı');
      expect(second.description, isNull);
      expect(second.category, isNull);

      // Sıfır süreli ve bozuk tarihli programlar atlanır; CDATA başlık korunur.
      final third = parsed.programmes[2];
      expect(third.channelId, 'star');
      expect(third.title, 'Yıldız <Özel>');
    });

    test('gzip li baytları açar', () {
      final bytes = gzip.encode(utf8.encode(_sampleXml));
      final decoded = decodeXmltvBytes(bytes);
      expect(decoded, contains('<title>Ana Haber</title>'));
      final parsed = parseXmltv(decoded);
      expect(parsed.programmes, hasLength(3));
    });

    test('düz UTF-8 baytları ve CDATA içeren başlığı okur', () {
      final xml =
          '<tv><channel id="A"><display-name>A Kanalı</display-name></channel>'
          '<programme start="20261221200000" stop="20261221210000" channel="a">'
          '<title><![CDATA[Özel & Başlık]]></title></programme></tv>';
      final parsed = parseXmltv(decodeXmltvBytes(utf8.encode(xml)));
      expect(parsed.channelNames['a'], 'A Kanalı');
      expect(parsed.programmes.single.title, 'Özel & Başlık');
      expect(parsed.programmes.single.startUtc, DateTime.utc(2026, 12, 21, 20));
    });
  });
}
