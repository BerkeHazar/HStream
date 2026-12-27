import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../app/app_preferences.dart';
import '../../../core/theme/hstream_colors.dart';
import '../domain/player_service.dart';
import '../domain/track_language.dart';
import '../domain/track_preferences.dart';
import 'player_engine.dart';

const Object _prefUnset = Object();

/// Havuzlanmış oynatıcı servisi: en fazla 3 motor (aktif, önceki, ön yükleme).
///
/// - Yeni içerik ilk karesini üretene kadar önceki motorun karesi ekranda kalır.
/// - Sonraki içerik arka planda `play: false` ile bağlanır (ön yükleme).
/// - Önceki içerik duraklatılmış halde tutulur; geri dönüşte anında oynar.
/// - Canlı yayında hata / beklenmedik bitişte üstel geri çekilmeyle (1-2-4-8 sn)
///   en fazla 4 kez yeniden bağlanılır.
class PooledPlayerService implements PlayerService {
  PooledPlayerService({
    required this._resolver,
    required this._engineFactory,
    required EngineConfig config,
    TrackPreferenceStore? trackPreferences,
  }) : _config = config,
       _trackPrefs = trackPreferences {
    _snapshot = PlayerSnapshot(hardwareDecode: config.hardwareDecode);
  }

  static const int maxEngines = 3;
  static const int _maxReconnectAttempts = 4;

  final PlaybackTrackResolver _resolver;
  final PlayerEngine Function() _engineFactory;
  final EngineConfig _config;
  final TrackPreferenceStore? _trackPrefs;
  final Map<String, TrackPreference> _preferenceCache = {};

  /// Parça beklerken kurulan kısa gecikme zamanlayıcıları; servis kapanınca
  /// iptal edilir, böylece çözülmüş sayfadan sonra zamanlayıcı kalmaz.
  final Map<Timer, Completer<void>> _pendingDelays = {};

  final StreamController<PlayerSnapshot> _controller =
      StreamController<PlayerSnapshot>.broadcast();
  final List<PlayerEngine> _engines = [];
  final Map<int, PlaybackSource> _sources = {};
  final Map<PlayerEngine, Future<void>> _pendingOpens = {};

  late PlayerSnapshot _snapshot;
  List<PlaybackTrack> _queue = const [];
  int _index = -1;
  int _generation = 0;
  double _speed = 1.0;

  PlayerEngine? _active;
  PlayerEngine? _previous;
  int _previousIndex = -1;
  PlayerEngine? _prefetch;
  int _prefetchIndex = -1;
  Future<void>? _prefetchFuture;
  StreamSubscription<EngineState>? _activeSub;

  bool _switching = false;
  bool _disposed = false;
  bool _manualPause = false;
  int _reconnectAttempt = 0;
  double _volume = 1.0;
  Timer? _reconnectTimer;
  Duration _lastPosition = Duration.zero;

  @override
  PlayerSnapshot get snapshot => _snapshot;

  @override
  Stream<PlayerSnapshot> get snapshots => _controller.stream;

  @override
  List<PlaybackTrack> get queue => _queue;

  // ---------------------------------------------------------------------------
  // Genel API
  // ---------------------------------------------------------------------------

  @override
  Future<void> setQueue(
    List<PlaybackTrack> tracks,
    int index, {
    Duration? startPosition,
  }) async {
    if (_disposed || tracks.isEmpty) return;
    final safeIndex = index.clamp(0, tracks.length - 1);
    _generation++;
    _cancelReconnect();
    _activeSub?.cancel();
    _activeSub = null;
    _active = null;
    _previous = null;
    _previousIndex = -1;
    _prefetch = null;
    _prefetchIndex = -1;
    _prefetchFuture = null;
    await _disposeAllEngines();
    if (_disposed) return;
    _queue = List<PlaybackTrack>.unmodifiable(tracks);
    _index = safeIndex;
    _sources.clear();
    _switching = false;
    _manualPause = false;
    _reconnectAttempt = 0;
    _lastPosition = Duration.zero;
    final generation = _generation;
    _publish(
      PlayerSnapshot(
        status: PlaybackStatus.opening,
        trackIndex: safeIndex,
        track: _queue[safeIndex],
        speed: _speed,
        hardwareDecode: _config.hardwareDecode,
        queueLength: _queue.length,
        maxReconnectAttempts: _maxReconnectAttempts,
      ),
    );
    final engine = _createEngine();
    _active = engine;
    _attachActive();
    await _activate(
      engine,
      safeIndex,
      startPosition: startPosition,
      generation: generation,
      forceReopen: true,
    );
  }

