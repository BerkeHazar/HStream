import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../../../app/app_preferences.dart';
import '../../../core/theme/hstream_colors.dart';
import '../domain/player_service.dart';
import 'player_engine.dart';

/// media_kit (libmpv) tabanlı oynatma motoru.
///
/// Android'de Impeller ile birlikte Texture tabanlı `Video` yüzeyi kullanır.
/// Donanım çözme `hwdec=auto-safe` ile yapılır (desteklenmeyen kodeklerde mpv
/// yazılım çözmeye kendiliğinden düşer). Tampon profili okuma öncesi tamponu,
/// önbellek süresini, ağ zaman aşımını ve kare düşürmeyi ayarlar. Altyazılar
/// varsayılan olarak kapalıdır (`sid=no`); ses tercihi uygulama diline göre
/// `slang` ile yönlendirilir. İlk kare, video çıkışı yapılandırılana kadar
/// beklenir; böylece kanal geçişinde siyah ekran oluşmaz.
class MediaKitPlayerEngine implements PlayerEngine {
  MediaKitPlayerEngine({this.id = 0}) {
    _player = Player(
      configuration: const PlayerConfiguration(
        title: 'HStream',
        logLevel: MPVLogLevel.error,
      ),
    );
    _controller = VideoController(_player);
    _listen();
  }

  @override
  final int id;

  late final Player _player;
  late final VideoController _controller;

  final StreamController<EngineState> _states =
      StreamController<EngineState>.broadcast();
  final List<StreamSubscription<Object?>> _subscriptions = [];

  EngineState _state = const EngineState();
  EngineConfig _config = const EngineConfig(
    hardwareDecode: true,
    bufferMode: BufferMode.lowLatency,
  );

  bool _playing = false;
  bool _buffering = false;
  bool _propertiesApplied = false;
  bool _completed = false;
  String? _lastError;
  int _openGeneration = 0;
  int _sawFirstFrameForOpen = -1;
  Timer? _statsTimer;
  bool _disposed = false;

  List<AudioTrack> _rawAudioTracks = const [];
  List<SubtitleTrack> _rawSubtitleTracks = const [];

  @override
  EngineState get state => _state;

  @override
  Stream<EngineState> get states => _states.stream;

  void _emit(EngineState next) {
    if (_disposed) return;
    _state = next;
    if (!_states.isClosed) _states.add(next);
  }

  void _listen() {
    final stream = _player.stream;
    _subscriptions.addAll([
      stream.playing.listen((value) {
        _playing = value;
        _recomputePlaybackStatus();
      }),
      stream.completed.listen((value) {
        _completed = value;
        _recomputePlaybackStatus();
      }),
      stream.buffering.listen((value) {
        _buffering = value;
        _recomputePlaybackStatus();
      }),
      stream.position.listen((value) {
        if (_disposed) return;
        _emit(_state.copyWith(position: value));
      }),
      stream.duration.listen((value) {
        if (_disposed) return;
        if (_state.duration != value) {
          _emit(_state.copyWith(duration: value));
        }
      }),
      stream.buffer.listen((value) {
        if (_disposed) return;
        if (_state.buffer != value) _emit(_state.copyWith(buffer: value));
      }),
      stream.bufferingPercentage.listen((value) {
        if (_disposed) return;
        if ((_state.bufferingPercent - value).abs() > 0.5) {
          _emit(_state.copyWith(bufferingPercent: value));
        }
      }),
      stream.rate.listen((value) {
        if (_disposed) return;
        if (_state.speed != value) _emit(_state.copyWith(speed: value));
      }),
      // media_kit, mpv'nin hata seviyesindeki tüm günlük satırlarını (önemsiz
      // dosya/ffmpeg/tcp uyarıları dahil) bu akışa aktarır. Bunları ölümcül
      // hata saymak çalışan yayını keser; yalnızca son hata metnini sakla.
      // Gerçek oynatma hatası `waitForFirstFrame` ve yeniden bağlanma
      // katmanında değerlendirilir.
      stream.error.listen((message) {
        if (_disposed || message.trim().isEmpty) return;
        _lastError = message.trim();
      }),
      stream.tracks.listen(_onTracks),
      stream.track.listen(_onSelectedTrack),
      stream.videoParams.listen((params) {
        if (_disposed) return;
        _emit(
          _state.copyWith(
            videoWidth: params.w,
            videoHeight: params.h,
          ),
        );
      }),
      // VideoTrack kodek bilgisi `track` akışında gelir; ayrı dinleyici.
      stream.track.listen((track) {
        if (_disposed) return;
        _emit(
          _state.copyWith(
            videoCodec: _cleanCodec(track.video.codec),
            audioCodec: _cleanCodec(track.audio.codec),
            fps: track.video.fps,
          ),
        );
      }),
    ]);
    // VideoController ilk kareyi yalnızca ilk açılışta bir kez bildirir; sonraki
    // açılışlarda ilk kare `vo-configured` özelliğiyle beklenir.
    unawaited(
      _controller.waitUntilFirstFrameRendered.then((_) {
        if (_disposed) return;
        if (_sawFirstFrameForOpen != _openGeneration) {
          _sawFirstFrameForOpen = _openGeneration;
          _emit(_state.copyWith(firstFrameReady: true));
        }
      }).catchError((Object _) {}),
    );
  }

