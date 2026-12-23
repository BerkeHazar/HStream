import 'package:flutter_test/flutter_test.dart';
import 'package:hstream/features/sources/data/xtream_models.dart';

void main() {
  group('Xtream yıl ayrıştırma', () {
    test('zaman damgasından yıl çıkarılmaz', () {
      final items = parseXtreamVodStreams(
        '[{"stream_id": 1, "name": "Film", "added": "1720045678"}]',
      );
      expect(items.single.year, isNull);
    });

    test('geçerli yıl ve tarih kabul edilir', () {
      final items = parseXtreamVodStreams(
        '['
        '{"stream_id": 1, "name": "A", "year": "2024"},'
        '{"stream_id": 2, "name": "B", "releaseDate": "2004-05-01"},'
        '{"stream_id": 3, "name": "C", "added": "1720045678", "year": "1999"}'
        ']',
      );
      expect(items[0].year, 2024);
      expect(items[1].year, 2004);
      expect(items[2].year, 1999);
    });

    test('eksik veya geçersiz yıl null döner', () {
      final items = parseXtreamVodStreams(
        '['
        '{"stream_id": 1, "name": "A", "year": ""},'
        '{"stream_id": 2, "name": "B", "year": "0"},'
        '{"stream_id": 3, "name": "C", "year": "1720045678"}'
        ']',
      );
      expect(items[0].year, isNull);
      expect(items[1].year, isNull);
      expect(items[2].year, isNull);
    });

    test('dizi bilgisi yılı releaseDate alanından alır', () {
      final info = parseXtreamSeriesInfo(
        '{"info": {"releaseDate": "2019-03-01"}}',
        seriesId: '7',
      );
      expect(info.year, 2019);

      final invalid = parseXtreamSeriesInfo(
        '{"info": {"releaseDate": "1720045678"}}',
        seriesId: '8',
      );
      expect(invalid.year, isNull);
    });
  });
}
