import 'package:flutter/widgets.dart';

/// Oynatıcı durumu.
enum PlaybackStatus {
  idle,
  opening,
  buffering,
  playing,
  paused,
  completed,
  error,
}

/// Oynatma kuyruğundaki tek bir içerik (kanal, film veya bölüm).
///
/// Ağ adresi (URL) burada tutulmaz; Xtream gibi kaynaklarda adres oynatma
/// anında [PlaybackTrackResolver] ile üretilir.
@immutable
class PlaybackTrack {
  const PlaybackTrack({
    required this.mediaId,
    required this.title,
    required this.isLive,
    this.subtitle,
    this.logo,
    this.channelNumber,
    this.tvgId,
    this.seasonNumber,
    this.episodeNumber,
    this.directUrl,
    this.containerExtension,
    this.seriesKey,
    this.profileId,
  });

  final int mediaId;
  final String title;

  /// Kanal numarası, bölüm kodu gibi kısa açıklama.
  final String? subtitle;
  final bool isLive;
  final String? logo;

  /// Canlı kanal numarası (uzaktan kumandayla sayı girerek zapping için).
  final int? channelNumber;

  /// EPG eşleşmesi için XMLTV kanal kimliği.
  final String? tvgId;
  final int? seasonNumber;
  final int? episodeNumber;

  /// M3U gibi doğrudan oynatılabilir kaynaklarda tam adres.
  final String? directUrl;
  final String? containerExtension;

  /// Dizi bölümlerinde ses/altyazı tercihini dizi bazında saklamak için anahtar
  /// (Xtream `series_id` veya dizi adı). Canlı ve filmlerde `null`.
  final String? seriesKey;

  /// Yerel indirme oynatımını bu profille sınırlamak için profil kimliği.
  final int? profileId;

  @override
  bool operator ==(Object other) =>
      other is PlaybackTrack && other.mediaId == mediaId;

  @override
  int get hashCode => mediaId.hashCode;
}

/// Çözümlenmiş yayın adresi ve ek HTTP başlıkları.
@immutable
class PlaybackSource {
  const PlaybackSource({required this.url, this.headers = const {}});

  final String url;
  final Map<String, String> headers;
}

/// [PlaybackTrack] için oynatılabilir adresi üretir.
abstract interface class PlaybackTrackResolver {
  Future<PlaybackSource> resolve(PlaybackTrack track);
}

/// Seçilebilir ses / altyazı parçası.
@immutable
class PlayerTrackInfo {
  const PlayerTrackInfo({
    required this.id,
    this.title,
    this.language,
    this.codec,
  });

  final String id;
  final String? title;
  final String? language;
  final String? codec;

  /// Listede gösterilecek etiket: dil → başlık → kodek → kimlik.
  String get label {
    final lang = language?.trim();
    final t = title?.trim();
    if (lang != null && lang.isNotEmpty) return lang;
    if (t != null && t.isNotEmpty) return t;
    final c = codec?.trim();
    if (c != null && c.isNotEmpty) return c;
    return id;
  }

  @override
  bool operator ==(Object other) =>
      other is PlayerTrackInfo &&
      other.id == id &&
      other.title == title &&
      other.language == language &&
      other.codec == codec;

  @override
  int get hashCode => Object.hash(id, title, language, codec);
}

const Object _unset = Object();

/// Oynatıcının anlık görüntüsü. Dinleyiciler bu değişmez nesneyi alır.
@immutable
class PlayerSnapshot {
  const PlayerSnapshot({
    this.status = PlaybackStatus.idle,
    this.trackIndex = -1,
    this.track,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.buffer = Duration.zero,
    this.speed = 1.0,
    this.bufferingPercent = 0,
    this.firstFrameReady = false,
    this.reconnecting = false,
    this.reconnectAttempt = 0,
    this.maxReconnectAttempts = 4,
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
    this.hardwareDecode = true,
    this.queueLength = 0,
  });

  final PlaybackStatus status;
  final int trackIndex;
  final PlaybackTrack? track;
  final Duration position;
  final Duration duration;
  final Duration buffer;
  final double speed;
  final double bufferingPercent;
  final bool firstFrameReady;
  final bool reconnecting;
  final int reconnectAttempt;
  final int maxReconnectAttempts;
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
  final bool hardwareDecode;
  final int queueLength;

  bool get isLive => track?.isLive ?? false;
  bool get hasPrevious => trackIndex > 0;
  bool get hasNext => trackIndex >= 0 && trackIndex < queueLength - 1;
  bool get isPlaying => status == PlaybackStatus.playing;
  bool get isBusy =>
      status == PlaybackStatus.opening || status == PlaybackStatus.buffering;

  PlayerSnapshot copyWith({
    PlaybackStatus? status,
    Object? trackIndex = _unset,
    Object? track = _unset,
    Duration? position,
    Duration? duration,
    Duration? buffer,
    double? speed,
    double? bufferingPercent,
    bool? firstFrameReady,
    bool? reconnecting,
    int? reconnectAttempt,
    int? maxReconnectAttempts,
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
    bool? hardwareDecode,
    int? queueLength,
  }) {
    return PlayerSnapshot(
      status: status ?? this.status,
      trackIndex: identical(trackIndex, _unset)
          ? this.trackIndex
          : trackIndex as int,
      track: identical(track, _unset)
          ? this.track
          : track as PlaybackTrack?,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      buffer: buffer ?? this.buffer,
      speed: speed ?? this.speed,
      bufferingPercent: bufferingPercent ?? this.bufferingPercent,
      firstFrameReady: firstFrameReady ?? this.firstFrameReady,
      reconnecting: reconnecting ?? this.reconnecting,
      reconnectAttempt: reconnectAttempt ?? this.reconnectAttempt,
      maxReconnectAttempts:
          maxReconnectAttempts ?? this.maxReconnectAttempts,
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
      hardwareDecode: hardwareDecode ?? this.hardwareDecode,
      queueLength: queueLength ?? this.queueLength,
    );
  }
}

/// Oynatıcı servisi — sunum katmanının bağımlı olduğu tek arayüz.
///
/// Hızlı zapping için önceki ve sonraki içerikler önceden bağlanır; yeni
/// içerik ilk karesini üretene kadar önceki kare ekranda kalır.
abstract class PlayerService {
  PlayerSnapshot get snapshot;
  Stream<PlayerSnapshot> get snapshots;

  List<PlaybackTrack> get queue;

  /// Yeni bir kuyruk başlatır ve [index]'teki içeriği açar.
  Future<void> setQueue(
    List<PlaybackTrack> tracks,
    int index, {
    Duration? startPosition,
  });

  /// Kuyruktaki başka bir içeriğe geçer (zapping / sonraki bölüm).
  Future<void> playIndex(int index, {Duration? startPosition});

  Future<void> next();
  Future<void> previous();
  Future<void> togglePlayPause();
  Future<void> play();
  Future<void> pause();
  Future<void> seek(Duration position);
  Future<void> seekBy(Duration delta);
  Future<void> setSpeed(double speed);

  /// Ses düzeyi (0..1).
  Future<void> setVolume(double volume);
  Future<void> selectAudioTrack(String id);
  Future<void> selectSubtitleTrack(String id);

  /// Hata sonrası aktif içeriği yeniden açmayı dener.
  Future<void> retry();

  /// Oynatıcı yüzeyi: aktif ve (gerekiyorsa) önceki kareyi birlikte çizer.
  Widget buildVideoSurface({required BoxFit fit});

  Future<void> dispose();
}