  String? _cleanCodec(String? codec) {
    final value = codec?.trim();
    if (value == null || value.isEmpty) return null;
    return value;
  }

  void _onTracks(Tracks tracks) {
    if (_disposed) return;
    _rawAudioTracks = tracks.audio
        .where((t) => t.id != 'auto' && t.id != 'no')
        .toList(growable: false);
    _rawSubtitleTracks = tracks.subtitle
        .where((t) => t.id != 'auto' && t.id != 'no')
        .toList(growable: false);
    _emit(
      _state.copyWith(
        audioTracks: [
          for (final t in _rawAudioTracks)
            PlayerTrackInfo(
              id: t.id,
              title: t.title,
              language: t.language,
              codec: t.codec,
            ),
        ],
        subtitleTracks: [
          for (final t in _rawSubtitleTracks)
            PlayerTrackInfo(
              id: t.id,
              title: t.title,
              language: t.language,
              codec: t.codec,
            ),
        ],
      ),
    );
  }

  void _onSelectedTrack(Track track) {
    if (_disposed) return;
    _emit(
      _state.copyWith(
        selectedAudioTrackId: track.audio.id,
        selectedSubtitleTrackId: track.subtitle.id,
      ),
    );
  }

  void _recomputePlaybackStatus() {
    if (_disposed) return;
    if (_state.status == PlaybackStatus.error && !_playing) {
      // Hata durumu açıkça `retry` veya yeni `open` ile temizlenir.
      return;
    }
    final PlaybackStatus status;
    if (_completed && !_playing) {
      status = PlaybackStatus.completed;
    } else if (_buffering && _playing) {
      status = PlaybackStatus.buffering;
    } else if (_playing) {
      status = PlaybackStatus.playing;
    } else if (_state.hasMedia) {
      status = PlaybackStatus.paused;
    } else {
      status = PlaybackStatus.idle;
    }
    if (status != _state.status) {
      _emit(_state.copyWith(status: status));
    }
  }

  @override
  Future<void> configure(EngineConfig config) async {
    if (_config == config) return;
    _config = config;
    _propertiesApplied = false;
    await _applyProperties();
  }

  Future<void> _applyProperties() async {
    final native = _player.platform;
    if (native is! NativePlayer) return;
    _propertiesApplied = true;
    Future<void> set(String name, String value) async {
      try {
        await native.setProperty(name, value);
      } catch (_) {
        // Bazı mpv derlemelerinde seçenek bulunmayabilir; oynatmayı engelleme.
      }
    }

    await set('hwdec', _config.hardwareDecode ? 'auto-safe' : 'no');
    // Android'de yalnızca OpenSL ES kullanılır. mpv'nin AudioTrack çıkışı
    // (ao_audiotrack) JNI yöntem kimliklerini süreç genelinde tek bir tabloda
    // tutuyor; bir mpv örneği kapanınca bu tabloyu sıfırlıyor ve açık olan
    // diğer örnek (ön yükleme / sonraki kanal) `mid == null` ile çöküyor
    // (mpv #15212). OpenSL ES yerel API kullanır, bu sorun yoktur.
    if (Platform.isAndroid) {
      await set('ao', 'opensles');
    }
    // Ses-görüntü kayması için kullanıcı ayarı (saniye; artı değer sesi
    // geciktirir).
    await set(
      'audio-delay',
      (_config.audioDelayMs / 1000).toStringAsFixed(3),
    );
    // Ses ana zaman kaynağıdır; görüntü her zaman sese göre hizalanır.
    await set('video-sync', 'audio');
    // Tampon profili: düşük gecikme hızlı kanal geçişi, yüksek tampon
    // dalgalı bağlantılarda kesintisiz oynatma için.
    //
    // `demuxer-readahead-secs`, oynatma başlamadan önce okunacak saniyedir;
    // ağ akışında mpv bu süre dolmadan ilk kareyi vermez. Bu yüzden küçük
    // tutulur; kesintisizlik `cache-secs` ve tampon boyutuyla sağlanır.
    await set('cache', 'yes');
    switch (_config.bufferMode) {
      case BufferMode.lowLatency:
        await set('demuxer-readahead-secs', '1');
        await set('demuxer-max-bytes', '33554432');
        await set('demuxer-max-back-bytes', '16777216');
        await set('cache-secs', '3');
        await set('network-timeout', '15');
        // Geç kalan kareler düşürülür; `no` seçiliyken yavaş cihazlarda
        // görüntü sesten geri kalır ve ses kayması zamanla büyür.
        await set('framedrop', 'vo');
      case BufferMode.balanced:
        await set('demuxer-readahead-secs', '1');
        await set('demuxer-max-bytes', '100663296');
        await set('demuxer-max-back-bytes', '33554432');
        await set('cache-secs', '10');
        await set('network-timeout', '15');
        await set('framedrop', 'vo');
      case BufferMode.highStability:
        await set('demuxer-readahead-secs', '2');
        await set('demuxer-max-bytes', '268435456');
        await set('demuxer-max-back-bytes', '67108864');
        await set('cache-secs', '30');
        await set('network-timeout', '30');
        await set('framedrop', 'vo');
    }
    // Altyazı varsayılan kapalı; seçim üst katmandaki parça tercihinden gelir.
    await set('sid', 'no');
    await set('aid', 'auto');
    final language = _config.preferredAudioLanguage.trim().toLowerCase();
    if (language == 'tr') {
      await set('slang', 'tr,tur,turkish');
    } else if (language == 'en') {
      await set('slang', 'en,eng,english');
    } else if (language.isNotEmpty) {
      await set('slang', language);
    }
  }

