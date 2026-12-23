import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hstream/app/app_preferences.dart';
import 'package:hstream/features/player/data/fake_player_engine.dart';
import 'package:hstream/features/player/data/player_engine.dart';
import 'package:hstream/features/player/data/pooled_player_service.dart';
import 'package:hstream/features/player/domain/player_service.dart';

class _FakeResolver implements PlaybackTrackResolver {
  @override
  Future<PlaybackSource> resolve(PlaybackTrack track) async {
    return PlaybackSource(url: 'http://example.com/${track.mediaId}.mp4');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('dizi/film duraklatılmış açılır; ilk kare ve parçalar hazır olunca oynatılır', () async {
    late FakePlayerEngine engine;
    final service = PooledPlayerService(
      resolver: _FakeResolver(),
      engineFactory: () => engine = FakePlayerEngine(),
      config: const EngineConfig(
        hardwareDecode: true,
        bufferMode: BufferMode.lowLatency,
        preferredAudioLanguage: 'tr',
        audioDelayMs: 150,
      ),
    );
    addTearDown(service.dispose);

    const track = PlaybackTrack(
      mediaId: 7,
      title: 'Film',
      isLive: false,
      directUrl: 'http://example.com/7.mp4',
    );
    final opening = service.setQueue([track], 0);
    unawaited(
      Future<void>.delayed(const Duration(milliseconds: 10), () {
        engine.simulateTracks(
          audio: const [
            PlayerTrackInfo(id: '1', language: 'tur', title: 'Türkçe'),
          ],
        );
      }),
    );
    await opening;

    expect(engine.openedWithPlay, [false]);
    expect(engine.config.audioDelayMs, 150);
    expect(engine.playCount, 1);
    expect(service.snapshot.status, PlaybackStatus.playing);
    expect(service.snapshot.selectedAudioTrackId, '1');
  });

  test('canlı yayın doğrudan oynatılarak açılır', () async {
    late FakePlayerEngine engine;
    final service = PooledPlayerService(
      resolver: _FakeResolver(),
      engineFactory: () => engine = FakePlayerEngine(),
      config: const EngineConfig(
        hardwareDecode: true,
        bufferMode: BufferMode.lowLatency,
      ),
    );
    addTearDown(service.dispose);

    const track = PlaybackTrack(
      mediaId: 9,
      title: 'Kanal',
      isLive: true,
      directUrl: 'http://example.com/9.ts',
    );
    await service.setQueue([track], 0);

    expect(engine.openedWithPlay, [true]);
    expect(service.snapshot.status, PlaybackStatus.playing);
  });
}