  @override
  Future<void> playIndex(int index, {Duration? startPosition}) async {
    if (_disposed || _queue.isEmpty) return;
    if (index < 0 || index >= _queue.length) return;
    if (index == _index &&
        _active?.state.url != null &&
        _snapshot.status != PlaybackStatus.error &&
        !_snapshot.reconnecting) {
      // Aynı içerik: yalnızca oynatmayı sürdür.
      await play();
      return;
    }
    final generation = ++_generation;
    _cancelReconnect();
    _reconnectAttempt = 0;
    _manualPause = false;

    final oldActive = _active;
    final oldPrevious = _previous;
    final oldPrefetch = _prefetch;
    final oldPrefetchIndex = _prefetchIndex;
    final oldIndex = _index;
    Future<void>? waitForPrefetch;

    PlayerEngine? newActive;
    if (oldPrefetch != null &&
        oldPrefetchIndex == index &&
        oldPrefetch.state.status != PlaybackStatus.error) {
      // Ön yüklenen içerik: açılış sürüyorsa bitmesini bekle.
      newActive = oldPrefetch;
      waitForPrefetch = _prefetchFuture;
    } else if (oldPrevious != null &&
        _previousIndex == index &&
        oldPrevious.state.url != null &&
        oldPrevious.state.status != PlaybackStatus.error) {
      newActive = oldPrevious;
    } else {
      // Boşta duran motoru (eski ön yükleme) ya da yenisini kullan.
      final spare = _engines
          .where((e) => !identical(e, oldActive) && !identical(e, oldPrevious))
          .toList();
      if (spare.isNotEmpty) {
        newActive = spare.first;
        waitForPrefetch = identical(newActive, oldPrefetch)
            ? _prefetchFuture
            : null;
      } else if (_engines.length < maxEngines) {
        newActive = _createEngine();
      } else {
        newActive = oldPrevious ?? oldPrefetch ?? oldActive;
      }
    }
    if (newActive == null) return;

    // Yeni aktif motorun açılışından önce, üzerinde süren ön yükleme
    // açılışı varsa onun tamamlanmasını bekle (aynı motoru iki kez açmamak).
    final pending = _pendingOpens[newActive] ?? waitForPrefetch;
    if (pending != null && !identical(newActive, oldActive)) {
      await pending;
      if (_disposed || generation != _generation) return;
    }

    _prefetch = null;
    _prefetchIndex = -1;
    _prefetchFuture = null;
    _previous = (oldActive != null && !identical(oldActive, newActive))
        ? oldActive
        : null;
    _previousIndex = identical(_previous, oldActive) ? oldIndex : -1;
    _active = newActive;
    _index = index;
    _attachActive();
    await _activate(
      newActive,
      index,
      startPosition: startPosition,
      generation: generation,
    );
  }

  @override
  Future<void> next() async {
    final target = _stepIndex(1);
    if (target == null) return;
    await playIndex(target);
  }

  @override
  Future<void> previous() async {
    final target = _stepIndex(-1);
    if (target == null) return;
    await playIndex(target);
  }

  @override
  Future<void> togglePlayPause() async {
    switch (_snapshot.status) {
      case PlaybackStatus.error:
        await retry();
      case PlaybackStatus.completed:
        final engine = _active;
        if (engine == null) return;
        _manualPause = false;
        await engine.seek(Duration.zero);
        await engine.play();
      case PlaybackStatus.playing:
      case PlaybackStatus.buffering:
        await pause();
      case PlaybackStatus.paused:
      case PlaybackStatus.opening:
      case PlaybackStatus.idle:
        await play();
    }
  }

  @override
  Future<void> play() async {
    final engine = _active;
    if (engine == null) return;
    _manualPause = false;
    if (_snapshot.status == PlaybackStatus.completed) {
      await engine.seek(Duration.zero);
    }
    await engine.play();
  }

  @override
  Future<void> pause() async {
    _manualPause = true;
    await _active?.pause();
  }