  @override
  Future<void> open(
    String url, {
    Map<String, String> headers = const {},
    required bool play,
    Duration? startPosition,
  }) async {
    if (_disposed) return;
    _openGeneration++;
    _completed = false;
    _playing = false;
    _buffering = false;
    _lastError = null;
    _rawAudioTracks = const [];
    _rawSubtitleTracks = const [];
    _emit(
      EngineState(
        status: PlaybackStatus.opening,
        url: url,
        speed: _state.speed,
        firstFrameReady: false,
      ),
    );
    if (!_propertiesApplied) await _applyProperties();
    final media = Media(
      url,
      httpHeaders: headers.isEmpty ? null : headers,
      start: startPosition,
    );
    try {
      await _player.open(media, play: play);
    } catch (error) {
      _emit(
        _state.copyWith(
          status: PlaybackStatus.error,
          errorMessage: error.toString(),
        ),
      );
    }
    // Duraklatılmış açılışta medya yüklendi ama oynatma başlamadı; ilk karenin
    // ve yüzeyin hazır olması bu durumda beklenir.
    if (!_disposed &&
        !play &&
        !_playing &&
        _state.status == PlaybackStatus.opening) {
      _emit(_state.copyWith(status: PlaybackStatus.paused));
    }
    _startStatsTimer();
  }

  @override
  Future<void> play() async {
    if (_disposed) return;
    try {
      await _player.play();
    } catch (_) {
      // Durum akışı hatayı ayrıca bildirir.
    }
  }

  @override
  Future<void> pause() async {
    if (_disposed) return;
    try {
      await _player.pause();
    } catch (_) {}
  }

  @override
  Future<void> seek(Duration position) async {
    if (_disposed) return;
    try {
      await _player.seek(position < Duration.zero ? Duration.zero : position);
    } catch (_) {}
  }

  @override
  Future<void> setSpeed(double speed) async {
    if (_disposed) return;
    try {
      await _player.setRate(speed);
    } catch (_) {}
  }

  @override
  Future<void> setVolume(double volume) async {
    if (_disposed) return;
    try {
      await _player.setVolume(volume.clamp(0.0, 1.0) * 100);
    } catch (_) {}
  }

  @override
  Future<void> selectAudioTrack(String id) async {
    if (_disposed) return;
    try {
      if (id == 'auto') {
        if (_state.selectedAudioTrackId != 'auto') {
          await _player.setAudioTrack(AudioTrack.auto());
          _emit(_state.copyWith(selectedAudioTrackId: 'auto'));
        }
        return;
      }
      if (_state.selectedAudioTrackId == id) return;
      for (final track in _rawAudioTracks) {
        if (track.id == id) {
          await _player.setAudioTrack(track);
          _emit(_state.copyWith(selectedAudioTrackId: id));
          return;
        }
      }
      await _player.setAudioTrack(AudioTrack.auto());
      _emit(_state.copyWith(selectedAudioTrackId: 'auto'));
    } catch (_) {}
  }

