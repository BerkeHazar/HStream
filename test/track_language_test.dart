import 'package:flutter_test/flutter_test.dart';
import 'package:hstream/features/player/domain/player_service.dart';
import 'package:hstream/features/player/domain/track_language.dart';

void main() {
  group('dil kodu çözümleme', () {
    test('ISO 639 kodları ve tam dil adları kanonik koda döner', () {
      expect(canonicalLanguageCode('tur'), 'tr');
      expect(canonicalLanguageCode('TUR'), 'tr');
      expect(canonicalLanguageCode('tr-TR'), 'tr');
      expect(canonicalLanguageCode('eng'), 'en');
      expect(canonicalLanguageCode('ger'), 'de');
      expect(canonicalLanguageCode('Deutsch'), 'de');
      expect(canonicalLanguageCode('Almanca'), 'de');
      expect(canonicalLanguageCode('Türkçe 5.1'), 'tr');
      expect(canonicalLanguageCode('und'), isNull);
      expect(canonicalLanguageCode('bilinmeyen'), isNull);
      expect(canonicalLanguageCode(null), isNull);
    });

    test('dil adı arayüz diline göre tam yazılır', () {
      expect(localizedLanguageName('ger', turkish: true), 'Almanca');
      expect(localizedLanguageName('ger', turkish: false), 'German');
      expect(localizedLanguageName('tur', turkish: true), 'Türkçe');
      expect(localizedLanguageName('eng', turkish: false), 'English');
      expect(localizedLanguageName('xyz', turkish: true), isNull);
    });
  });

  group('parça etiketi', () {
    test('ham kod yerine tam dil adı ve kodek gösterilir', () {
      const track = PlayerTrackInfo(
        id: '2',
        language: 'ger',
        title: 'Deutsch 5.1',
        codec: 'ac3',
      );
      final tr = trackDisplayInfo(
        track,
        turkish: true,
        fallback: 'Ses',
      );
      expect(tr.label, 'Almanca');
      expect(tr.subtitle, '5.1 · AC-3');

      final en = trackDisplayInfo(
        track,
        turkish: false,
        fallback: 'Audio',
      );
      expect(en.label, 'German');
      expect(en.subtitle, '5.1 · AC-3');
    });

    test('dil kodu olmayan başlık korunur', () {
      const track = PlayerTrackInfo(
        id: '3',
        title: 'Director Commentary',
        codec: 'aac',
      );
      final info = trackDisplayInfo(track, turkish: true, fallback: 'Ses');
      expect(info.label, 'Director Commentary');
      expect(info.subtitle, 'AAC');
    });

    test('bilgi yoksa yedek etiket kullanılır', () {
      const track = PlayerTrackInfo(id: '4');
      final info = trackDisplayInfo(track, turkish: true, fallback: 'Altyazı');
      expect(info.label, 'Altyazı');
      expect(info.subtitle, isNull);
    });

    test('uygulama diline uyan ses parçası bulunur', () {
      const tracks = [
        PlayerTrackInfo(id: '1', language: 'eng', title: 'English'),
        PlayerTrackInfo(id: '2', language: 'tur', title: 'Türkçe'),
        PlayerTrackInfo(id: '3', language: 'ger', title: 'Deutsch'),
      ];
      expect(findPreferredAudioTrack(tracks, 'tr')?.id, '2');
      expect(findPreferredAudioTrack(tracks, 'en')?.id, '1');
      expect(findPreferredAudioTrack(tracks, 'fr'), isNull);
    });
  });
}