  @override
  Future<void> seek(Duration position) async {
    final engine = _active;
    if (engine == null) return;
    var target = position < Duration.zero ? Duration.zero : position;
    if (_snapshot.duration > Duration.zero && target > _snapshot.duration) {
      target = _snapshot.duration;
    }
    _lastPosition = target;
    _publish(_snapshot.copyWith(position: target));
    await engine.seek(target);
  }

  @override
  Future<void> seekBy(Duration delta) async {
    await seek(_snapshot.position + delta);
  }

  @override
  Future<void> setSpeed(double speed) async {
    _speed = speed.clamp(0.25, 2.0);
    _publish(_snapshot.copyWith(speed: _speed));
    await _active?.setSpeed(_speed);
  }

  @override
  Future<void> setVolume(double volume) async {
    _volume = volume.clamp(0.0, 1.0);
    await _active?.setVolume(_volume);
  }

  @override
  Future<void> selectAudioTrack(String id) async {
    final track = _snapshot.track;
    final normalized = id == 'auto' ? 'auto' : id;
    _publish(_snapshot.copyWith(selectedAudioTrackId: normalized));
    await _active?.selectAudioTrack(normalized);
    await _persistPreference(
      track,
      audio: normalized == 'auto'
          ? null
          : _signatureForId(normalized, subtitle: false),
    );
  }

  @override
  Future<void> selectSubtitleTrack(String id) async {
    final track = _snapshot.track;
    // Altyazıda "otomatik" yoktur; bilinmeyen değer kapalı sayılır.
    final normalized = (id == 'no' || id == 'auto') ? 'no' : id;
    _publish(_snapshot.copyWith(selectedSubtitleTrackId: normalized));
    await _active?.selectSubtitleTrack(normalized);
    await _persistPreference(
      track,
      subtitle: normalized == 'no'
          ? null
          : _signatureForId(normalized, subtitle: true),
    );
  }

  @override
  Future<void> retry() async {
    final engine = _active;
    final track = _snapshot.track;
    if (engine == null || track == null || _disposed) return;
    final generation = ++_generation;
    _cancelReconnect();
    _reconnectAttempt = 0;
    _manualPause = false;
    await _activate(
      engine,
      _index,
      startPosition: track.isLive
          ? null
          : (_lastPosition > Duration.zero ? _lastPosition : null),
      generation: generation,
      forceReopen: true,
    );
  }