  @override
  Future<void> selectSubtitleTrack(String id) async {
    if (_disposed) return;
    try {
      if (id == 'no') {
        if (_state.selectedSubtitleTrackId != 'no') {
          await _player.setSubtitleTrack(SubtitleTrack.no());
          _emit(_state.copyWith(selectedSubtitleTrackId: 'no'));
        }
        return;
      }
      if (_state.selectedSubtitleTrackId == id) return;
      if (id == 'auto') {
        await _player.setSubtitleTrack(SubtitleTrack.auto());
        _emit(_state.copyWith(selectedSubtitleTrackId: 'auto'));
        return;
      }
      for (final track in _rawSubtitleTracks) {
        if (track.id == id) {
          await _player.setSubtitleTrack(track);
          _emit(_state.copyWith(selectedSubtitleTrackId: id));
          return;
        }
      }
      // Bilinmeyen kimlikte altyazıyı açmak yerine kapalı tut.
      await _player.setSubtitleTrack(SubtitleTrack.no());
      _emit(_state.copyWith(selectedSubtitleTrackId: 'no'));
    } catch (_) {}
  }

  @override
  Future<bool> waitForFirstFrame({
    Duration timeout = const Duration(seconds: 8),
  }) async {
    final generation = _openGeneration;
    final deadline = DateTime.now().add(timeout);
    final native = _player.platform;
    while (!_disposed && generation == _openGeneration) {
      if (_state.firstFrameReady) return true;
      if (native is NativePlayer) {
        try {
          final vo = await native.getProperty('vo-configured');
          if (vo.trim() == 'yes' &&
              (_state.status == PlaybackStatus.playing ||
                  _state.status == PlaybackStatus.paused ||
                  _state.status == PlaybackStatus.buffering)) {
            if (generation == _openGeneration && !_state.firstFrameReady) {
              _emit(_state.copyWith(firstFrameReady: true));
            }
            return generation == _openGeneration;
          }
        } catch (_) {
          // Özellik okunamazsa durum akışına güven.
        }
      }
      if (_state.status == PlaybackStatus.error) return false;
      if (_completed && !_playing && !_buffering) {
        // Akış ilk kare gelmeden sona erdi (404, bozuk adres, desteklenmeyen
        // biçim). Bunu oynatma hatası olarak bildir.
        if (generation == _openGeneration) {
          _emit(
            _state.copyWith(
              status: PlaybackStatus.error,
              errorMessage: _lastError ?? 'stream-ended',
            ),
          );
        }
        return false;
      }
      if (DateTime.now().isAfter(deadline)) {
        // İlk kare gelmediyse oynatma başladıysa yine de devam et.
        return _state.status == PlaybackStatus.playing;
      }
      await Future<void>.delayed(const Duration(milliseconds: 60));
    }
    return false;
  }

  void _startStatsTimer() {
    _statsTimer?.cancel();
    _statsTimer = Timer.periodic(const Duration(seconds: 2), (_) async {
      if (_disposed || !_state.hasMedia) return;
      // Duraklatılmış/boşta motorda gereksiz özellik okuma yapılmaz.
      if (_state.status != PlaybackStatus.playing &&
          _state.status != PlaybackStatus.buffering) {
        return;
      }
      final native = _player.platform;
      if (native is! NativePlayer) return;
      Future<String?> read(String name) async {
        try {
          return await native.getProperty(name);
        } catch (_) {
          return null;
        }
      }

      final drops = int.tryParse((await read('frame-drop-count')) ?? '');
      final videoRate = double.tryParse((await read('video-bitrate')) ?? '');
      final audioRate = double.tryParse((await read('audio-bitrate')) ?? '');
      final fps = double.tryParse((await read('estimated-vf-fps')) ?? '');
      if (_disposed) return;
      _emit(
        _state.copyWith(
          droppedFrames: drops,
          videoBitrateKbps:
              videoRate == null ? null : (videoRate / 1000).round(),
          audioBitrateKbps:
              audioRate == null ? null : (audioRate / 1000).round(),
          fps: (fps != null && fps > 0) ? fps : _state.fps,
        ),
      );
    });
  }

  @override
  Widget buildSurface({required Key key, required BoxFit fit}) {
    return Video(
      key: key,
      controller: _controller,
      fit: fit,
      controls: NoVideoControls,
      wakelock: false,
      pauseUponEnteringBackgroundMode: false,
      resumeUponEnteringForegroundMode: false,
      fill: HStreamColors.dark.playerBackground,
    );
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _statsTimer?.cancel();
    for (final sub in _subscriptions) {
      await sub.cancel();
    }
    // Yerel oynatıcı, video yüzeyi ağaçtan tamamen çıkmadan yıkılmaz.
    // Aksi hâlde bazı cihazlarda doku/surface serbest bırakılırken yerel
    // çökme (use-after-free) olabiliyor.
    if (Platform.isAndroid) {
      await Future<void>.delayed(const Duration(milliseconds: 150));
    }
    try {
      await _player.dispose();
    } catch (_) {}
    await _states.close();
  }
}
