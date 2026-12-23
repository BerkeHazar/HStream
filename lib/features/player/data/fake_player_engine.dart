import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../app/app_preferences.dart';
import '../../../core/theme/hstream_colors.dart';
import '../domain/player_service.dart';
import 'player_engine.dart';

/// Testlerde kullanılan, elle yönlendirilebilen sahte oynatma motoru.
///
/// Gerçek ağ / codec olmadan havuz mantığını (önceki kare, ön yükleme,
/// yeniden bağlanma) ve oynatıcı arayüzünü test etmeyi sağlar.
class FakePlayerEngine implements PlayerEngine {
  FakePlayerEngine({
    this.id = 0,
    this.autoReady = true,
    this.failOnOpen = false,
  });

  @override
  final int id;

  /// true ise `open` hemen oynatma durumuna geçer.
  bool autoReady;

  /// true ise `open` hata durumuna geçer.
  bool failOnOpen;

  final StreamController<EngineState> _states =
      StreamController<EngineState>.broadcast();
  EngineState _state = const EngineState();
  EngineConfig _config = const EngineConfig(
    hardwareDecode: true,
    bufferMode: BufferMode.lowLatency,
  );
  Future<void> _chain = Future<void>.value();
  bool _disposed = false;

  /// Açılan URL'lerin kaydı (test doğrulamaları için).
  final List<String> openedUrls = [];
  final List<bool> openedWithPlay = [];
  final List<Duration?> openedStartPositions = [];
  int pauseCount = 0;
  int playCount = 0;
  int disposedCount = 0;
  double? lastSpeed;
  double? lastVolume;

  @override
  EngineState get state => _state;

  @override
  Stream<EngineState> get states => _states.stream;

  void _emit(EngineState next) {
    if (_disposed) return;
    _state = next;
    if (!_states.isClosed) _states.add(next);
  }

  @override
  Future<void> configure(EngineConfig config) async {
    _config = config;
  }

  EngineConfig get config => _config;

  @override
  Future<void> open(
    String url, {
    Map<String, String> headers = const {},
    required bool play,
    Duration? startPosition,
  }) {
    final next = _chain.then((_) => _doOpen(url, play: play, start: startPosition));
    _chain = next.catchError((Object _) {});
    return next;
  }

  Future<void> _doOpen(
    String url, {
    required bool play,
    Duration? start,
  }) async {
    if (_disposed) return;
    openedUrls.add(url);
    openedWithPlay.add(play);
    openedStartPositions.add(start);
    _emit(
      EngineState(
        status: PlaybackStatus.opening,
        url: url,
        speed: _state.speed,
        position: start ?? Duration.zero,
      ),
    );
    await Future<void>.delayed(Duration.zero);
    if (_disposed) return;
    if (failOnOpen) {
      _emit(
        _state.copyWith(
          status: PlaybackStatus.error,
          errorMessage: 'fake open failure',
        ),
      );
      return;
    }
    if (autoReady) {
      // Duraklatılmış açılışta da ilk kare çizilir (mpv davranışı).
      _emit(
        _state.copyWith(
          status: play ? PlaybackStatus.playing : PlaybackStatus.paused,
          firstFrameReady: true,
          duration: _state.duration == Duration.zero
              ? const Duration(minutes: 42)
              : _state.duration,
        ),
      );
    }
  }

  @override
  Future<void> play() async {
    if (_disposed) return;
    playCount++;
    _emit(
      _state.copyWith(
        status: PlaybackStatus.playing,
        firstFrameReady: true,
        errorMessage: null,
      ),
    );
  }

  @override
  Future<void> pause() async {
    if (_disposed) return;
    pauseCount++;
    _emit(_state.copyWith(status: PlaybackStatus.paused));
  }

  @override
  Future<void> seek(Duration position) async {
    if (_disposed) return;
    _emit(
      _state.copyWith(
        position: position < Duration.zero ? Duration.zero : position,
      ),
    );
  }

  @override
  Future<void> setSpeed(double speed) async {
    lastSpeed = speed;
    if (_disposed) return;
    _emit(_state.copyWith(speed: speed));
  }

  @override
  Future<void> setVolume(double volume) async {
    lastVolume = volume;
  }

  @override
  Future<void> selectAudioTrack(String id) async {
    _emit(_state.copyWith(selectedAudioTrackId: id));
  }

  @override
  Future<void> selectSubtitleTrack(String id) async {
    _emit(_state.copyWith(selectedSubtitleTrackId: id));
  }

  @override
  Future<bool> waitForFirstFrame({
    Duration timeout = const Duration(seconds: 8),
  }) async {
    await _chain;
    return _state.firstFrameReady &&
        _state.status != PlaybackStatus.error;
  }

  /// Testlerde motorun durumunu elle değiştirir (ör. hata / tamamlanma).
  void emitState(EngineState next) => _emit(next);

  void simulateCompleted() {
    _emit(_state.copyWith(status: PlaybackStatus.completed));
  }

  void simulateError([String message = 'fake stream error']) {
    _emit(
      _state.copyWith(status: PlaybackStatus.error, errorMessage: message),
    );
  }

  void simulateTracks({
    List<PlayerTrackInfo> audio = const [],
    List<PlayerTrackInfo> subtitles = const [],
  }) {
    _emit(
      _state.copyWith(
        audioTracks: audio,
        subtitleTracks: subtitles,
        videoWidth: 1920,
        videoHeight: 1080,
      ),
    );
  }

  @override
  Widget buildSurface({required Key key, required BoxFit fit}) {
    return ColoredBox(
      key: key,
      color: HStreamColors.dark.playerBackground,
      child: Center(
        child: Text(
          'fake:${_state.url ?? ''}',
          key: ValueKey('fake-surface-$id'),
          style: TextStyle(color: HStreamColors.dark.muted, fontSize: 1),
        ),
      ),
    );
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    disposedCount++;
    await _states.close();
  }
}
