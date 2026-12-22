import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hstream/app/app_preferences.dart';
import 'package:hstream/features/player/data/fake_player_engine.dart';
import 'package:hstream/features/player/data/player_engine.dart';
import 'package:hstream/features/player/data/pooled_player_service.dart';
import 'package:hstream/features/player/data/prefs_track_preference_store.dart';
import 'package:hstream/features/player/domain/player_service.dart';
import 'package:hstream/features/player/domain/track_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeResolver implements PlaybackTrackResolver {
  @override
  Future<PlaybackSource> resolve(PlaybackTrack track) async {
    return PlaybackSource(url: 'http://example.com/${track.mediaId}.mp4');
  }
}

PlaybackTrack _episode(int id) => PlaybackTrack(
  mediaId: id,
  title: 'Bölüm $id',
  isLive: false,
  directUrl: 'http://example.com/$id.mp4',
  episodeNumber: id,
  seriesKey: 'series-42',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('parça imzası ve tercih', () {
    const turkish = PlayerTrackInfo(
      id: '1',
      language: 'tur',
      title: 'Türkçe',
      codec: 'aac',
    );
    const german = PlayerTrackInfo(
      id: '2',
      language: 'ger',
      title: 'Deutsch 5.1',
      codec: 'ac3',
    );

    test('bölümler arasında parça kimliği değişse de dil ve başlıkla bulunur', () {
      final signature = TrackSignature.fromTrack(german);
      const nextEpisode = [
        PlayerTrackInfo(id: '7', language: 'eng', title: 'English'),
        PlayerTrackInfo(id: '8', language: 'deu', title: 'Deutsch 5.1'),
      ];
      expect(signature.matches(nextEpisode[0]), isFalse);
      expect(signature.matches(nextEpisode[1]), isTrue);
      expect(bestTrackMatch(nextEpisode, signature)?.id, '8');
      expect(bestTrackMatch([turkish], signature), isNull);
    });

    test('tercih JSON olarak gidiş dönüş yapar', () {
      final pref = TrackPreference(
        audio: TrackSignature.fromTrack(german),
        subtitle: const TrackSignature(language: 'tur', codec: 'subrip'),
      );
      final restored = TrackPreference.fromJson(pref.toJson());
      expect(restored, pref);
      expect(restored?.audio?.language, 'ger');
      expect(restored?.subtitle?.codec, 'subrip');
    });
  });

  group('kalıcı depo', () {
    test('kaydeder, yükler ve kapalı tercihi siler', () async {
      SharedPreferences.setMockInitialValues({});
      final shared = await SharedPreferences.getInstance();
      final store = PrefsTrackPreferenceStore(shared);

      const pref = TrackPreference(
        audio: TrackSignature(language: 'ger', codec: 'ac3'),
      );
      await store.save('dizi 1/özel', pref);
      expect(await store.load('dizi 1/özel'), pref);

      await store.save('dizi 1/özel', const TrackPreference());
      expect(await store.load('dizi 1/özel'), isNull);
    });

    test('bozuk kayıt varsayılana düşer', () async {
      SharedPreferences.setMockInitialValues({
        'hs.trackPref.series-1': '{bozuk json',
      });
      final shared = await SharedPreferences.getInstance();
      final store = PrefsTrackPreferenceStore(shared);
      expect(await store.load('series-1'), isNull);
    });
  });

  group('oynatıcı varsayılanları', () {
    test(
      'ses uygulama diline göre seçilir, altyazı kapalıdır; seçim diziye kaydedilir',
      () async {
        SharedPreferences.setMockInitialValues({});
        final shared = await SharedPreferences.getInstance();
        final store = PrefsTrackPreferenceStore(shared);
        late FakePlayerEngine engine;
        final service = PooledPlayerService(
          resolver: _FakeResolver(),
          engineFactory: () => engine = FakePlayerEngine(),
          config: const EngineConfig(
            hardwareDecode: true,
            bufferMode: BufferMode.lowLatency,
            preferredAudioLanguage: 'tr',
          ),
          trackPreferences: store,
        );
        addTearDown(service.dispose);

        const audio = [
          PlayerTrackInfo(id: '1', language: 'eng', title: 'English'),
          PlayerTrackInfo(id: '2', language: 'tur', title: 'Türkçe'),
        ];
        const subtitles = [
          PlayerTrackInfo(id: '1', language: 'ger', title: 'Deutsch'),
          PlayerTrackInfo(id: '2', language: 'tur', title: 'Türkçe'),
        ];

        final opening = service.setQueue([_episode(1)], 0);
        // İlk kare hazır olduktan sonra parçalar gelir.
        unawaited(
          Future<void>.delayed(const Duration(milliseconds: 10), () {
            engine.simulateTracks(audio: audio, subtitles: subtitles);
          }),
        );
        await opening;
        expect(service.snapshot.selectedAudioTrackId, '2');
        expect(service.snapshot.selectedSubtitleTrackId, 'no');

        await service.selectAudioTrack('1');
        await service.selectSubtitleTrack('2');
        final saved = await store.load('series-42');
        expect(saved?.audio?.language, 'eng');
        expect(saved?.subtitle?.language, 'tur');
      },
    );
  });
}
