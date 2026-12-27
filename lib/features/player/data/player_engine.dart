import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../app/app_preferences.dart';
import '../domain/player_service.dart';

/// Tek bir oynatma motorunun durumu (motor soyutlaması).
@immutable
class EngineState {
  const EngineState({
    this.status = PlaybackStatus.idle,
    this.url,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.buffer = Duration.zero,
    this.speed = 1.0,
    this.bufferingPercent = 0,
    this.firstFrameReady = false,
    this.errorMessage,
    this.videoWidth,
    this.videoHeight,
    this.videoCodec,
    this.audioCodec,
    this.videoBitrateKbps,
    this.audioBitrateKbps,
    this.fps,
    this.droppedFrames,
    this.audioTracks = const [],
    this.subtitleTracks = const [],
    this.selectedAudioTrackId = 'auto',
    this.selectedSubtitleTrackId = 'no',
  });

  final PlaybackStatus status;

  /// Yüklenmiş (veya yüklenmekte olan) adres.
  final String? url;
  final Duration position;
  final Duration duration;
  final Duration buffer;
  final double speed;
  final double bufferingPercent;
  final bool firstFrameReady;
  final String? errorMessage;
  final int? videoWidth;
  final int? videoHeight;
  final String? videoCodec;
  final String? audioCodec;
  final int? videoBitrateKbps;
  final int? audioBitrateKbps;
  final double? fps;
  final int? droppedFrames;
  final List<PlayerTrackInfo> audioTracks;
  final List<PlayerTrackInfo> subtitleTracks;
  final String selectedAudioTrackId;
  final String selectedSubtitleTrackId;

  bool get hasMedia => url != null;

  EngineState copyWith({
    PlaybackStatus? status,
    Object? url = _unset,
    Duration? position,
    Duration? duration,
    Duration? buffer,
    double? speed,
    double? bufferingPercent,
    bool? firstFrameReady,
    Object? errorMessage = _unset,
    Object? videoWidth = _unset,
    Object? videoHeight = _unset,
    Object? videoCodec = _unset,
    Object? audioCodec = _unset,
    Object? videoBitrateKbps = _unset,
    Object? audioBitrateKbps = _unset,
    Object? fps = _unset,
    Object? droppedFrames = _unset,
    List<PlayerTrackInfo>? audioTracks,
    List<PlayerTrackInfo>? subtitleTracks,
    String? selectedAudioTrackId,
    String? selectedSubtitleTrackId,
  }) {
    return EngineState(
      status: status ?? this.status,
      url: identical(url, _unset) ? this.url : url as String?,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      buffer: buffer ?? this.buffer,
      speed: speed ?? this.speed,
      bufferingPercent: bufferingPercent ?? this.bufferingPercent,
      firstFrameReady: firstFrameReady ?? this.firstFrameReady,
      errorMessage: identical(errorMessage, _unset)
          ? this.errorMessage
          : errorMessage as String?,
      videoWidth: identical(videoWidth, _unset)
          ? this.videoWidth
          : videoWidth as int?,
      videoHeight: identical(videoHeight, _unset)
          ? this.videoHeight
          : videoHeight as int?,
      videoCodec: identical(videoCodec, _unset)
          ? this.videoCodec
          : videoCodec as String?,
      audioCodec: identical(audioCodec, _unset)
          ? this.audioCodec
          : audioCodec as String?,
      videoBitrateKbps: identical(videoBitrateKbps, _unset)
          ? this.videoBitrateKbps
          : videoBitrateKbps as int?,
      audioBitrateKbps: identical(audioBitrateKbps, _unset)
          ? this.audioBitrateKbps
          : audioBitrateKbps as int?,
      fps: identical(fps, _unset) ? this.fps : fps as double?,
      droppedFrames: identical(droppedFrames, _unset)
          ? this.droppedFrames
          : droppedFrames as int?,
      audioTracks: audioTracks ?? this.audioTracks,
      subtitleTracks: subtitleTracks ?? this.subtitleTracks,
      selectedAudioTrackId:
          selectedAudioTrackId ?? this.selectedAudioTrackId,
      selectedSubtitleTrackId:
          selectedSubtitleTrackId ?? this.selectedSubtitleTrackId,
    );
  }
}

const Object _unset = Object();

/// Motor yapılandırması (donanım çözme, tampon profili ve tercih edilen dil).
@immutable
class EngineConfig {
  const EngineConfig({
    required this.hardwareDecode,
    required this.bufferMode,
    this.preferredAudioLanguage = '',
    this.audioDelayMs = 0,
  });

  final bool hardwareDecode;
  final BufferMode bufferMode;

  /// Uygulama dili (`tr` / `en`). Boşsa otomatik seçim yapılmaz.
  final String preferredAudioLanguage;

  /// Ses gecikmesi ayarı (milisaniye). Artı değer sesi geciktirir.
  final int audioDelayMs;

  @override
  bool operator ==(Object other) =>
      other is EngineConfig &&
      other.hardwareDecode == hardwareDecode &&
      other.bufferMode == bufferMode &&
      other.preferredAudioLanguage == preferredAudioLanguage &&
      other.audioDelayMs == audioDelayMs;

  @override
  int get hashCode => Object.hash(
    hardwareDecode,
    bufferMode,
    preferredAudioLanguage,
    audioDelayMs,
  );
}

/// Tek bir oynatma motoru soyutlaması (media_kit, testlerde sahte motor).
abstract class PlayerEngine {
  int get id;

  EngineState get state;
  Stream<EngineState> get states;

  /// Motorun uygulama ayarlarına göre yapılandırılması.
  Future<void> configure(EngineConfig config);

  /// Yeni bir medya açar. [play] false ise ön yükleme (prefetch) yapılır.
  Future<void> open(
    String url, {
    Map<String, String> headers = const {},
    required bool play,
    Duration? startPosition,
  });

  Future<void> play();
  Future<void> pause();
  Future<void> seek(Duration position);
  Future<void> setSpeed(double speed);

  /// Ses düzeyi (0..1).
  Future<void> setVolume(double volume);
  Future<void> selectAudioTrack(String id);
  Future<void> selectSubtitleTrack(String id);

  /// İlk kare çizilene kadar bekler. Süre dolarsa false döner.
  Future<bool> waitForFirstFrame({
    Duration timeout = const Duration(seconds: 8),
  });

  /// Video yüzeyi (media_kit `Video` veya testlerde yer tutucu).
  Widget buildSurface({required Key key, required BoxFit fit});

  Future<void> dispose();
}

/// Oynatıcı oturumları arasında yerel motor yaşam döngüsünü sıraya koyar.
///
/// Bir oturum kapanırken eski motorların (mpv, video yüzeyi, donanım
/// çözücüleri) yıkımı sürerken yeni oturumun motor açması bazı cihazlarda
/// yerel çökme (donanım çözücü sınırı / serbest bırakılan yüzey) yapıyordu.
/// Yeni oturum, önceki oturumun yıkımı bitmeden başlamaz.
class PlayerEngineLifecycle {
  static Future<void> _pending = Future<void>.value();

  /// Süren oturum kapanışının bitmesini bekler.
  static Future<void> get pending => _pending;

  /// Yeni bir kapanış sırası başlatır; iş bitince [Completer.complete]
  /// çağrılmalıdır.
  static Completer<void> begin() {
    final done = Completer<void>();
    _pending = _pending
        .catchError((Object _) {})
        .then((_) => done.future);
    return done;
  }
}
