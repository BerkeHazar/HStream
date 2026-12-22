import 'package:flutter_test/flutter_test.dart';
import 'package:hstream/core/database/enums.dart';
import 'package:hstream/features/sources/data/m3u_parser.dart';

void main() {
  group('parseM3u', () {
    test('öznitelikli, çok satırlı listeyi ayrıştırır', () {
      const content = '''
#EXTM3U url-tvg="https://example.com/epg.xml"
#EXTINF:-1 tvg-id="trt1.tr" tvg-name="TRT 1" tvg-logo="https://example.com/trt1.png" tvg-chno="1" group-title="Ulusal",TRT 1 HD
#EXTVLCOPT:http-user-agent=HStreamTest/1.0
http://example.com/live/trt1.m3u8
#EXTINF:-1 tvg-id="movie1" group-title="Films",Film, With Comma (2024)
https://example.com/vod/movie.mp4
#EXTINF:-1 group-title="News",News Channel
rtmp://example.com/live/news
''';
      final parsed = parseM3u(content);

      expect(parsed.epgUrl, 'https://example.com/epg.xml');
      expect(parsed.entries, hasLength(3));

      final first = parsed.entries[0];
      expect(first.name, 'TRT 1 HD');
      expect(first.kind, MediaKind.live);
      expect(first.url, 'http://example.com/live/trt1.m3u8');
      expect(first.tvgId, 'trt1.tr');
      expect(first.logo, 'https://example.com/trt1.png');
      expect(first.channelNumber, 1);
      expect(first.groupTitle, 'Ulusal');
      expect(first.userAgent, 'HStreamTest/1.0');

      final second = parsed.entries[1];
      expect(second.name, 'Film, With Comma (2024)');
      expect(second.kind, MediaKind.movie);
      expect(second.tvgId, 'movie1');

      final third = parsed.entries[2];
      expect(third.name, 'News Channel');
      expect(third.kind, MediaKind.live);
      expect(third.url, 'rtmp://example.com/live/news');
    });

    test('BOM, CRLF ve #EXTGRP desteklenir', () {
      const content =
          '\uFEFF#EXTM3U\r\n'
          '#EXTINF:-1,Test Kanalı\r\n'
          '#EXTGRP:Belgesel\r\n'
          'http://example.com/live/test.ts\r\n';
      final parsed = parseM3u(content);

      expect(parsed.entries, hasLength(1));
      expect(parsed.entries.single.name, 'Test Kanalı');
      expect(parsed.entries.single.groupTitle, 'Belgesel');
      expect(parsed.entries.single.kind, MediaKind.live);
    });

    test('video uzantılı yayınları film olarak sınıflandırır', () {
      const content = '''
#EXTM3U
#EXTINF:-1 group-title="Belgesel",Doğa Belgeseli
https://example.com/video/doga.mkv?token=abc
#EXTINF:-1,Sinema Kanalı
https://example.com/live/sinema.m3u8
''';
      final parsed = parseM3u(content);
      expect(parsed.entries, hasLength(2));
      expect(parsed.entries[0].kind, MediaKind.movie);
      expect(parsed.entries[1].kind, MediaKind.live);
    });

    test('boş veya başlıksız içerikte boş liste döner', () {
      expect(parseM3u('').entries, isEmpty);
      expect(parseM3u('#EXTM3U\n').entries, isEmpty);
    });

    test('x-tvg-url ve sıra numarası korunur', () {
      const content = '''
#EXTM3U x-tvg-url="https://example.com/a.xml,https://example.com/b.xml"
#EXTINF:-1, Birinci
http://example.com/1
#EXTINF:-1,İkinci
http://example.com/2
''';
      final parsed = parseM3u(content);
      expect(parsed.epgUrl, 'https://example.com/a.xml');
      expect(parsed.entries.map((e) => e.name), ['Birinci', 'İkinci']);
      expect(parsed.entries[0].order, lessThan(parsed.entries[1].order));
    });
  });
}