  @override
  Widget buildVideoSurface({required BoxFit fit}) {
    final active = _active;
    if (active == null) {
      return ColoredBox(color: HStreamColors.dark.playerBackground);
    }
    final previous = _previous;
    final showPrevious = !_snapshot.firstFrameReady && previous != null;
    return ColoredBox(
      color: HStreamColors.dark.playerBackground,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (previous != null)
            IgnorePointer(
              child: ExcludeSemantics(
                child: Opacity(
                  opacity: showPrevious ? 1 : 0,
                  child: previous.buildSurface(
                    key: GlobalObjectKey(previous),
                    fit: fit,
                  ),
                ),
              ),
            ),
          Opacity(
            opacity: showPrevious ? 0 : 1,
            child: active.buildSurface(
              key: GlobalObjectKey(active),
              fit: fit,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    final gate = PlayerEngineLifecycle.begin();
    try {
      _generation++;
      _cancelReconnect();
      for (final entry in _pendingDelays.entries) {
        entry.key.cancel();
        if (!entry.value.isCompleted) entry.value.complete();
      }
      _pendingDelays.clear();
      await _activeSub?.cancel();
      _activeSub = null;
      final engines = List<PlayerEngine>.of(_engines);
      _engines.clear();
      _active = null;
      _previous = null;
      _prefetch = null;
      _pendingOpens.clear();
      for (final engine in engines) {
        try {
          await engine.dispose();
        } catch (_) {}
      }
      await _controller.close();
    } finally {
      if (!gate.isCompleted) gate.complete();
    }
  }

  // ---------------------------------------------------------------------------
  // İç işleyiş
  // ---------------------------------------------------------------------------

  PlayerEngine _createEngine() {
    final engine = _engineFactory();
    _engines.add(engine);
    return engine;
  }

  Future<void> _disposeAllEngines() async {
    final engines = List<PlayerEngine>.of(_engines);
    _engines.clear();
    _pendingOpens.clear();
    for (final engine in engines) {
      try {
        await engine.dispose();
      } catch (_) {}
    }
  }

  void _attachActive() {
    _activeSub?.cancel();
    _activeSub = _active?.states.listen(_onActiveState);
  }

  void _publish(PlayerSnapshot next) {
    if (_disposed) return;
    _snapshot = next;
    if (!_controller.isClosed) _controller.add(next);
  }

  bool _isCurrent(PlayerEngine engine, int generation) =>
      !_disposed && generation == _generation && identical(_active, engine);

  Duration _firstFrameTimeout(PlaybackTrack track) {
    switch (_config.bufferMode) {
      case BufferMode.lowLatency:
        return Duration(seconds: track.isLive ? 10 : 15);
      case BufferMode.balanced:
        return Duration(seconds: track.isLive ? 12 : 18);
      case BufferMode.highStability:
        return Duration(seconds: track.isLive ? 20 : 25);
    }
  }

  String _preferenceKey(PlaybackTrack? track) {
    final key = track?.seriesKey?.trim() ?? '';
    return key;
  }

  TrackSignature? _signatureForId(String id, {required bool subtitle}) {
    final state = _active?.state ?? EngineState();
    final tracks = subtitle
        ? (state.subtitleTracks.isNotEmpty
              ? state.subtitleTracks
              : _snapshot.subtitleTracks)
        : (state.audioTracks.isNotEmpty
              ? state.audioTracks
              : _snapshot.audioTracks);
    for (final track in tracks) {
      if (track.id == id) return TrackSignature.fromTrack(track);
    }
    return null;
  }

  Future<TrackPreference?> _loadPreference(String? key) async {
    if (key == null || key.isEmpty || _trackPrefs == null) return null;
    final cached = _preferenceCache[key];
    if (cached != null) return cached;
    try {
      final loaded = await _trackPrefs.load(key);
      final value = loaded ?? const TrackPreference();
      _preferenceCache[key] = value;
      return loaded;
    } catch (_) {
      return null;
    }
  }

  Future<void> _persistPreference(
    PlaybackTrack? track, {
    Object? audio = _prefUnset,
    Object? subtitle = _prefUnset,
  }) async {
    final key = _preferenceKey(track);
    if (key.isEmpty || _trackPrefs == null) return;
    final current =
        await _loadPreference(key) ?? const TrackPreference();
    var next = current;
    if (!identical(audio, _prefUnset)) {
      next = next.copyWith(audio: audio as TrackSignature?);
    }
    if (!identical(subtitle, _prefUnset)) {
      next = next.copyWith(subtitle: subtitle as TrackSignature?);
    }
    if (next == current && _preferenceCache.containsKey(key)) return;
    _preferenceCache[key] = next;
    try {
      await _trackPrefs.save(key, next);
    } catch (_) {
      // Tercih kaydedilemezse oynatma etkilenmez.
    }
  }

  /// İptal edilebilir kısa gecikme (dispose sırasında bekleyen zamanlayıcı
  /// bırakmaz).
  Future<void> _delay(Duration duration) {
    final completer = Completer<void>();
    late Timer timer;
    timer = Timer(duration, () {
      _pendingDelays.remove(timer);
      if (!completer.isCompleted) completer.complete();
    });
    _pendingDelays[timer] = completer;
    return completer.future;
  }

  Future<void> _waitForTracks(PlayerEngine engine, int generation) async {
    final initial = engine.state;
    if (initial.audioTracks.isNotEmpty ||
        initial.subtitleTracks.isNotEmpty ||
        initial.status == PlaybackStatus.error) {
      return;
    }
    final deadline = DateTime.now().add(const Duration(milliseconds: 300));
    while (DateTime.now().isBefore(deadline)) {
      if (!_isCurrent(engine, generation)) return;
      await _delay(const Duration(milliseconds: 40));
      final state = engine.state;
      if (state.audioTracks.isNotEmpty ||
          state.subtitleTracks.isNotEmpty ||
          state.status == PlaybackStatus.error) {
        return;
      }
    }
  }

  /// Yeni açılan içerikte ses/altyazı varsayılanlarını uygular.
  ///
  /// - Dizi bölümlerinde kayıtlı tercih varsa aynı dil/başlıktaki parçalar
  ///   seçilir; altyazı tercihi yoksa kapalı kalır.
  /// - Tercih yoksa ses uygulama diline göre otomatik seçilir, altyazı kapalıdır.
  Future<EngineState> _applyTrackDefaults(
    PlayerEngine engine,
    PlaybackTrack track,
    int generation,
  ) async {
    await _waitForTracks(engine, generation);
    if (!_isCurrent(engine, generation)) return engine.state;
    var state = engine.state;
    if (state.status == PlaybackStatus.error) return state;

    final key = _preferenceKey(track);
    final pref = key.isEmpty ? null : await _loadPreference(key);
    if (!_isCurrent(engine, generation)) return engine.state;
    state = engine.state;

    // Ses: dizi tercihi → uygulama dili → otomatik.
    final preferredAudio = bestTrackMatch(state.audioTracks, pref?.audio);
    final autoAudio =
        preferredAudio ??
        findPreferredAudioTrack(
          state.audioTracks,
          _config.preferredAudioLanguage,
        );
    await engine.selectAudioTrack(autoAudio?.id ?? 'auto');
    if (!_isCurrent(engine, generation)) return engine.state;

    // Altyazı: yalnızca dizi için açıkça seçilmişse gösterilir.
    final preferredSubtitle = bestTrackMatch(
      state.subtitleTracks,
      pref?.subtitle,
    );
    await engine.selectSubtitleTrack(preferredSubtitle?.id ?? 'no');
    return engine.state;
  }

  Future<PlaybackSource> _resolveTrack(int index, {bool force = false}) async {
    if (!force) {
      final cached = _sources[index];
      if (cached != null) return cached;
    }
    final source = await _resolver.resolve(_queue[index]);
    _sources[index] = source;
    return source;
  }

  /// [engine] üzerinde [index]'teki içeriği açar ve ilk kareyi bekler.
  Future<void> _activate(
    PlayerEngine engine,
    int index, {
    Duration? startPosition,
    required int generation,
    bool forceReopen = false,
  }) async {
    final track = _queue[index];
    _switching = true;
    _publish(
      _snapshot.copyWith(
        status: PlaybackStatus.opening,
        trackIndex: index,
        track: track,
        queueLength: _queue.length,
        position: Duration.zero,
        duration: Duration.zero,
        buffer: Duration.zero,
        bufferingPercent: 0,
        firstFrameReady: false,
        reconnecting: false,
        reconnectAttempt: 0,
        errorMessage: null,
        audioTracks: const [],
        subtitleTracks: const [],
        selectedAudioTrackId: 'auto',
        selectedSubtitleTrackId: 'no',
        videoWidth: null,
        videoHeight: null,
        videoCodec: null,
        audioCodec: null,
        videoBitrateKbps: null,
        audioBitrateKbps: null,
        fps: null,
        droppedFrames: null,
        hardwareDecode: _config.hardwareDecode,
      ),
    );

    PlaybackSource source;
    try {
      source = await _resolveTrack(index);
    } catch (error) {
      if (_isCurrent(engine, generation)) {
        _switching = false;
        _fail(track, error.toString(), generation, engine);
      }
      return;
    }
    if (!_isCurrent(engine, generation)) return;

    try {
      await engine.configure(_config);
      if (!_isCurrent(engine, generation)) return;

      final state = engine.state;
      final sameMediaLoaded =
          !forceReopen &&
          state.url == source.url &&
          state.status != PlaybackStatus.error &&
          state.status != PlaybackStatus.idle;

      // Dizi/film (VOD) duraklatılmış açılır: yüzey boyutu ve ses/altyazı
      // seçimi oynatma başlamadan önce tamamlanır. Böylece mpv video çıkışını
      // yeniden kurarken veya parça değiştirirken ses akışı kesilmez; oynatma
      // ses ve görüntü birlikte hazır olduğunda başlar.
      final preparePaused = !track.isLive;
      final Future<void> openFuture;
      if (sameMediaLoaded) {
        if (startPosition != null && startPosition > Duration.zero) {
          await engine.seek(startPosition);
        }
        openFuture = preparePaused ? Future<void>.value() : engine.play();
      } else {
        openFuture = engine.open(
          source.url,
          headers: source.headers,
          play: !preparePaused,
          startPosition: startPosition,
        );
      }
      _pendingOpens[engine] = openFuture.catchError((Object _) {});
      await openFuture;
      if (!_isCurrent(engine, generation)) return;
      if (_speed != 1.0) {
        await engine.setSpeed(_speed);
        if (!_isCurrent(engine, generation)) return;
      }
      if (_volume != 1.0) {
        await engine.setVolume(_volume);
        if (!_isCurrent(engine, generation)) return;
      }
      var ready = await engine.waitForFirstFrame(
        timeout: preparePaused
            ? const Duration(seconds: 6)
            : _firstFrameTimeout(track),
      );
      if (!_isCurrent(engine, generation)) return;
      var readyState = engine.state;
      if (readyState.status == PlaybackStatus.error) {
        _switching = false;
        _fail(
          track,
          readyState.errorMessage ?? '',
          generation,
          engine,
        );
        return;
      }
      if (!ready && preparePaused) {
        // İlk kare duraklatılmışken çizilmediyse normal akışa dön.
        await engine.play();
        if (!_isCurrent(engine, generation)) return;
        ready = await engine.waitForFirstFrame(
          timeout: _firstFrameTimeout(track),
        );
        if (!_isCurrent(engine, generation)) return;
        readyState = engine.state;
        if (readyState.status == PlaybackStatus.error) {
          _switching = false;
          _fail(
            track,
            readyState.errorMessage ?? '',
            generation,
            engine,
          );
          return;
        }
      }
      if (!ready) {
        _switching = false;
        _fail(
          track,
          readyState.errorMessage ?? '',
          generation,
          engine,
        );
        return;
      }
      final finalState = await _applyTrackDefaults(
        engine,
        track,
        generation,
      );
      if (!_isCurrent(engine, generation)) return;
      if (finalState.status == PlaybackStatus.error) {
        _switching = false;
        _fail(
          track,
          finalState.errorMessage ?? '',
          generation,
          engine,
        );
        return;
      }

      _switching = false;
      final oldPrevious = _previous;
      if (oldPrevious != null && !identical(oldPrevious, engine)) {
        unawaited(oldPrevious.pause().catchError((Object _) {}));
      }
      _reconnectAttempt = 0;
      _lastPosition = finalState.position;
      var startStatus = finalState.status;
      if (preparePaused) {
        if (_manualPause) {
          startStatus = PlaybackStatus.paused;
        } else {
          await engine.play();
          if (!_isCurrent(engine, generation)) return;
          startStatus = PlaybackStatus.playing;
        }
      }
      _publish(
        _snapshot.copyWith(
          status: startStatus,
          firstFrameReady: true,
          position: finalState.position,
          duration: finalState.duration,
          buffer: finalState.buffer,
          speed: _speed,
          bufferingPercent: finalState.bufferingPercent,
          audioTracks: finalState.audioTracks,
          subtitleTracks: finalState.subtitleTracks,
          selectedAudioTrackId: finalState.selectedAudioTrackId,
          selectedSubtitleTrackId: finalState.selectedSubtitleTrackId,
          videoWidth: finalState.videoWidth,
          videoHeight: finalState.videoHeight,
          videoCodec: finalState.videoCodec,
          audioCodec: finalState.audioCodec,
          fps: finalState.fps,
          droppedFrames: finalState.droppedFrames,
          reconnecting: false,
          reconnectAttempt: 0,
          errorMessage: null,
        ),
      );
      _startPrefetch();
    } catch (error) {
      if (_isCurrent(engine, generation)) {
        _switching = false;
        _fail(track, error.toString(), generation, engine);
      }
    }
  }

  /// Açılamayan içerik: canlıda yeniden bağlanma planlanır, VOD'da hata.
  void _fail(
    PlaybackTrack track,
    String message,
    int generation,
    PlayerEngine engine,
  ) {
    if (track.isLive) {
      _handleLiveFailure(engine, generation, message);
    } else {
      _reconnectAttempt = 0;
      _publish(
        _snapshot.copyWith(
          status: PlaybackStatus.error,
          firstFrameReady: false,
          reconnecting: false,
          reconnectAttempt: 0,
          errorMessage: message.isEmpty ? null : message,
        ),
      );
    }
  }

  void _handleLiveFailure(
    PlayerEngine engine,
    int generation,
    String message,
  ) {
    if (_disposed || generation != _generation) return;
    if (_reconnectAttempt >= _maxReconnectAttempts) {
      _reconnectAttempt = 0;
      _publish(
        _snapshot.copyWith(
          status: PlaybackStatus.error,
          reconnecting: false,
          reconnectAttempt: 0,
          errorMessage: message.isEmpty ? null : message,
        ),
      );
      return;
    }
    _reconnectAttempt++;
    final attempt = _reconnectAttempt;
    final delay = Duration(seconds: 1 << (attempt - 1));
    _reconnectTimer?.cancel();
    _publish(
      _snapshot.copyWith(
        status: PlaybackStatus.buffering,
        firstFrameReady: false,
        reconnecting: true,
        reconnectAttempt: attempt,
        errorMessage: null,
      ),
    );
    _reconnectTimer = Timer(delay, () {
      if (_disposed || generation != _generation) return;
      unawaited(_reconnectNow(engine, generation));
    });
  }

  Future<void> _reconnectNow(PlayerEngine engine, int generation) async {
    if (!_isCurrent(engine, generation)) return;
    final track = _snapshot.track;
    if (track == null) return;
    try {
      final source = await _resolveTrack(_index, force: true);
      if (!_isCurrent(engine, generation)) return;
      final openFuture = engine.open(
        source.url,
        headers: source.headers,
        play: true,
      );
      _pendingOpens[engine] = openFuture.catchError((Object _) {});
      await openFuture;
      if (!_isCurrent(engine, generation)) return;
      if (_speed != 1.0) {
        await engine.setSpeed(_speed);
        if (!_isCurrent(engine, generation)) return;
      }
      if (_volume != 1.0) {
        await engine.setVolume(_volume);
        if (!_isCurrent(engine, generation)) return;
      }
      final ready = await engine.waitForFirstFrame(
        timeout: _firstFrameTimeout(track),
      );
      if (!_isCurrent(engine, generation)) return;
      final readyState = engine.state;
      if (readyState.status == PlaybackStatus.error || !ready) {
        _handleLiveFailure(
          engine,
          generation,
          readyState.errorMessage ?? 'stream error',
        );
        return;
      }
      final state = await _applyTrackDefaults(engine, track, generation);
      if (!_isCurrent(engine, generation)) return;
      if (state.status == PlaybackStatus.error) {
        _handleLiveFailure(
          engine,
          generation,
          state.errorMessage ?? 'stream error',
        );
        return;
      }
      _reconnectAttempt = 0;
      _lastPosition = state.position;
      _publish(
        _snapshot.copyWith(
          status: state.status,
          firstFrameReady: true,
          position: state.position,
          duration: state.duration,
          buffer: state.buffer,
          speed: _speed,
          bufferingPercent: state.bufferingPercent,
          audioTracks: state.audioTracks,
          subtitleTracks: state.subtitleTracks,
          selectedAudioTrackId: state.selectedAudioTrackId,
          selectedSubtitleTrackId: state.selectedSubtitleTrackId,
          videoWidth: state.videoWidth,
          videoHeight: state.videoHeight,
          videoCodec: state.videoCodec,
          audioCodec: state.audioCodec,
          fps: state.fps,
          droppedFrames: state.droppedFrames,
          reconnecting: false,
          reconnectAttempt: 0,
          errorMessage: null,
        ),
      );
      _startPrefetch();
    } catch (error) {
      if (_isCurrent(engine, generation)) {
        _handleLiveFailure(engine, generation, error.toString());
      }
    }
  }

  void _onActiveState(EngineState state) {
    if (_disposed || _switching) return;
    final track = _snapshot.track;
    if (track == null) return;
    final active = _active;
    if (active == null) return;

    // Canlı yayında hata veya beklenmedik bitiş → yeniden bağlan.
    if (track.isLive &&
        !_manualPause &&
        !_snapshot.reconnecting &&
        (state.status == PlaybackStatus.error ||
            state.status == PlaybackStatus.completed)) {
      _handleLiveFailure(active, _generation, state.errorMessage ?? '');
      return;
    }

    var next = _snapshot.copyWith(
      status: state.status,
      position: state.position,
      duration: state.duration,
      buffer: state.buffer,
      bufferingPercent: state.bufferingPercent,
      firstFrameReady: true,
      audioTracks: state.audioTracks,
      subtitleTracks: state.subtitleTracks,
      selectedAudioTrackId: state.selectedAudioTrackId,
      selectedSubtitleTrackId: state.selectedSubtitleTrackId,
      videoWidth: state.videoWidth,
      videoHeight: state.videoHeight,
      videoCodec: state.videoCodec,
      audioCodec: state.audioCodec,
      videoBitrateKbps: state.videoBitrateKbps,
      audioBitrateKbps: state.audioBitrateKbps,
      fps: state.fps,
      droppedFrames: state.droppedFrames,
    );
    if (state.status == PlaybackStatus.error) {
      next = next.copyWith(errorMessage: state.errorMessage);
    }
    if (state.status == PlaybackStatus.playing && _snapshot.reconnecting) {
      _reconnectAttempt = 0;
      next = next.copyWith(
        reconnecting: false,
        reconnectAttempt: 0,
        errorMessage: null,
      );
    }
    _lastPosition = state.position;
    _publish(next);
  }

  void _cancelReconnect() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
  }

  int? _nextIndexFor(int index) {
    if (_queue.length <= 1) return null;
    final next = index + 1;
    if (next < _queue.length) return next;
    // Canlı yayında kanal listesi başa döner.
    if (_queue[index].isLive) return 0;
    return null;
  }

  int? _stepIndex(int delta) {
    if (_queue.isEmpty) return null;
    final raw = _index + delta;
    if (raw >= 0 && raw < _queue.length) return raw;
    final isLive = _index >= 0 && _index < _queue.length && _queue[_index].isLive;
    if (isLive && _queue.length > 1) {
      return (raw % _queue.length + _queue.length) % _queue.length;
    }
    return null;
  }

  /// Sonraki içeriği boşta duran motorda `play: false` ile bağlar.
  void _startPrefetch() {
    if (_disposed || _queue.length <= 1) return;
    final nextIndex = _nextIndexFor(_index);
    if (nextIndex == null) {
      _prefetch = null;
      _prefetchIndex = -1;
      return;
    }
    // Sonraki içerik zaten önceki motorda yüklüyse ek ön yükleme gerekmez.
    if (_previous != null &&
        _previousIndex == nextIndex &&
        _previous!.state.url != null &&
        _previous!.state.status != PlaybackStatus.error) {
      _prefetch = null;
      _prefetchIndex = -1;
      return;
    }
    final spare = _engines
        .where((e) => !identical(e, _active) && !identical(e, _previous))
        .toList();
    final PlayerEngine engine;
    if (spare.isNotEmpty) {
      engine = spare.first;
    } else if (_engines.length < maxEngines) {
      engine = _createEngine();
    } else {
      return;
    }
    final generation = _generation;
    _prefetch = engine;
    _prefetchIndex = nextIndex;
    final future = _runPrefetch(engine, nextIndex, generation);
    _prefetchFuture = future;
    unawaited(future);
  }

  Future<void> _runPrefetch(
    PlayerEngine engine,
    int index,
    int generation,
  ) async {
    try {
      final source = await _resolveTrack(index);
      if (_disposed ||
          generation != _generation ||
          !identical(_prefetch, engine) ||
          _prefetchIndex != index) {
        return;
      }
      await engine.configure(_config);
      if (_disposed ||
          generation != _generation ||
          !identical(_prefetch, engine)) {
        return;
      }
      final openFuture = engine.open(
        source.url,
        headers: source.headers,
        play: false,
      );
      final pending = openFuture.catchError((Object _) {});
      _pendingOpens[engine] = pending;
      try {
        await openFuture;
      } finally {
        // Tamamlanan açılış kaydı haritada kalırsa sonraki bir açılışta
        // yanlışlıkla "bekleyen açılış" sanılabilir.
        if (identical(_pendingOpens[engine], pending)) {
          _pendingOpens.remove(engine);
        }
      }
      if (_speed != 1.0 && !_disposed) {
        await engine.setSpeed(_speed);
      }
    } catch (_) {
      // Ön yükleme başarısız olursa zapping anında yeniden açılır.
    }
  }
}
