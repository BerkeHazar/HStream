import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../app/app_preferences.dart';
import '../../../app/providers.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/enums.dart';
import '../../../core/motion/hstream_motion.dart';
import '../../../core/platform/native_bridge.dart';
import '../../../core/theme/hstream_colors.dart';
import '../../../core/widgets/hstream_common.dart';
import '../../../core/widgets/hstream_focus_card.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../catalog/domain/catalog_repository.dart';
import '../../catalog/presentation/widgets/catalog_widgets.dart';
import '../../downloads/presentation/downloads_providers.dart';
import '../data/pooled_player_service.dart';
import '../data/player_engine.dart';
import '../domain/player_service.dart';
import '../domain/track_language.dart';
import 'playback_launcher.dart';

/// Oynatılan içeriğin güncel veritabanı kaydı (açıklama, süre, puan).
final _playerMediaProvider = StreamProvider.autoDispose
    .family<MediaItem?, int>(
      (ref, id) => ref.watch(catalogRepositoryProvider).watchMediaById(id),
    );

/// Oynatılan içeriğin aktif profildeki geçmiş kaydı.
final _playerHistoryProvider = StreamProvider.autoDispose
    .family<HistoryEntry?, int>((ref, mediaId) {
      final profileId = ref.watch(activeProfileIdProvider);
      if (profileId == null) return Stream<HistoryEntry?>.value(null);
      return ref
          .watch(catalogRepositoryProvider)
          .watchHistoryEntry(profileId, mediaId);
    });

enum _GestureZone { none, volume, brightness, zap }

/// Tam ekran oynatıcı.
///
/// - Dikeyde: başlık + 16:9 video + açıklama, işlemler ve bölüm listesi.
/// - Yatayda: tam ekran video, referans tarzı kontroller, kilit ve PiP.
/// - Hızlı zapping: sol/sağ (canlıda) veya yukarı/aşağı ile kanal değiştirir.
/// - Kumandada OK oynat/duraklat; OK basılı tutunca kontroller açılır.
/// - Kontroller 3 saniye sonra kendiliğinden gizlenir.
class PlayerScreen extends ConsumerStatefulWidget {
  const PlayerScreen({super.key, required this.launch});

  final PlayerLaunch launch;

  @override
  ConsumerState<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends ConsumerState<PlayerScreen> {
  static const List<LogicalKeyboardKey> _digitKeys = [
    LogicalKeyboardKey.digit0,
    LogicalKeyboardKey.digit1,
    LogicalKeyboardKey.digit2,
    LogicalKeyboardKey.digit3,
    LogicalKeyboardKey.digit4,
    LogicalKeyboardKey.digit5,
    LogicalKeyboardKey.digit6,
    LogicalKeyboardKey.digit7,
    LogicalKeyboardKey.digit8,
    LogicalKeyboardKey.digit9,
  ];
  static const List<LogicalKeyboardKey> _numpadKeys = [
    LogicalKeyboardKey.numpad0,
    LogicalKeyboardKey.numpad1,
    LogicalKeyboardKey.numpad2,
    LogicalKeyboardKey.numpad3,
    LogicalKeyboardKey.numpad4,
    LogicalKeyboardKey.numpad5,
    LogicalKeyboardKey.numpad6,
    LogicalKeyboardKey.numpad7,
    LogicalKeyboardKey.numpad8,
    LogicalKeyboardKey.numpad9,
  ];
  static const List<int> _speedOptions = [50, 75, 100, 125, 150, 175, 200];
  static const List<int> _sleepOptions = [15, 30, 45, 60, 90];

  final FocusNode _rootFocus = FocusNode(debugLabel: 'player-root');
  final FocusNode _playPauseFocus = FocusNode(debugLabel: 'player-play-pause');

  late final PooledPlayerService _service;
  late final CatalogRepository _repository;
  late final int _profileId;
  late final PlayerSettings _settings;
  late AppLocalizations _l10n;

  StreamSubscription<PlayerSnapshot>? _subscription;
  StreamSubscription<bool>? _pipSubscription;

  PlayerSnapshot _snapshot = const PlayerSnapshot();
  AspectMode _aspectMode = AspectMode.contain;
  bool _controlsVisible = true;
  bool _statsVisible = false;
  bool _overlayOpen = false;
  bool _pipSupported = false;
  bool _wakeLockEnabled = false;
  bool _disposed = false;
  bool _completedHandled = false;
  /// Kullanıcı "İzlendi" ile tamamlandı işaretledi ve oynatma ilerlemesi bunu
  /// geri yazmamalı.
  bool _watchedMarked = false;
  bool _userPaused = false;
  bool _locked = false;
  bool _showUnlock = false;
  bool _lastLandscape = false;
  int? _playerSeason;

  String _digitBuffer = '';
  double _volume = 1.0;
  double _brightness = 0.5;
  _GestureZone _gestureZone = _GestureZone.none;
  double _gestureStartY = 0;
  double _gestureStartValue = 0;
  bool _gestureMoved = false;
  bool _osdVisible = false;
  bool _osdOnRight = true;
  IconData _osdIcon = Icons.volume_up_rounded;
  String _osdLabel = '';
  double _osdValue = 0;
  Timer? _osdTimer;
  Timer? _uiTimer;
  Timer? _digitTimer;
  Timer? _hideTimer;
  Timer? _progressTimer;
  Timer? _sleepTicker;
  Timer? _autoNextTimer;
  DateTime? _sleepDeadline;
  int _sleepTotalMinutes = 0;

  @override
  void initState() {
    super.initState();
    _repository = ref.read(catalogRepositoryProvider);
    _profileId = ref.read(activeProfileIdProvider) ?? 0;
    final settings = ref.read(settingsControllerProvider).player;
    _settings = settings;
    _aspectMode = settings.aspectMode;
    final localeCode = ref.read(settingsControllerProvider).localeCode;
    final deviceLanguage =
        WidgetsBinding.instance.platformDispatcher.locale.languageCode == 'tr'
            ? 'tr'
            : 'en';
    final appLanguage = localeCode.isNotEmpty ? localeCode : deviceLanguage;
    final engineFactory = ref.read(playerEngineFactoryProvider);
    _service = PooledPlayerService(
      resolver: ref.read(playbackResolverProvider),
      engineFactory: engineFactory,
      config: EngineConfig(
        hardwareDecode: settings.hardwareDecoding,
        bufferMode: settings.bufferMode,
        preferredAudioLanguage: appLanguage,
        audioDelayMs: settings.audioDelayMs,
      ),
      trackPreferences: ref.read(trackPreferenceStoreProvider),
    );
    _snapshot = _service.snapshot;
    _subscription = _service.snapshots.listen(_onSnapshot);
    _progressTimer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => _saveCurrentProgress(periodic: true),
    );
    // Oynatıcıda cihaz döndürülebilir; yön düğmesi açıkça kilitler.
    unawaited(SystemChrome.setPreferredOrientations(DeviceOrientation.values));
    unawaited(
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge),
    );
    _initPlatformFeatures();
    _start();
    unawaited(
      HStreamNative.getBrightness().then((value) {
        if (value != null && mounted) _brightness = value;
      }),
    );
    unawaited(
      HStreamNative.getSystemVolume().then((value) {
        if (value != null && mounted) _volume = value;
      }),
    );
  }

  Future<void> _initPlatformFeatures() async {
    _pipSupported = await HStreamNative.isPipSupported();
    if (_disposed) return;
    await HStreamNative.setAutoEnterPip(enabled: true);
    // Bekleme sırasında ekran kapatıldıysa abonelik kurup sızdırma.
    if (_disposed) return;
    _pipSubscription = HStreamNative.pipChanges.listen((inPip) {
      if (!mounted) return;
      if (inPip) {
        _hideControls(force: true);
      } else if (_snapshot.status == PlaybackStatus.paused && !_userPaused) {
        unawaited(_service.play());
      }
    });
  }

  Future<void> _start() async {
    if (_profileId == 0) return;
    if (_settings.defaultSpeed != 1.0) {
      unawaited(_service.setSpeed(_settings.defaultSpeed));
    }
    try {
      await _service.setQueue(
        widget.launch.tracks,
        widget.launch.index,
        startPosition: widget.launch.startPosition,
      );
    } catch (_) {
      // Kuyruk yüklenemedi (ör. ekran bu sırada kapandı); hata oynatıcı
      // yüzeyinde gösterilir, burada işlenmemiş async hatası bırakma.
      return;
    }
    if (_disposed || !mounted) return;
    _recordLiveOpened();
  }

  void _recordLiveOpened() {
    final track = _snapshot.track;
    if (track == null || !track.isLive || _profileId == 0) return;
    unawaited(
      _repository.saveProgress(
        profileId: _profileId,
        mediaId: track.mediaId,
        positionMs: 0,
        durationMs: 0,
      ),
    );
  }

  @override
  void dispose() {
    _disposed = true;
    _hideTimer?.cancel();
    _uiTimer?.cancel();
    _osdTimer?.cancel();
    _digitTimer?.cancel();
    _progressTimer?.cancel();
    _sleepTicker?.cancel();
    _autoNextTimer?.cancel();
    _subscription?.cancel();
    _pipSubscription?.cancel();
    unawaited(_saveCurrentProgress(force: true, fromDispose: true));
    unawaited(_service.dispose());
    if (_wakeLockEnabled) {
      unawaited(WakelockPlus.disable().catchError((Object _) {}));
    }
    unawaited(HStreamNative.setAutoEnterPip(enabled: false));
    unawaited(HStreamNative.setBrightness(null));
    unawaited(SystemChrome.setPreferredOrientations(const []));
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    _rootFocus.dispose();
    _playPauseFocus.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Durum akışı
  // ---------------------------------------------------------------------------

  void _onSnapshot(PlayerSnapshot next) {
    if (_disposed) return;
    final previous = _snapshot;
    _snapshot = next;
    if (mounted) {
      // Konum/tampon gibi yalnızca ilerleme çubuğunu etkileyen akışlar saniyede
      // en fazla ~8 kez yeniden çizer; durum ve parça değişimleri anında gelir.
      final major =
          next.status != previous.status ||
          next.trackIndex != previous.trackIndex ||
          next.track?.mediaId != previous.track?.mediaId ||
          next.firstFrameReady != previous.firstFrameReady ||
          next.reconnecting != previous.reconnecting ||
          next.reconnectAttempt != previous.reconnectAttempt ||
          next.errorMessage != previous.errorMessage ||
          next.selectedAudioTrackId != previous.selectedAudioTrackId ||
          next.selectedSubtitleTrackId != previous.selectedSubtitleTrackId ||
          next.audioTracks.length != previous.audioTracks.length ||
          next.subtitleTracks.length != previous.subtitleTracks.length ||
          next.videoWidth != previous.videoWidth ||
          next.videoHeight != previous.videoHeight ||
          next.videoCodec != previous.videoCodec ||
          next.audioCodec != previous.audioCodec ||
          next.fps != previous.fps ||
          next.droppedFrames != previous.droppedFrames ||
          next.speed != previous.speed ||
          next.queueLength != previous.queueLength;
      if (major) {
        _uiTimer?.cancel();
        _uiTimer = null;
        setState(() {});
      } else {
        _uiTimer ??= Timer(const Duration(milliseconds: 120), () {
          _uiTimer = null;
          if (mounted && !_disposed) setState(() {});
        });
      }
    }

    final busy =
        next.status == PlaybackStatus.playing ||
        next.status == PlaybackStatus.buffering ||
        next.status == PlaybackStatus.opening;
    if (busy && !_wakeLockEnabled) {
      _wakeLockEnabled = true;
      unawaited(WakelockPlus.enable().catchError((Object _) {}));
    } else if (!busy && _wakeLockEnabled) {
      _wakeLockEnabled = false;
      unawaited(WakelockPlus.disable().catchError((Object _) {}));
    }

    if (next.trackIndex != previous.trackIndex ||
        next.track?.mediaId != previous.track?.mediaId) {
      _completedHandled = false;
      _watchedMarked = false;
      _userPaused = false;
      _playerSeason = null;
      _locked = false;
      _showUnlock = false;
    }
    if (next.status == PlaybackStatus.completed &&
        previous.status != PlaybackStatus.completed) {
      _handleCompleted();
    }
    if (next.firstFrameReady && !previous.firstFrameReady) {
      if (next.status == PlaybackStatus.playing) _scheduleHide();
    } else if (next.status == PlaybackStatus.playing &&
        previous.status != PlaybackStatus.playing) {
      _scheduleHide();
    }
    if (next.status == PlaybackStatus.paused && _controlsVisible) {
      _hideTimer?.cancel();
    }
  }

  void _handleCompleted() {
    if (_completedHandled) return;
    _completedHandled = true;
    unawaited(_saveCurrentProgress(completed: true, force: true));
    if (!mounted) return;
    setState(() => _controlsVisible = true);
    final canAutoNext =
        _settings.autoPlayNext &&
        !_snapshot.isLive &&
        _snapshot.hasNext &&
        _profileId != 0;
    if (canAutoNext) {
      _autoNextTimer?.cancel();
      _autoNextTimer = Timer(const Duration(seconds: 2), () {
        if (!mounted || _disposed) return;
        if (_snapshot.status == PlaybackStatus.completed) {
          unawaited(_openIndex(_snapshot.trackIndex + 1));
        }
      });
    }
  }

  // ---------------------------------------------------------------------------
  // Geçmiş / ilerleme kaydı
  // ---------------------------------------------------------------------------

  Future<void> _saveCurrentProgress({
    bool completed = false,
    bool force = false,
    bool periodic = false,
    bool fromDispose = false,
  }) async {
    final snap = _snapshot;
    final track = snap.track;
    if (track == null || _profileId == 0) return;
    // "İzlendi" işareti elle konduysa periyodik/çıkış kaydı onu geri almasın.
    if (_watchedMarked && !completed) return;
    try {
      if (track.isLive) {
        return;
      }
      if (snap.status == PlaybackStatus.opening && !force) return;
      var positionMs = snap.position.inMilliseconds;
      var durationMs = snap.duration.inMilliseconds;
      if (durationMs <= 0) durationMs = positionMs;
      if (positionMs <= 0 && !completed) return;
      final isDone =
          completed ||
          (durationMs > 0 && positionMs >= (durationMs * 0.95).round());
      if (isDone) {
        positionMs = durationMs > 0 ? durationMs : positionMs;
      }
      await _repository.saveProgress(
        profileId: _profileId,
        mediaId: track.mediaId,
        positionMs: positionMs,
        durationMs: durationMs,
        completed: isDone,
      );
    } catch (_) {
      // Geçmiş kaydı başarısız olsa da oynatma devam eder.
    }
  }

  /// "İzlendi" düğmesi: tamamlandıysa sıfırlar, değilse tamamlandı işaretler.
  Future<void> _toggleWatched(HistoryEntry? entry) async {
    final snap = _snapshot;
    final track = snap.track;
    if (track == null || track.isLive || _profileId == 0) return;
    var current = entry;
    // Sağlayıcı henüz yüklenmediyse (autoDispose ilk okuma) gerçek kaydı
    // doğrudan oku; aksi hâlde işaretli içerik yeniden "izlendi" yapılır.
    if (current == null) {
      current = await _repository.getHistoryEntry(_profileId, track.mediaId);
      if (!mounted || _disposed) return;
    }
    final wasCompleted = current?.completed ?? false;
    var durationMs = snap.duration.inMilliseconds;
    if (durationMs <= 0) durationMs = current?.durationMs ?? 0;
    if (wasCompleted) {
      _watchedMarked = false;
      await _repository.saveProgress(
        profileId: _profileId,
        mediaId: track.mediaId,
        positionMs: 0,
        durationMs: durationMs,
        completed: false,
      );
    } else {
      var target = durationMs;
      if (target <= 0) target = current?.durationMs ?? 0;
      if (target <= 0) {
        target = snap.position.inMilliseconds;
      }
      if (target <= 0) target = 1;
      _watchedMarked = true;
      await _repository.saveProgress(
        profileId: _profileId,
        mediaId: track.mediaId,
        positionMs: target,
        durationMs: target,
        completed: true,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Kuyruk ve zapping
  // ---------------------------------------------------------------------------

  Future<void> _openIndex(int index, {Duration? startPosition}) async {
    final length = _service.queue.length;
    if (length == 0 || index < 0 || index >= length) return;
    _autoNextTimer?.cancel();
    _digitBuffer = '';
    _digitTimer?.cancel();
    final previous = _snapshot;
    if (previous.track != null &&
        previous.status != PlaybackStatus.completed &&
        previous.track!.mediaId != _service.queue[index].mediaId) {
      await _saveCurrentProgress();
    }
    if (_disposed || !mounted) return;
    if (_statsVisible) setState(() {});
    try {
      await _service.playIndex(index, startPosition: startPosition);
    } catch (_) {
      return;
    }
    if (_disposed || !mounted) return;
    _recordLiveOpened();
  }

  void _zapNext() {
    final snap = _snapshot;
    final length = snap.queueLength;
    if (length <= 1 || snap.trackIndex < 0) return;
    if (snap.isLive) {
      unawaited(_openIndex((snap.trackIndex + 1) % length));
    } else if (snap.hasNext) {
      unawaited(_openIndex(snap.trackIndex + 1));
    }
  }

  void _zapPrevious() {
    final snap = _snapshot;
    final length = snap.queueLength;
    if (length <= 1 || snap.trackIndex < 0) return;
    if (snap.isLive) {
      unawaited(_openIndex((snap.trackIndex - 1 + length) % length));
    } else if (snap.hasPrevious) {
      unawaited(_openIndex(snap.trackIndex - 1));
    }
  }

  void _onVerticalSwipe(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    if (velocity < -250) {
      _zapNext();
    } else if (velocity > 250) {
      _zapPrevious();
    }
  }

  // ---------------------------------------------------------------------------
  // Jestler: sağ kenar dikey = ses, sol kenar dikey = parlaklık, orta = zapping
  // ---------------------------------------------------------------------------

  void _onVideoDragStart(DragStartDetails details) {
    if (_locked) {
      _gestureZone = _GestureZone.none;
      return;
    }
    final width = MediaQuery.sizeOf(context).width;
    final dx = details.localPosition.dx;
    if (dx >= width * 0.65) {
      _gestureZone = _GestureZone.volume;
      _gestureStartValue = _volume;
    } else if (dx <= width * 0.35) {
      _gestureZone = _GestureZone.brightness;
      _gestureStartValue = _brightness;
    } else {
      _gestureZone = _GestureZone.zap;
    }
    _gestureStartY = details.localPosition.dy;
    _gestureMoved = false;
    // Ses/parlaklık ayarı sırasında oynatıcı kumandası gizlenir; ekranda
    // yalnızca kenardaki dikey gösterge kalır.
    if ((_gestureZone == _GestureZone.volume ||
            _gestureZone == _GestureZone.brightness) &&
        _controlsVisible) {
      _hideControls();
    }
  }

  void _onVideoDragUpdate(DragUpdateDetails details) {
    final zone = _gestureZone;
    if (_locked || zone == _GestureZone.none || zone == _GestureZone.zap) {
      return;
    }
    final dy = _gestureStartY - details.localPosition.dy;
    if (!_gestureMoved && dy.abs() < 10) return;
    _gestureMoved = true;
    final travel = (MediaQuery.sizeOf(context).height * 0.6).clamp(180.0, 640.0);
    final value = (_gestureStartValue + dy / travel).clamp(0.0, 1.0);
    if (zone == _GestureZone.volume) {
      _volume = value;
      unawaited(HStreamNative.setSystemVolume(_volume));
      _showGestureOsd(
        Icons.volume_up_rounded,
        _l10n.volume,
        value,
        onRight: true,
      );
    } else if (zone == _GestureZone.brightness) {
      _brightness = value;
      unawaited(HStreamNative.setBrightness(_brightness));
      _showGestureOsd(
        Icons.brightness_6_rounded,
        _l10n.brightness,
        value,
        onRight: false,
      );
    }
  }

  void _onVideoDragEnd(DragEndDetails details) {
    final zone = _gestureZone;
    _gestureZone = _GestureZone.none;
    if (zone == _GestureZone.zap &&
        !_locked &&
        _snapshot.isLive &&
        _snapshot.queueLength > 1) {
      _onVerticalSwipe(details);
    }
  }

  void _showGestureOsd(
    IconData icon,
    String label,
    double value, {
    required bool onRight,
  }) {
    _osdTimer?.cancel();
    setState(() {
      _osdVisible = true;
      _osdIcon = icon;
      _osdLabel = label;
      _osdValue = value;
      _osdOnRight = onRight;
    });
    _osdTimer = Timer(const Duration(milliseconds: 1100), () {
      if (mounted && !_disposed) setState(() => _osdVisible = false);
    });
  }

  /// Ses ve parlaklık göstergesi: ekranın kenarında dikey ince bir şerit.
  /// Ses sağ kenarda, parlaklık sol kenarda çıkar; oynatıcı kumandasının
  /// üstüne binmez.
  Widget _buildGestureOsd() {
    final c = _chromeColors(context.hstreamColors);
    final percent = (_osdValue.clamp(0.0, 1.0) * 100).round();
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxHeight = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : 320.0;
        final barHeight = (maxHeight * 0.28).clamp(48.0, 128.0).toDouble();
        return SafeArea(
          child: Align(
            alignment: _osdOnRight
                ? Alignment.centerRight
                : Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Semantics(
                label: _osdLabel,
                value: '$percent%',
                liveRegion: true,
                child: Container(
                  width: 54,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: c.playerSurface.withValues(alpha: 0.88),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(_osdIcon, size: 18, color: c.text),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: SizedBox(
                          width: 6,
                          height: barHeight,
                          child: RotatedBox(
                            quarterTurns: 3,
                            child: LinearProgressIndicator(
                              value: _osdValue.clamp(0.0, 1.0),
                              minHeight: 6,
                              backgroundColor: c.track,
                              color: c.accent,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      HStreamMonoText(
                        '$percent%',
                        fontSize: 11,
                        color: c.text,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Oynatma kontrolleri
  // ---------------------------------------------------------------------------

  Future<void> _togglePlayPause() async {
    if (_snapshot.status == PlaybackStatus.error) {
      _completedHandled = false;
      await _service.retry();
      return;
    }
    _userPaused = _snapshot.status != PlaybackStatus.paused;
    if (_snapshot.status == PlaybackStatus.completed) {
      _completedHandled = false;
    }
    await _service.togglePlayPause();
    _bumpControls();
  }

  Future<void> _retry() async {
    _completedHandled = false;
    await _service.retry();
  }

  void _seekBy(Duration delta) {
    if (_snapshot.isLive) return;
    if (_snapshot.duration <= Duration.zero) return;
    var target = _snapshot.position + delta;
    if (target < Duration.zero) target = Duration.zero;
    if (target > _snapshot.duration) target = _snapshot.duration;
    unawaited(_service.seek(target));
    _bumpControls();
  }

  Future<void> _toggleOrientation(bool isLandscape) async {
    _bumpControls();
    setState(() {
      _locked = false;
      _showUnlock = false;
    });
    await SystemChrome.setPreferredOrientations(
      isLandscape
          ? const [DeviceOrientation.portraitUp]
          : const [
              DeviceOrientation.landscapeLeft,
              DeviceOrientation.landscapeRight,
            ],
    );
  }

  // ---------------------------------------------------------------------------
  // Kanal numarası tamponu
  // ---------------------------------------------------------------------------

  int? _digitForKey(LogicalKeyboardKey key) {
    final i = _digitKeys.indexOf(key);
    if (i >= 0) return i;
    final n = _numpadKeys.indexOf(key);
    if (n >= 0) return n;
    return null;
  }

  bool get _queueHasChannelNumbers =>
      _service.queue.any((track) => track.channelNumber != null);

  void _onDigit(int digit) {
    if (!_queueHasChannelNumbers) return;
    _digitBuffer = '$_digitBuffer$digit';
    final normalized = _digitBuffer.replaceFirst(RegExp(r'^0+'), '');
    if (normalized.isEmpty) {
      _digitTimer?.cancel();
      _digitTimer = Timer(
        const Duration(milliseconds: 1500),
        _commitDigitBuffer,
      );
      setState(() {});
      return;
    }
    final exact = <int>[];
    final prefix = <int>[];
    final queue = _service.queue;
    for (var i = 0; i < queue.length; i++) {
      final number = queue[i].channelNumber;
      if (number == null) continue;
      final text = number.toString();
      if (text == normalized) {
        exact.add(i);
      } else if (text.startsWith(normalized)) {
        prefix.add(i);
      }
    }
    if (exact.isEmpty && prefix.isEmpty) {
      _digitBuffer = '';
      _digitTimer?.cancel();
      setState(() {});
      return;
    }
    _digitTimer?.cancel();
    _digitTimer = Timer(
      const Duration(milliseconds: 1500),
      _commitDigitBuffer,
    );
    setState(() {});
    if (exact.length == 1 && prefix.isEmpty) {
      final target = exact.first;
      _digitTimer?.cancel();
      _digitBuffer = '';
      setState(() {});
      unawaited(_openIndex(target));
    }
  }

  void _commitDigitBuffer() {
    _digitTimer?.cancel();
    final buffer = _digitBuffer;
    _digitBuffer = '';
    if (!mounted) return;
    setState(() {});
    final normalized = buffer.replaceFirst(RegExp(r'^0+'), '');
    if (normalized.isEmpty) return;
    final queue = _service.queue;
    for (var i = 0; i < queue.length; i++) {
      if (queue[i].channelNumber?.toString() == normalized) {
        unawaited(_openIndex(i));
        return;
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Uyku zamanlayıcı
  // ---------------------------------------------------------------------------

  void _setSleepTimer(int minutes) {
    _sleepTicker?.cancel();
    _sleepTicker = null;
    if (minutes <= 0) {
      setState(() {
        _sleepDeadline = null;
        _sleepTotalMinutes = 0;
      });
      return;
    }
    setState(() {
      _sleepDeadline = DateTime.now().add(Duration(minutes: minutes));
      _sleepTotalMinutes = minutes;
    });
    _sleepTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      final deadline = _sleepDeadline;
      if (deadline == null || _disposed) return;
      if (!DateTime.now().isBefore(deadline)) {
        _sleepTicker?.cancel();
        _sleepTicker = null;
        setState(() {
          _sleepDeadline = null;
          _sleepTotalMinutes = 0;
        });
        _userPaused = true;
        unawaited(_service.pause());
        if (mounted) showHStreamSnack(context, _l10n.sleepTimerEnded);
        return;
      }
      if (mounted) setState(() {});
    });
  }

  int? get _sleepMinutesLeft {
    final deadline = _sleepDeadline;
    if (deadline == null) return null;
    final remaining = deadline.difference(DateTime.now());
    if (remaining.isNegative) return 0;
    return (remaining.inSeconds / 60).ceil();
  }

  // ---------------------------------------------------------------------------
  // PiP
  // ---------------------------------------------------------------------------

  Future<void> _enterPip() async {
    final ok = await HStreamNative.enterPip();
    if (!ok && mounted) {
      showHStreamSnack(context, _l10n.pipUnsupported);
    }
  }

  // ---------------------------------------------------------------------------
  // Kontrol görünürlüğü ve klavye
  // ---------------------------------------------------------------------------

  void _showControls({bool focusFirst = false}) {
    if (!mounted) return;
    setState(() => _controlsVisible = true);
    if (focusFirst) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _playPauseFocus.canRequestFocus) {
          _playPauseFocus.requestFocus();
        }
      });
    }
    _scheduleHide();
  }

  void _bumpControls() {
    if (!_controlsVisible) {
      _showControls();
    } else {
      _scheduleHide();
    }
  }

  void _hideControls({bool force = false}) {
    if (!mounted) return;
    if (!force && _overlayOpen) return;
    if (_rootFocus.hasFocus) {
      // Kök zaten odakta.
    } else {
      _rootFocus.requestFocus();
    }
    if (_controlsVisible) {
      setState(() => _controlsVisible = false);
    }
    _hideTimer?.cancel();
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    if (_overlayOpen) return;
    final playing =
        _snapshot.status == PlaybackStatus.playing ||
        _snapshot.status == PlaybackStatus.buffering ||
        _snapshot.status == PlaybackStatus.opening;
    if (!playing) return;
    _hideTimer = Timer(HStreamMotion.controlsAutoHide, () {
      if (!mounted || _disposed || _overlayOpen) return;
      if (_snapshot.status == PlaybackStatus.playing) _hideControls();
    });
  }

  void _onSurfaceTap() {
    if (_overlayOpen) return;
    if (_locked) {
      setState(() => _showUnlock = !_showUnlock);
      return;
    }
    if (_controlsVisible) {
      _hideControls();
    } else {
      _showControls();
    }
  }

  void _toggleLock() {
    final next = !_locked;
    setState(() {
      _locked = next;
      _showUnlock = false;
      _controlsVisible = !next;
    });
    if (next) {
      _hideTimer?.cancel();
    } else {
      _showControls();
    }
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    final key = event.logicalKey;
    final isDown = event is KeyDownEvent;
    final isRepeat = event is KeyRepeatEvent;
    if (!isDown && !isRepeat) return KeyEventResult.ignored;

    // Rakamlar: kanal numarası.
    final digit = _digitForKey(key);
    if (digit != null) {
      if (isDown) _onDigit(digit);
      return KeyEventResult.handled;
    }

    // Medya tuşları.
    if (key == LogicalKeyboardKey.mediaPlayPause ||
        key == LogicalKeyboardKey.mediaPlay ||
        key == LogicalKeyboardKey.mediaPause) {
      if (isDown) unawaited(_togglePlayPause());
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.mediaTrackNext) {
      if (isDown) _zapNext();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.mediaTrackPrevious) {
      if (isDown) _zapPrevious();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.mediaFastForward) {
      if (isDown) {
        _snapshot.isLive ? _zapNext() : _seekBy(const Duration(seconds: 10));
      }
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.mediaRewind) {
      if (isDown) {
        _snapshot.isLive
            ? _zapPrevious()
            : _seekBy(const Duration(seconds: -10));
      }
      return KeyEventResult.handled;
    }

    final isSelect =
        key == LogicalKeyboardKey.select ||
        key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter ||
        key == LogicalKeyboardKey.gameButtonA ||
        key == LogicalKeyboardKey.space;

    if (isSelect) {
      if (_overlayOpen) return KeyEventResult.ignored;
      if (_locked) {
        if (isDown) setState(() => _showUnlock = !_showUnlock);
        return KeyEventResult.handled;
      }
      if (_controlsVisible) {
        if (_rootFocus.hasPrimaryFocus) {
          // Kontroller açık ama hiçbir düğme odaklı değil: oynat/duraklat.
          if (isDown) unawaited(_togglePlayPause());
          return KeyEventResult.handled;
        }
        // Odaktaki kontrol düğmesi kendi eylemini çalıştırsın.
        _bumpControls();
        return KeyEventResult.ignored;
      }
      if (isRepeat) {
        // OK basılı tutulunca kontroller açılır ve ilk düğmeye odaklanılır.
        _showControls(focusFirst: true);
        return KeyEventResult.handled;
      }
      unawaited(_togglePlayPause());
      return KeyEventResult.handled;
    }

    final isArrow =
        key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.arrowUp ||
        key == LogicalKeyboardKey.arrowDown;
    if (isArrow) {
      if (_overlayOpen || _locked) return KeyEventResult.ignored;
      if (_controlsVisible) {
        _bumpControls();
        if (_rootFocus.hasPrimaryFocus && isDown) {
          // İlk oktu odaklanabilir bir denetime taşı.
          _playPauseFocus.requestFocus();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      }
      if (!isDown) return KeyEventResult.handled;
      final live = _snapshot.isLive;
      if (key == LogicalKeyboardKey.arrowLeft) {
        live ? _zapPrevious() : _seekBy(const Duration(seconds: -10));
      } else if (key == LogicalKeyboardKey.arrowRight) {
        live ? _zapNext() : _seekBy(const Duration(seconds: 10));
      } else if (key == LogicalKeyboardKey.arrowUp) {
        _zapPrevious();
      } else {
        _zapNext();
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.keyI) {
      if (isDown) setState(() => _statsVisible = !_statsVisible);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.keyM ||
        key == LogicalKeyboardKey.contextMenu ||
        key == LogicalKeyboardKey.info) {
      if (isDown && !_overlayOpen) _showControls(focusFirst: true);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  // ---------------------------------------------------------------------------
  // Sayfalar (bottom sheet)
  // ---------------------------------------------------------------------------

  Future<T?> _openSheet<T>(Widget Function(BuildContext sheetContext) builder) async {
    _overlayOpen = true;
    _hideTimer?.cancel();
    final isLandscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    final result = isLandscape
        ? await _showSideSheet<T>(builder)
        : await showModalBottomSheet<T>(
            context: context,
            isScrollControlled: true,
            constraints: const BoxConstraints(maxWidth: 560),
            barrierColor: hstreamBarrierColor(context),
            builder: (sheetContext) {
              final c = sheetContext.hstreamColors;
              return SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                  child: Material(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(
                      HStreamTokens.radiusSheet,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: builder(sheetContext),
                  ),
                ),
              );
            },
          );
    _overlayOpen = false;
    if (!mounted || _disposed) return result;
    _rootFocus.requestFocus();
    _scheduleHide();
    return result;
  }

  /// Yatay ekranda seçim sayfasını sağ kenarda dar bir panel olarak açar;
  /// ekranın yarısı kapanmaz.
  Future<T?> _showSideSheet<T>(
    Widget Function(BuildContext sheetContext) builder,
  ) {
    final duration = HStreamMotion.of(context, HStreamMotion.slow);
    return showGeneralDialog<T>(
      context: context,
      barrierDismissible: true,
      barrierLabel: _l10n.close,
      barrierColor: hstreamBarrierColor(context),
      transitionDuration: duration,
      pageBuilder: (dialogContext, _, _) {
        final c = dialogContext.hstreamColors;
        final width = (MediaQuery.sizeOf(dialogContext).width * 0.34)
            .clamp(280.0, 340.0)
            .toDouble();
        return SafeArea(
          child: Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: SizedBox(
                width: width,
                child: Material(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(HStreamTokens.radiusSheet),
                  clipBehavior: Clip.antiAlias,
                  child: builder(dialogContext),
                ),
              ),
            ),
          ),
        );
      },
      transitionBuilder: (_, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: HStreamMotion.curve,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position:
                Tween<Offset>(
                  begin: const Offset(0.08, 0),
                  end: Offset.zero,
                ).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  Future<void> _openAudioTracks() async {
    await _openSheet((sheetContext) => _buildAudioSheet(sheetContext));
  }

  Future<void> _openSubtitleTracks() async {
    await _openSheet((sheetContext) => _buildSubtitleSheet(sheetContext));
  }

  Future<void> _openAudioSubtitleTracks() async {
    await _openSheet((sheetContext) => _buildAudioSubtitleSheet(sheetContext));
  }

  Future<void> _openSpeedSheet() async {
    await _openSheet((sheetContext) => _buildSpeedSheet(sheetContext));
  }

  Future<void> _openAspectSheet() async {
    await _openSheet((sheetContext) => _buildAspectSheet(sheetContext));
  }

  Future<void> _openSleepSheet() async {
    await _openSheet((sheetContext) => _buildSleepSheet(sheetContext));
  }

  /// Oynatıcı ayarları sayfası; seçilen eylem sayfa kapandıktan sonra açılır.
  Future<void> _openPlayerSettings() async {
    final track = _snapshot.track;
    // "İzlendi" işaretinin doğru görünmesi için kaydı sayfa açılmadan oku.
    final entry = track == null || track.isLive
        ? null
        : await _repository.getHistoryEntry(_profileId, track.mediaId);
    if (!mounted || _disposed) return;
    final action = await _openSheet<String>(
      (sheetContext) => _buildPlayerSettingsSheet(sheetContext, entry),
    );
    if (!mounted || _disposed || action == null) return;
    switch (action) {
      case 'audio':
        await _openAudioTracks();
      case 'subtitles':
        await _openSubtitleTracks();
      case 'speed':
        await _openSpeedSheet();
      case 'aspect':
        await _openAspectSheet();
      case 'sleep':
        await _openSleepSheet();
      case 'stats':
        setState(() => _statsVisible = !_statsVisible);
      case 'watched':
        await _toggleWatched(entry);
      case 'pip':
        await _enterPip();
      case 'lock':
        _toggleLock();
      case 'rotate':
        final isLandscape =
            MediaQuery.orientationOf(context) == Orientation.landscape;
        await _toggleOrientation(isLandscape);
    }
  }

  // ---------------------------------------------------------------------------
  // Arayüz
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    _l10n = AppLocalizations.of(context);
    final c = context.hstreamColors;
    final snap = _snapshot;
    final showSurface = snap.track != null;
    final isLandscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    if (isLandscape != _lastLandscape) {
      _lastLandscape = isLandscape;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_disposed) return;
        unawaited(
          SystemChrome.setEnabledSystemUIMode(
            isLandscape
                ? SystemUiMode.immersiveSticky
                : SystemUiMode.edgeToEdge,
          ),
        );
      });
    }
    return PopScope(
      canPop: !_controlsVisible && !_overlayOpen && !_locked,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_overlayOpen) return;
        if (_locked) {
          if (_showUnlock) setState(() => _showUnlock = false);
          return;
        }
        if (_controlsVisible) _hideControls();
      },
      child: Scaffold(
        backgroundColor: c.playerBackground,
        body: Focus(
          focusNode: _rootFocus,
          autofocus: true,
          onKeyEvent: _onKey,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (isLandscape)
                _buildLandscape(c, snap)
              else
                _buildPortrait(c, snap),
              if (_digitBuffer.isNotEmpty) _buildDigitOsd(c, snap),
              if (_statsVisible && showSurface) _buildStatsPanel(c, snap),
            ],
          ),
        ),
      ),
    );
  }

  /// Oynatıcı kaplaması için koyu palet: seçili temanın vurgu rengini korur,
  /// metin ve yüzeyleri her temada okunur koyu tonlara sabitler.
  HStreamColors _chromeColors(HStreamColors c) => HStreamColors.dark.copyWith(
    accent: c.accent,
    onAccent: c.onAccent,
    live: c.live,
  );

  Widget _chrome(HStreamColors c, Widget child) {
    final palette = _chromeColors(c);
    final base = Theme.of(context);
    return Theme(
      data: base.copyWith(
        extensions: [palette],
        textTheme: base.textTheme.apply(
          bodyColor: palette.text,
          displayColor: palette.text,
        ),
      ),
      child: child,
    );
  }

  /// Kontrol katmanı: açılırken ve kapanırken aynı süreyle soluklaşır.
  /// Kapanma sırasında eski katman animasyon bitene kadar ağaçta kalır;
  /// `ExcludeFocus` sayesinde kumanda odağı gizli düğmelere düşmez.
  Widget _controlsLayer({required bool visible, required Widget child}) {
    return IgnorePointer(
      ignoring: !visible,
      child: ExcludeFocus(
        excluding: !visible,
        child: AnimatedSwitcher(
          duration: HStreamMotion.of(context, HStreamMotion.playerControlsFade),
          switchInCurve: HStreamMotion.curve,
          switchOutCurve: HStreamMotion.curve,
          transitionBuilder: (child, animation) =>
              FadeTransition(opacity: animation, child: child),
          child: visible
              ? KeyedSubtree(
                  key: const ValueKey('player-controls'),
                  child: child,
                )
              : const SizedBox.shrink(
                  key: ValueKey('player-controls-hidden'),
                ),
        ),
      ),
    );
  }

  void _popPlayer() {
    if (_overlayOpen) return;
    Navigator.of(context).pop();
  }

  // ---------------------------------------------------------------------------
  // Dikey düzen: başlık + 16:9 video + poster / başlık / işlemler / bölümler
  // ---------------------------------------------------------------------------

  Widget _buildPortrait(HStreamColors c, PlayerSnapshot snap) {
    final track = snap.track;
    final mediaId = track?.mediaId;
    final media = mediaId == null
        ? null
        : ref.watch(_playerMediaProvider(mediaId)).value;
    final entry = mediaId == null
        ? null
        : ref.watch(_playerHistoryProvider(mediaId)).value;
    return ColoredBox(
      color: c.background,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildPortraitVideoPane(c, snap),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildInfoHeader(c, snap, track, media, entry),
                  const SizedBox(height: 14),
                  _buildActionsRow(c, snap, track, entry, media),
                  const SizedBox(height: 18),
                  _buildDescriptionCard(c, media),
                  // Bölüm / sezon bölümü yalnızca dizilerde görünür; filmlerde
                  // bölüm listesi veya sezon seçici çizilmez.
                  if (track?.episodeNumber != null) ...[
                    const SizedBox(height: 20),
                    _buildEpisodeSection(c, snap),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPortraitVideoPane(HStreamColors c, PlayerSnapshot snap) {
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: ColoredBox(
        color: _chromeColors(c).playerBackground,
        child: ClipRect(
          child: _chrome(
            c,
            Stack(
              fit: StackFit.expand,
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _onSurfaceTap,
                  onVerticalDragStart: _onVideoDragStart,
                  onVerticalDragUpdate: _onVideoDragUpdate,
                  onVerticalDragEnd: _onVideoDragEnd,
                  child: _buildVideo(snap),
                ),
                if (snap.track != null) _buildStatusOverlay(snap),
                if (_osdVisible) _buildGestureOsd(),
                if (_locked)
                  if (_showUnlock)
                    SafeArea(
                      child: Align(
                        alignment: Alignment.bottomLeft,
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: _PlayerButton(
                            icon: Icons.lock_open,
                            tooltip: _l10n.unlockControls,
                            onTap: _toggleLock,
                          ),
                        ),
                      ),
                    )
                  else
                    const SizedBox.shrink()
                else
                  _controlsLayer(
                    visible: _controlsVisible,
                    child: _buildPortraitOverlay(_chromeColors(c), snap),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPortraitOverlay(HStreamColors c, PlayerSnapshot snap) {
    final isLive = snap.isLive;
    final canSeek = !isLive && snap.duration > Duration.zero;
    final isError = snap.status == PlaybackStatus.error;
    final isPlaying = snap.status == PlaybackStatus.playing;
    final canPrev = isLive ? snap.queueLength > 1 : snap.hasPrevious;
    final canNext = isLive ? snap.queueLength > 1 : snap.hasNext;
    final track = snap.track;
    // Katmanlar üç ayrı hizada durur: üst çubuk, tam merkez ve alt çubuk.
    // Ortadaki düğmeler yükleme halkasıyla aynı merkeze oturur.
    return Stack(
      fit: StackFit.expand,
      children: [
        Align(
          alignment: Alignment.topCenter,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 4, 8, 4),
              child: Row(
                children: [
                  _PlayerButton(
                    icon: Icons.chevron_left,
                    tooltip: _l10n.back,
                    size: 38,
                    iconSize: 20,
                    onTap: _popPlayer,
                  ),
                  const Spacer(),
                  if (isLive) ...[
                    HStreamLiveBadge(label: _l10n.liveBadge),
                    const SizedBox(width: 8),
                  ],
                  _PlayerButton(
                    icon: Icons.subtitles_outlined,
                    tooltip: _l10n.audioAndSubtitles,
                    size: 38,
                    iconSize: 20,
                    onTap: () => unawaited(_openAudioSubtitleTracks()),
                  ),
                  if (_pipSupported) ...[
                    const SizedBox(width: 4),
                    _PlayerButton(
                      icon: Icons.picture_in_picture_alt_outlined,
                      tooltip: _l10n.pip,
                      size: 38,
                      iconSize: 20,
                      onTap: () => unawaited(_enterPip()),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        Align(
          alignment: Alignment.center,
          child: _showCenterControls(snap)
              ? Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: _withGaps(
                        gap: 12,
                        [
                          if (canPrev)
                            _PlayerButton(
                              icon: Icons.skip_previous,
                              tooltip: isLive
                                  ? _l10n.prevChannel
                                  : _l10n.previousEpisode,
                              size: 40,
                              iconSize: 20,
                              onTap: _zapPrevious,
                            ),
                          if (canSeek)
                            _PlayerButton(
                              icon: Icons.replay_10,
                              tooltip: _l10n.seekBack,
                              size: 40,
                              iconSize: 20,
                              onTap: () =>
                                  _seekBy(const Duration(seconds: -10)),
                            ),
                          _PlayerButton(
                            focusNode: _playPauseFocus,
                            icon: isError
                                ? Icons.refresh
                                : (isPlaying
                                      ? Icons.pause
                                      : (snap.status ==
                                                PlaybackStatus.completed
                                            ? Icons.replay
                                            : Icons.play_arrow)),
                            tooltip: isError
                                ? _l10n.playerRetry
                                : _l10n.playPause,
                            filled: true,
                            large: true,
                            size: 54,
                            iconSize: 27,
                            onTap: () => unawaited(_togglePlayPause()),
                          ),
                          if (canSeek)
                            _PlayerButton(
                              icon: Icons.forward_10,
                              tooltip: _l10n.seekForward,
                              size: 40,
                              iconSize: 20,
                              onTap: () =>
                                  _seekBy(const Duration(seconds: 10)),
                            ),
                          if (canNext)
                            _PlayerButton(
                              icon: Icons.skip_next,
                              tooltip: isLive
                                  ? _l10n.nextChannel
                                  : _l10n.nextEpisode,
                              size: 40,
                              iconSize: 20,
                              onTap: _zapNext,
                            ),
                        ],
                      ),
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(HStreamTokens.radiusButton),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 2, 4, 2),
                child: SizedBox(
                  height: 38,
                  child: Row(
                    children: [
                      if (canSeek) ...[
                        _tabularText(
                          _formatDuration(snap.position),
                          color: c.text,
                        ),
                        const SizedBox(width: 4),
                        Expanded(child: _seekSlider(c, snap)),
                        const SizedBox(width: 4),
                        _tabularText(
                          _formatDuration(snap.duration),
                          color: c.muted,
                        ),
                      ] else if (isLive)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: _tabularText(
                              track?.channelNumber != null
                                  ? _l10n.channelNumberShort(
                                      track!.channelNumber!,
                                    )
                                  : (track?.title ?? ''),
                              color: c.text,
                              maxLines: 1,
                            ),
                          ),
                        ) else
                        const Spacer(),
                      const SizedBox(width: 4),
                      _PlayerButton(
                        icon: Icons.fullscreen,
                        tooltip: _l10n.fullscreen,
                        size: 34,
                        iconSize: 20,
                        onTap: () => unawaited(_toggleOrientation(false)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoHeader(
    HStreamColors c,
    PlayerSnapshot snap,
    PlaybackTrack? track,
    MediaItem? media,
    HistoryEntry? entry,
  ) {
    final text = Theme.of(context).textTheme;
    final l = _l10n;
    final isLive = snap.isLive;
    final title = (track?.title ?? media?.name ?? l.appTitle).trim();
    final logo = (track?.logo ?? media?.logo)?.trim();
    final hasLogo = logo != null && logo.isNotEmpty;
    final mediaYear = media?.year;
    final mediaRating = media?.rating;
    final mediaSeconds = media?.durationSeconds;
    // Film/dizide alt başlık yalnızca yıldan oluşuyorsa yıl ikinci kez
    // yazılmaz; yıl, puan ve süre tek satırlık tek rozette toplanır.
    final rawSubtitle = track?.subtitle?.trim();
    final subtitle =
        (!isLive && mediaYear != null && rawSubtitle == '$mediaYear')
        ? null
        : rawSubtitle;
    final metaParts = <String>[
      if (mediaYear != null) '$mediaYear',
      if (mediaRating != null && mediaRating > 0)
        '★ ${mediaRating.toStringAsFixed(1)}',
      if (mediaSeconds != null && mediaSeconds > 0)
        _formatDuration(Duration(seconds: mediaSeconds)),
    ];
    final tags = <Widget>[
      if (isLive) HStreamTag(l.typeLive, icon: Icons.sensors),
      if (metaParts.isNotEmpty) HStreamTag(metaParts.join('  ·  ')),
      if (!isLive && track?.episodeNumber != null)
        HStreamTag(
          track!.seasonNumber != null
              ? l.seasonEpisode(track.seasonNumber!, track.episodeNumber!)
              : l.episode(track.episodeNumber!),
          icon: Icons.video_library_outlined,
        ),
      if (entry?.completed ?? false)
        HStreamTag(l.watched, icon: Icons.check),
    ];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (hasLogo)
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: HStreamNetworkImage(
              url: logo,
              width: isLive ? 96 : 92,
              height: isLive ? 72 : 138,
              fit: isLive ? BoxFit.contain : BoxFit.cover,
              cacheWidth: 280,
              borderRadius: BorderRadius.circular(8),
              fallbackIcon: isLive
                  ? Icons.live_tv_outlined
                  : (media?.kind == MediaKind.series
                        ? Icons.video_library_outlined
                        : Icons.movie_outlined),
              fallbackIconSize: 28,
            ),
          ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: text.titleLarge?.copyWith(
                  color: c.text,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                ),
              ),
              if (subtitle != null && subtitle.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodyMedium?.copyWith(color: c.muted),
                ),
              ],
              if (tags.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(spacing: 6, runSpacing: 6, children: tags),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActionsRow(
    HStreamColors c,
    PlayerSnapshot snap,
    PlaybackTrack? track,
    HistoryEntry? entry,
    MediaItem? media,
  ) {
    if (track == null) return const SizedBox.shrink();
    final l = _l10n;
    final isLive = snap.isLive;
    final favorites = _profileId == 0
        ? const <int>{}
        : ref.watch(favoriteIdsStreamProvider(_profileId)).value ??
              const <int>{};
    final isFavorite = favorites.contains(track.mediaId);
    final downloadMedia =
        media != null &&
            (media.kind == MediaKind.movie ||
                media.kind == MediaKind.episode) &&
            _profileId != 0
        ? media
        : null;
    Download? download;
    if (downloadMedia != null) {
      final rows =
          ref.watch(downloadsProvider(_profileId)).value ??
          const <Download>[];
      for (final row in rows) {
        if (row.mediaId == track.mediaId) {
          download = row;
          break;
        }
      }
    }
    // Oynat düğmesi bu satırdan kaldırıldı; ilk sırada favori, en sonda PiP
    // durur.
    final primary = <Widget>[
      _PanelAction(
        icon: isFavorite ? Icons.favorite : Icons.favorite_border,
        label: isFavorite ? l.removeFavorite : l.addFavorite,
        selected: isFavorite,
        onTap: () => unawaited(
          _repository.toggleFavorite(_profileId, track.mediaId),
        ),
      ),
      if (downloadMedia != null)
        _buildDownloadAction(c, downloadMedia, track.mediaId, download),
      if (!isLive)
        _PanelAction(
          icon: Icons.speed,
          label: '${l.videoSpeed} · ${_speedLabel(snap.speed)}',
          onTap: () => unawaited(_openSpeedSheet()),
        ),
      _PanelAction(
        icon: Icons.tune,
        label: l.moreOptions,
        onTap: () => unawaited(_openPlayerSettings()),
      ),
      if (_pipSupported)
        _PanelAction(
          icon: Icons.picture_in_picture_alt_outlined,
          label: l.pip,
          onTap: () => unawaited(_enterPip()),
        ),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        children: [
          for (var i = 0; i < primary.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            primary[i],
          ],
        ],
      ),
    );
  }

  /// Bilgi panelindeki indirme düğmesi: başlat / ilerleme yüzdesi / sil.
  Widget _buildDownloadAction(
    HStreamColors c,
    MediaItem media,
    int mediaId,
    Download? row,
  ) {
    final l = _l10n;
    final service = ref.read(downloadServiceProvider);
    Future<void> start() async {
      await service.enqueue(profileId: _profileId, item: media);
      if (mounted) showHStreamSnack(context, l.downloadStarted);
    }

    switch (row?.status) {
      case DownloadStatus.completed:
        return _PanelAction(
          icon: Icons.download_done,
          label: l.downloaded,
          selected: true,
          onTap: () => unawaited(() async {
            await service.delete(_profileId, mediaId);
            if (mounted) showHStreamSnack(context, l.downloadDeleted);
          }()),
        );
      case DownloadStatus.downloading || DownloadStatus.queued:
        final percent = _downloadPercent(row!);
        return _PanelAction(
          icon: Icons.close,
          label: row.status == DownloadStatus.queued
              ? l.downloadQueued
              : l.downloading(percent),
          onTap: () => unawaited(service.cancel(_profileId, mediaId)),
        );
      case DownloadStatus.failed || DownloadStatus.cancelled:
        return _PanelAction(
          icon: Icons.refresh,
          label: l.downloadFailed,
          onTap: () => unawaited(start()),
        );
      case null:
        return _PanelAction(
          icon: Icons.download_outlined,
          label: l.download,
          onTap: () => unawaited(start()),
        );
    }
  }

  int _downloadPercent(Download row) {
    final total = row.totalBytes;
    if (total <= 0) return 0;
    return ((row.downloadedBytes / total) * 100).clamp(0, 100).round();
  }

  String _speedLabel(double speed) {
    if (speed == speed.roundToDouble()) return '${speed.toStringAsFixed(1)}x';
    return '${speed.toStringAsFixed(2)}x';
  }

  Widget _buildDescriptionCard(HStreamColors c, MediaItem? media) {
    final l = _l10n;
    final text = Theme.of(context).textTheme;
    final description = (media?.description ?? '').trim();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(HStreamTokens.radiusCard),
        border: Border.all(color: c.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.notes, size: 16, color: c.muted),
              const SizedBox(width: 8),
              Text(
                l.descriptionTitle,
                style: text.titleSmall?.copyWith(
                  color: c.text,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          HStreamExpandableText(
            text: description.isEmpty ? l.noDescription : description,
            style: text.bodyMedium?.copyWith(color: c.muted, height: 1.45),
            maxLines: 4,
            readMoreLabel: l.readMore,
            showLessLabel: l.showLess,
          ),
        ],
      ),
    );
  }

  Widget _buildEpisodeSection(HStreamColors c, PlayerSnapshot snap) {
    final queue = _service.queue;
    final episodes = <({int index, PlaybackTrack track})>[
      for (var i = 0; i < queue.length; i++)
        if (queue[i].episodeNumber != null) (index: i, track: queue[i]),
    ];
    if (episodes.isEmpty) return const SizedBox.shrink();
    final currentSeason = snap.track?.seasonNumber ?? 1;
    final seasons =
        {for (final e in episodes) e.track.seasonNumber ?? 1}.toList()..sort();
    final activeSeason = (_playerSeason != null &&
            seasons.contains(_playerSeason))
        ? _playerSeason!
        : (seasons.contains(currentSeason) ? currentSeason : seasons.first);
    final visible = episodes
        .where((e) => (e.track.seasonNumber ?? 1) == activeSeason)
        .toList();
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          _l10n.episodesInSeason,
          style: text.titleSmall?.copyWith(
            color: c.text,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (seasons.length > 1) ...[
          const SizedBox(height: 8),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: seasons.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final season = seasons[index];
                return HStreamChip(
                  label: _l10n.season(season),
                  selected: season == activeSeason,
                  onTap: () => setState(() => _playerSeason = season),
                );
              },
            ),
          ),
        ],
        const SizedBox(height: 8),
        for (final e in visible)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: HStreamFocusCard(
              onTap: e.index == snap.trackIndex
                  ? null
                  : () => unawaited(_openIndex(e.index)),
              selected: e.index == snap.trackIndex,
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              borderRadius: HStreamTokens.radiusCard,
              backgroundColor: e.index == snap.trackIndex
                  ? c.surfaceHigh
                  : c.surface,
              normalBorderColor: e.index == snap.trackIndex
                  ? c.accent
                  : c.border,
              focusedBorderColor: c.accent,
              semanticLabel: e.track.title,
              child: Row(
                children: [
                  Icon(
                    e.index == snap.trackIndex
                        ? Icons.graphic_eq
                        : Icons.play_circle_outline,
                    size: 18,
                    color: e.index == snap.trackIndex ? c.accent : c.muted,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      e.track.episodeNumber != null
                          ? '${e.track.episodeNumber}. ${e.track.title}'
                          : e.track.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyMedium?.copyWith(
                        color: c.text,
                        fontWeight: e.index == snap.trackIndex
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Yatay düzen: tam ekran video + kontrol katmanı
  // ---------------------------------------------------------------------------

  Widget _buildLandscape(HStreamColors c, PlayerSnapshot snap) {
    final chrome = _chromeColors(c);
    return _chrome(
      c,
      Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _onSurfaceTap,
            onVerticalDragStart: _onVideoDragStart,
            onVerticalDragUpdate: _onVideoDragUpdate,
            onVerticalDragEnd: _onVideoDragEnd,
            child: _buildVideo(snap),
          ),
          if (snap.track != null) _buildStatusOverlay(snap),
          if (_osdVisible) _buildGestureOsd(),
          if (_locked)
            if (_showUnlock)
              SafeArea(
                child: Align(
                  alignment: Alignment.bottomLeft,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: _PlayerButton(
                      icon: Icons.lock_open,
                      tooltip: _l10n.unlockControls,
                      onTap: _toggleLock,
                    ),
                  ),
                ),
              )
            else
              const SizedBox.shrink()
          else
            _controlsLayer(
              visible: _controlsVisible,
              child: _buildLandscapeControls(chrome, snap),
            ),
        ],
      ),
    );
  }

  Widget _buildLandscapeControls(HStreamColors c, PlayerSnapshot snap) {
    final l = _l10n;
    final track = snap.track;
    final text = Theme.of(context).textTheme;
    final isLive = snap.isLive;
    final isVod = !isLive;
    final canSeek = isVod && snap.duration > Duration.zero;
    final isError = snap.status == PlaybackStatus.error;
    final isPlaying = snap.status == PlaybackStatus.playing;
    final canPrev = isLive ? snap.queueLength > 1 : snap.hasPrevious;
    final canNext = isLive ? snap.queueLength > 1 : snap.hasNext;
    final sleepLeft = _sleepMinutesLeft;
    final title = track?.title ?? l.appTitle;
    final subtitle = track?.subtitle?.trim();
    // Kalite, tıklanabilir bir düğme değil başlığın altındaki sakin bir
    // bilgi satırıdır; istatistikler oynatıcı ayarları sayfasındadır.
    final metaParts = <String>[
      if (subtitle != null && subtitle.isNotEmpty) subtitle,
      if (snap.videoHeight != null && snap.videoHeight! > 0)
        _qualityLabel(snap),
    ];
    final metaLine = metaParts.join(' · ');
    final isEpisode = track?.episodeNumber != null;
    final nextLabel = isLive || !isEpisode ? l.nextChannel : l.nextEpisode;
    final prevLabel = isLive || !isEpisode
        ? l.prevChannel
        : l.previousEpisode;
    final playIcon = isError
        ? Icons.refresh
        : (isPlaying
              ? Icons.pause
              : (snap.status == PlaybackStatus.completed
                    ? Icons.replay
                    : Icons.play_arrow));
    return Column(
      children: [
        ColoredBox(
          color: Colors.transparent,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
              child: Row(
                children: [
                  _PlayerButton(
                    icon: Icons.chevron_left,
                    tooltip: l.back,
                    size: 38,
                    iconSize: 20,
                    onTap: _popPlayer,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            if (isLive) ...[
                              HStreamLiveBadge(label: l.liveBadge),
                              const SizedBox(width: 8),
                            ],
                            Flexible(
                              child: Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.titleMedium?.copyWith(
                                  color: c.text,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (metaLine.isNotEmpty)
                          Text(
                            metaLine,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.bodySmall?.copyWith(color: c.muted),
                          ),
                      ],
                    ),
                  ),
                  if (sleepLeft != null) ...[
                    const SizedBox(width: 8),
                    _sleepChip(c, sleepLeft),
                  ],
                  LayoutBuilder(
                    builder: (context, constraints) {
                      // Dar yatay ekranlarda başlık ve düğmeler taşmasın.
                      final compact = constraints.maxWidth < 560;
                      if (compact) {
                        return Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(width: 4),
                            _PlayerButton(
                              icon: Icons.subtitles_outlined,
                              tooltip: l.audioAndSubtitles,
                              size: 38,
                              iconSize: 20,
                              onTap: () =>
                                  unawaited(_openAudioSubtitleTracks()),
                            ),
                            if (isVod) ...[
                              const SizedBox(width: 6),
                              _PlayerButton(
                                icon: Icons.speed,
                                tooltip:
                                    '${l.videoSpeed} · ${_speedLabel(snap.speed)}',
                                size: 38,
                                iconSize: 20,
                                onTap: () => unawaited(_openSpeedSheet()),
                              ),
                            ],
                            const SizedBox(width: 6),
                            _PlayerButton(
                              icon: Icons.tune,
                              tooltip: l.playerSettings,
                              size: 38,
                              iconSize: 20,
                              onTap: () => unawaited(_openPlayerSettings()),
                            ),
                          ],
                        );
                      }
                      return Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(width: 4),
                          _PlayerPill(
                            icon: Icons.subtitles_outlined,
                            label: l.audioAndSubtitles,
                            tooltip: l.audioAndSubtitles,
                            onTap: () => unawaited(_openAudioSubtitleTracks()),
                          ),
                          if (isVod) ...[
                            const SizedBox(width: 8),
                            _PlayerPill(
                              icon: Icons.speed,
                              label: _speedLabel(snap.speed),
                              tooltip:
                                  '${l.videoSpeed} · ${_speedLabel(snap.speed)}',
                              onTap: () => unawaited(_openSpeedSheet()),
                            ),
                          ],
                          const SizedBox(width: 8),
                          _PlayerButton(
                            icon: Icons.tune,
                            tooltip: l.playerSettings,
                            size: 38,
                            iconSize: 20,
                            onTap: () => unawaited(_openPlayerSettings()),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: _showCenterControls(snap)
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: _withGaps(
                          gap: 14,
                          [
                            if (canPrev)
                              _PlayerButton(
                                icon: Icons.skip_previous,
                                tooltip: prevLabel,
                                size: 44,
                                iconSize: 22,
                                onTap: _zapPrevious,
                              ),
                            if (canSeek)
                              _PlayerButton(
                                icon: Icons.replay_10,
                                tooltip: l.seekBack,
                                size: 44,
                                iconSize: 22,
                                onTap: () =>
                                    _seekBy(const Duration(seconds: -10)),
                              ),
                            _PlayerButton(
                              focusNode: _playPauseFocus,
                              icon: playIcon,
                              tooltip: isError ? l.playerRetry : l.playPause,
                              filled: true,
                              large: true,
                              size: 64,
                              iconSize: 31,
                              onTap: () => unawaited(_togglePlayPause()),
                            ),
                            if (canSeek)
                              _PlayerButton(
                                icon: Icons.forward_10,
                                tooltip: l.seekForward,
                                size: 44,
                                iconSize: 22,
                                onTap: () =>
                                    _seekBy(const Duration(seconds: 10)),
                              ),
                            if (canNext)
                              _PlayerButton(
                                icon: Icons.skip_next,
                                tooltip: nextLabel,
                                size: 44,
                                iconSize: 22,
                                onTap: _zapNext,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
        ColoredBox(
          color: Colors.transparent,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 4, 10, 6),
              child: Row(
                children: [
                  _PlayerButton(
                    icon: Icons.lock_outline,
                    tooltip: l.lockControls,
                    size: 38,
                    iconSize: 20,
                    onTap: _toggleLock,
                  ),
                  const SizedBox(width: 8),
                  if (canSeek) ...[
                    _tabularText(
                      _formatDuration(snap.position),
                      color: c.text,
                      size: 12,
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: _seekSlider(c, snap)),
                    const SizedBox(width: 8),
                    _tabularText(
                      _formatDuration(snap.duration),
                      color: c.muted,
                      size: 12,
                    ),
                  ] else if (isLive)
                    Expanded(
                      child: _tabularText(
                        track?.channelNumber != null
                            ? '${l.channelNumberShort(track!.channelNumber!)} · $title'
                            : title,
                        color: c.muted,
                        maxLines: 1,
                      ),
                    ) else
                    const Spacer(),
                  if (canNext) ...[
                    const SizedBox(width: 8),
                    _PlayerPill(
                      icon: Icons.skip_next,
                      label: nextLabel,
                      tooltip: nextLabel,
                      onTap: _zapNext,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _sleepChip(HStreamColors c, int sleepLeft) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.bedtime_outlined, size: 14, color: c.muted),
          const SizedBox(width: 6),
          _tabularText(
            _l10n.sleepTimerChip(sleepLeft.clamp(0, 999)),
            color: c.text,
          ),
        ],
      ),
    );
  }

  /// Çözünürlük etiketi: bilinen yüksekliğe göre 4K / 1080p / 720p vb.
  String _qualityLabel(PlayerSnapshot snap) {
    final h = snap.videoHeight;
    if (h == null || h <= 0) return _l10n.qualityLabel;
    if (h >= 2000) return '4K';
    if (h >= 1000) return '1080p';
    if (h >= 700) return '720p';
    if (h >= 500) return '576p';
    return '${h}p';
  }

  /// Düğmelerin arasına küçük boşluklar koyar.
  List<Widget> _withGaps(List<Widget> items, {double gap = 6}) => [
    for (var i = 0; i < items.length; i++) ...[
      if (i > 0) SizedBox(width: gap),
      items[i],
    ],
  ];

  /// Oynatıcı içindeki sayısal değerler için monospace olmayan, tablo
  /// hizalamalı metin stili.
  Widget _tabularText(
    String value, {
    required Color color,
    double size = 11,
    int? maxLines,
  }) {
    return Text(
      value,
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
        color: color,
        fontSize: size,
        fontWeight: FontWeight.w500,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }

  Widget _seekSlider(HStreamColors c, PlayerSnapshot snap) {
    final maxMs = snap.duration.inMilliseconds
        .toDouble()
        .clamp(1, double.infinity)
        .toDouble();
    final value = snap.position.inMilliseconds
        .clamp(0, snap.duration.inMilliseconds)
        .toDouble();
    return ExcludeFocus(
      child: SliderTheme(
        data: SliderThemeData(
          trackHeight: 4,
          activeTrackColor: c.accent,
          inactiveTrackColor: c.text.withValues(alpha: 0.28),
          thumbColor: c.text,
          overlayShape: const RoundSliderOverlayShape(overlayRadius: 0),
          thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6.5),
          trackShape: const RoundedRectSliderTrackShape(),
          disabledActiveTrackColor: c.disabled,
          disabledInactiveTrackColor: c.track,
        ),
        child: Slider(
          value: value,
          max: maxMs,
          onChanged: (newValue) {
            unawaited(
              _service.seek(Duration(milliseconds: newValue.round())),
            );
            _bumpControls();
          },
        ),
      ),
    );
  }

  Widget _buildVideo(PlayerSnapshot snap) {
    final fit = _aspectMode == AspectMode.cover
        ? BoxFit.cover
        : BoxFit.contain;
    final surface = _service.buildVideoSurface(fit: fit);
    if (_aspectMode == AspectMode.ratio16x9 ||
        _aspectMode == AspectMode.ratio4x3) {
      final ratio = _aspectMode == AspectMode.ratio16x9 ? 16 / 9 : 4 / 3;
      return Center(child: AspectRatio(aspectRatio: ratio, child: surface));
    }
    return surface;
  }

  /// Ortadaki oynat/atla düğmeleri yükleme veya hata sırasında gizlenir.
  bool _showCenterControls(PlayerSnapshot snap) {
    if (snap.status == PlaybackStatus.error) return false;
    if (snap.reconnecting) return false;
    if (snap.status == PlaybackStatus.opening && !snap.firstFrameReady) {
      return false;
    }
    if (snap.status == PlaybackStatus.buffering) return false;
    return true;
  }

  Widget _buildStatusOverlay(PlayerSnapshot snap) {
    final c = context.hstreamColors;
    final Widget? child;
    if (snap.status == PlaybackStatus.error) {
      child = _buildErrorPanel(c);
    } else if (snap.reconnecting) {
      child = _buildBusyPanel(
        _l10n.playerReconnecting(
          snap.reconnectAttempt,
          snap.maxReconnectAttempts,
        ),
      );
    } else if (snap.status == PlaybackStatus.opening &&
        !snap.firstFrameReady) {
      child = _buildBusyPanel(_l10n.playerLoading);
    } else if (snap.status == PlaybackStatus.buffering && snap.firstFrameReady) {
      child = _buildBusyPanel(_l10n.playerBuffering);
    } else {
      child = null;
    }
    if (child == null) return const SizedBox.shrink();
    return Center(child: child);
  }

  Widget _buildBusyPanel(String label) {
    // Kutu ve arka plan yok; ince halka her oynatıcı boyunda aynı ölçüde ve
    // aynı merkezde durur.
    final palette = _chromeColors(context.hstreamColors);
    return Semantics(
      label: label,
      liveRegion: true,
      child: SizedBox(
        width: 40,
        height: 40,
        child: CircularProgressIndicator(
          strokeWidth: 3,
          color: palette.accent,
          backgroundColor: palette.track,
        ),
      ),
    );
  }

  /// Hata uyarısı: arka plansız, düz ve küçük ekrana sığacak biçimde
  /// ölçeklenir (16:9 video alanına da sığar).
  Widget _buildErrorPanel(HStreamColors c) {
    final text = Theme.of(context).textTheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final available = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 320.0;
        final width = (available - 32).clamp(160.0, 320.0).toDouble();
        return Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: width,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.error_outline, color: c.text, size: 22),
                  const SizedBox(height: 6),
                  Text(
                    _l10n.playerErrorTitle,
                    textAlign: TextAlign.center,
                    style: text.titleMedium?.copyWith(
                      color: c.text,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _l10n.playerErrorMessage,
                    textAlign: TextAlign.center,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall?.copyWith(
                      color: c.muted,
                      fontSize: 11.5,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 8),
                  HStreamFocusCard(
                    onTap: () => unawaited(_retry()),
                    liftOnFocus: false,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    borderRadius: HStreamTokens.radiusButton,
                    backgroundColor: c.playerSurface.withValues(alpha: 0.68),
                    focusedBackgroundColor: c.surfaceHigh,
                    normalBorderColor: Colors.transparent,
                    focusedBorderColor: c.accent,
                    semanticLabel: _l10n.playerRetry,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.refresh, size: 17, color: c.accent),
                        const SizedBox(width: 6),
                        Text(
                          _l10n.playerRetry,
                          style: text.labelLarge?.copyWith(
                            color: c.accent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDigitOsd(HStreamColors c, PlayerSnapshot snap) {
    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.only(top: 24),
          child: Text(
            _digitBuffer,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              color: c.text,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatsPanel(HStreamColors c, PlayerSnapshot snap) {
    String value(String? v) => (v == null || v.isEmpty) ? '—' : v;
    final resolution = (snap.videoWidth != null && snap.videoHeight != null)
        ? '${snap.videoWidth}x${snap.videoHeight}'
        : null;
    final rows = <(String, String)>[
      if (snap.track?.channelNumber != null)
        (_l10n.statsChannel, '${snap.track!.channelNumber}'),
      (_l10n.statsResolution, value(resolution)),
      (_l10n.statsVideoCodec, value(snap.videoCodec)),
      (_l10n.statsAudioCodec, value(snap.audioCodec)),
      (
        _l10n.statsFps,
        snap.fps == null ? '—' : snap.fps!.toStringAsFixed(1),
      ),
      (
        _l10n.statsBitrate,
        snap.videoBitrateKbps == null
            ? '—'
            : '${snap.videoBitrateKbps} kbps',
      ),
      (
        _l10n.statsBuffer,
        '${(snap.buffer.inMilliseconds / 1000.0).toStringAsFixed(1)} s',
      ),
      (_l10n.statsDroppedFrames, value(snap.droppedFrames?.toString())),
      (
        _l10n.statsDecoder,
        snap.hardwareDecode ? _l10n.statsHwdec : _l10n.statsSwdec,
      ),
      (_l10n.videoSpeed, '${snap.speed.toStringAsFixed(2)}x'),
    ];
    return SafeArea(
      child: Align(
        alignment: Alignment.topRight,
        child: Padding(
          padding: const EdgeInsets.only(top: 64, right: 16),
          child: Container(
            width: 230,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: c.playerSurface,
              borderRadius: BorderRadius.circular(HStreamTokens.radiusCard),
              border: Border.all(color: c.border, width: 1),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _l10n.stats,
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(color: c.text),
                ),
                const SizedBox(height: 8),
                for (final (label, val) in rows)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(
                              context,
                            ).textTheme.bodySmall?.copyWith(color: c.muted),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: _tabularText(
                            val,
                            color: c.text,
                            maxLines: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Seçim sayfaları
  // ---------------------------------------------------------------------------

  Widget _sheetHeader(BuildContext sheetContext, String title) {
    final c = sheetContext.hstreamColors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: Theme.of(
                sheetContext,
              ).textTheme.titleLarge?.copyWith(color: c.text),
            ),
          ),
          HStreamIconButton(
            icon: Icons.close,
            tooltip: _l10n.close,
            onPressed: () => Navigator.of(sheetContext).pop(),
          ),
        ],
      ),
    );
  }

  Widget _sheetOptions(
    BuildContext sheetContext, {
    required List<({String label, String? subtitle, bool selected, VoidCallback onTap})> options,
    double? maxHeight,
  }) {
    final isLandscape =
        MediaQuery.orientationOf(sheetContext) == Orientation.landscape;
    final height = maxHeight ?? (isLandscape ? double.infinity : 360.0);
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: height),
      child: ListView.separated(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
        itemCount: options.length,
        separatorBuilder: (_, _) => const SizedBox(height: 6),
        itemBuilder: (itemContext, index) =>
            _sheetOptionCard(itemContext, options[index]),
      ),
    );
  }

  Widget _sheetOptionCard(
    BuildContext itemContext,
    ({String label, String? subtitle, bool selected, VoidCallback onTap})
    option,
  ) {
    final c = itemContext.hstreamColors;
    return HStreamFocusCard(
      onTap: option.onTap,
      autofocus: option.selected,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      focusedBorderColor: c.accent,
      normalBorderColor: option.selected ? c.accent : c.border,
      backgroundColor: option.selected ? c.surfaceHigh : c.surface,
      focusedBackgroundColor: option.selected
          ? Color.alphaBlend(c.accent.withValues(alpha: 0.12), c.surfaceHigh)
          : c.surfaceHigh,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  option.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    itemContext,
                  ).textTheme.bodyLarge?.copyWith(color: c.text),
                ),
                if (option.subtitle != null &&
                    option.subtitle!.isNotEmpty)
                  Text(
                    option.subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(
                      itemContext,
                    ).textTheme.bodySmall?.copyWith(color: c.muted),
                  ),
              ],
            ),
          ),
          if (option.selected)
            Icon(Icons.check, size: 18, color: c.accent),
        ],
      ),
    );
  }

  Widget _sheetSectionLabel(BuildContext context, String label) {
    final c = context.hstreamColors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: c.muted,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  bool _isTurkish(BuildContext context) =>
      Localizations.localeOf(context).languageCode == 'tr';

  /// Parça seçeneğini tam dil adıyla (ör. "Almanca", "İngilizce") üretir.
  ({String label, String? subtitle, bool selected, VoidCallback onTap})
  _trackOption({
    required BuildContext sheetContext,
    required PlayerTrackInfo track,
    required bool selected,
    required String fallback,
    required VoidCallback onSelect,
  }) {
    final info = trackDisplayInfo(
      track,
      turkish: _isTurkish(sheetContext),
      fallback: fallback,
    );
    return (
      label: info.label,
      subtitle: info.subtitle,
      selected: selected,
      onTap: () {
        Navigator.of(sheetContext).pop();
        onSelect();
      },
    );
  }

  List<({String label, String? subtitle, bool selected, VoidCallback onTap})>
  _audioOptions(BuildContext sheetContext) {
    final snap = _snapshot;
    final turkish = _isTurkish(sheetContext);
    return [
      (
        label: _l10n.audioAuto,
        subtitle: _l10n.audioAutoDesc(
          turkish ? _l10n.languageTurkish : _l10n.languageEnglish,
        ),
        selected: snap.selectedAudioTrackId == 'auto',
        onTap: () {
          Navigator.of(sheetContext).pop();
          unawaited(_service.selectAudioTrack('auto'));
        },
      ),
      for (final track in snap.audioTracks)
        _trackOption(
          sheetContext: sheetContext,
          track: track,
          selected: snap.selectedAudioTrackId == track.id,
          fallback: _l10n.audioTrack,
          onSelect: () => unawaited(_service.selectAudioTrack(track.id)),
        ),
    ];
  }

  List<({String label, String? subtitle, bool selected, VoidCallback onTap})>
  _subtitleOptions(BuildContext sheetContext) {
    final snap = _snapshot;
    // Altyazı varsayılan olarak kapalıdır; "otomatik" seçeneği yoktur.
    return [
      (
        label: _l10n.subtitlesOff,
        subtitle: null,
        selected: snap.selectedSubtitleTrackId == 'no',
        onTap: () {
          Navigator.of(sheetContext).pop();
          unawaited(_service.selectSubtitleTrack('no'));
        },
      ),
      for (final track in snap.subtitleTracks)
        _trackOption(
          sheetContext: sheetContext,
          track: track,
          selected: snap.selectedSubtitleTrackId == track.id,
          fallback: _l10n.subtitleTrack,
          onSelect: () => unawaited(_service.selectSubtitleTrack(track.id)),
        ),
    ];
  }

  /// Dizi bölümlerinde ses/altyazı seçiminin dizi için hatırlanacağını bildirir.
  Widget _tracksHint(BuildContext sheetContext) {
    if (_snapshot.track?.seriesKey == null) return const SizedBox.shrink();
    final c = sheetContext.hstreamColors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, size: 15, color: c.muted),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              _l10n.playerTracksHint,
              style: Theme.of(
                sheetContext,
              ).textTheme.bodySmall?.copyWith(color: c.muted),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAudioSheet(BuildContext sheetContext) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _sheetHeader(sheetContext, _l10n.audioTrack),
        _tracksHint(sheetContext),
        Flexible(
          child: _sheetOptions(sheetContext, options: _audioOptions(sheetContext)),
        ),
      ],
    );
  }

  Widget _buildSubtitleSheet(BuildContext sheetContext) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _sheetHeader(sheetContext, _l10n.subtitleTrack),
        _tracksHint(sheetContext),
        Flexible(
          child: _sheetOptions(sheetContext, options: _subtitleOptions(sheetContext)),
        ),
      ],
    );
  }

  /// Ses ve altyazı seçimlerini tek sayfada toplar.
  Widget _buildAudioSubtitleSheet(BuildContext sheetContext) {
    final audio = _audioOptions(sheetContext);
    final subtitles = _subtitleOptions(sheetContext);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _sheetHeader(sheetContext, _l10n.audioAndSubtitles),
        _tracksHint(sheetContext),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
            children: [
              _sheetSectionLabel(sheetContext, _l10n.audioTrack),
              for (final option in audio)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: _sheetOptionCard(sheetContext, option),
                ),
              const SizedBox(height: 10),
              _sheetSectionLabel(sheetContext, _l10n.subtitleTrack),
              for (final option in subtitles)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: _sheetOptionCard(sheetContext, option),
                ),
            ],
          ),
        ),
      ],
    );
  }

  /// Yatay oynatıcıdaki dişli düğmesinin açtığı oynatıcı ayarları.
  Widget _buildPlayerSettingsSheet(
    BuildContext sheetContext,
    HistoryEntry? entry,
  ) {
    final snap = _snapshot;
    final sleepLeft = _sleepMinutesLeft;
    final isLandscape =
        MediaQuery.orientationOf(sheetContext) == Orientation.landscape;
    final watched = snap.track == null || snap.isLive
        ? false
        : (entry?.completed ?? false);
    final options =
        <({String label, String? subtitle, bool selected, VoidCallback onTap})>[
          (
            label: _l10n.audioTrack,
            subtitle: null,
            selected: false,
            onTap: () => Navigator.of(sheetContext).pop('audio'),
          ),
          (
            label: _l10n.subtitleTrack,
            subtitle: null,
            selected: false,
            onTap: () => Navigator.of(sheetContext).pop('subtitles'),
          ),
          if (!snap.isLive) ...[
            (
              label: _l10n.watched,
              subtitle: null,
              selected: watched,
              onTap: () => Navigator.of(sheetContext).pop('watched'),
            ),
            (
              label: _l10n.videoSpeed,
              subtitle: _speedLabel(snap.speed),
              selected: false,
              onTap: () => Navigator.of(sheetContext).pop('speed'),
            ),
          ],
          (
            label: _l10n.aspectRatio,
            subtitle: _aspectLabel(_aspectMode),
            selected: false,
            onTap: () => Navigator.of(sheetContext).pop('aspect'),
          ),
          (
            label: _l10n.sleepTimer,
            subtitle: sleepLeft != null
                ? _l10n.sleepTimerChip(sleepLeft.clamp(0, 999))
                : _l10n.sleepTimerOff,
            selected: _sleepDeadline != null,
            onTap: () => Navigator.of(sheetContext).pop('sleep'),
          ),
          (
            label: _l10n.stats,
            subtitle: null,
            selected: _statsVisible,
            onTap: () => Navigator.of(sheetContext).pop('stats'),
          ),
          (
            label: _l10n.lockControls,
            subtitle: null,
            selected: _locked,
            onTap: () => Navigator.of(sheetContext).pop('lock'),
          ),
          if (_pipSupported)
            (
              label: _l10n.pip,
              subtitle: null,
              selected: false,
              onTap: () => Navigator.of(sheetContext).pop('pip'),
            ),
          (
            label: isLandscape ? _l10n.exitFullscreen : _l10n.fullscreen,
            subtitle: null,
            selected: false,
            onTap: () => Navigator.of(sheetContext).pop('rotate'),
          ),
        ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _sheetHeader(sheetContext, _l10n.playerSettings),
        Flexible(child: _sheetOptions(sheetContext, options: options)),
      ],
    );
  }

  Widget _buildSpeedSheet(BuildContext sheetContext) {
    final current = _snapshot.speed;
    final options = <({String label, String? subtitle, bool selected, VoidCallback onTap})>[
      for (final percent in _speedOptions)
        (
          label: _speedLabel(percent / 100),
          subtitle: null,
          selected: (current * 100 - percent).abs() < 1,
          onTap: () {
            Navigator.of(sheetContext).pop();
            unawaited(_service.setSpeed(percent / 100));
          },
        ),
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _sheetHeader(sheetContext, _l10n.videoSpeed),
        Flexible(child: _sheetOptions(sheetContext, options: options)),
      ],
    );
  }

  String _aspectLabel(AspectMode mode) => switch (mode) {
    AspectMode.contain => _l10n.aspectContain,
    AspectMode.cover => _l10n.aspectCover,
    AspectMode.ratio16x9 => _l10n.aspect16x9,
    AspectMode.ratio4x3 => _l10n.aspect4x3,
  };

  Widget _buildAspectSheet(BuildContext sheetContext) {
    final options = <({String label, String? subtitle, bool selected, VoidCallback onTap})>[
      for (final mode in AspectMode.values)
        (
          label: _aspectLabel(mode),
          subtitle: null,
          selected: _aspectMode == mode,
          onTap: () {
            Navigator.of(sheetContext).pop();
            setState(() => _aspectMode = mode);
          },
        ),
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _sheetHeader(sheetContext, _l10n.aspectRatio),
        Flexible(child: _sheetOptions(sheetContext, options: options)),
      ],
    );
  }

  Widget _buildSleepSheet(BuildContext sheetContext) {
    final activeMinutes = _sleepTotalMinutes;
    final options = <({String label, String? subtitle, bool selected, VoidCallback onTap})>[
      (
        label: _l10n.sleepTimerOff,
        subtitle: null,
        selected: _sleepDeadline == null,
        onTap: () {
          Navigator.of(sheetContext).pop();
          _setSleepTimer(0);
        },
      ),
      for (final minutes in _sleepOptions)
        (
          label: _l10n.sleepTimerMinutes(minutes),
          subtitle: null,
          selected: _sleepDeadline != null && activeMinutes == minutes,
          onTap: () {
            Navigator.of(sheetContext).pop();
            _setSleepTimer(minutes);
            if (mounted) {
              showHStreamSnack(context, _l10n.sleepTimerSet(minutes));
            }
          },
        ),
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _sheetHeader(sheetContext, _l10n.sleepTimer),
        Flexible(child: _sheetOptions(sheetContext, options: options)),
      ],
    );
  }
}

/// Oynatıcıdaki dairesel, odaklanabilir denetim düğmesi.
///
/// Tüm düğmeler videonun üzerinde okunaklı kalsın diye yarı saydam koyu bir
/// disk taşır. Ana düğme (oynat/duraklat) mor bir dolgu yerine aynı yarı
/// saydam yüzeyi kullanır; vurgu rengi yalnızca ince çerçevesinde kalır.
/// Odakta disk biraz koyulaşır ve kenarlık belirginleşir.
class _PlayerButton extends StatelessWidget {
  const _PlayerButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.focusNode,
    this.filled = false,
    this.large = false,
    this.size,
    this.iconSize,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final FocusNode? focusNode;
  final bool filled;
  final bool large;

  /// Düğme çapı ve simge boyu; verilmezse [large] kullanılır.
  final double? size;
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    final dimension = size ?? (large ? 56.0 : 42.0);
    final background = c.playerSurface.withValues(
      alpha: filled ? 0.54 : 0.44,
    );
    return Tooltip(
      message: tooltip,
      child: HStreamFocusCard(
        onTap: onTap,
        focusNode: focusNode,
        liftOnFocus: false,
        padding: EdgeInsets.zero,
        borderRadius: dimension / 2,
        backgroundColor: background,
        focusedBackgroundColor: c.playerSurface.withValues(
          alpha: filled ? 0.84 : 0.78,
        ),
        normalBorderColor: filled
            ? c.accent.withValues(alpha: 0.72)
            : c.text.withValues(alpha: 0.12),
        focusedBorderColor: filled ? c.text : c.accent,
        semanticLabel: tooltip,
        child: SizedBox(
          width: dimension,
          height: dimension,
          child: Center(
            child: Icon(
              icon,
              size: iconSize ?? (large ? 30 : 20),
              color: c.text,
            ),
          ),
        ),
      ),
    );
  }
}

/// Bilgi panelindeki etiketli işlem düğmesi.
class _PanelAction extends StatelessWidget {
  const _PanelAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    final highlighted = selected;
    final foreground = highlighted ? c.onAccent : c.text;
    return HStreamFocusCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      borderRadius: HStreamTokens.radiusButton,
      backgroundColor: highlighted ? c.accent : c.surfaceHigh,
      normalBorderColor: highlighted ? c.accent : c.border,
      focusedBorderColor: c.accent,
      semanticLabel: label,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 17, color: foreground),
          const SizedBox(width: 7),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 220),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: foreground,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Yatay oynatıcıdaki etiketli düğme (Ses ve Altyazı, 1.0x...).
class _PlayerPill extends StatelessWidget {
  const _PlayerPill({
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.hstreamColors;
    final foreground = c.text;
    return Tooltip(
      message: tooltip,
      child: HStreamFocusCard(
        onTap: onTap,
        liftOnFocus: false,
        padding: EdgeInsets.zero,
        borderRadius: HStreamTokens.radiusButton,
        backgroundColor: c.playerSurface.withValues(alpha: 0.68),
        focusedBackgroundColor: c.surfaceHigh.withValues(alpha: 0.95),
        normalBorderColor: Colors.transparent,
        focusedBorderColor: c.accent,
        semanticLabel: tooltip,
        child: SizedBox(
          height: 40,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 18, color: foreground),
                const SizedBox(width: 6),
                Flexible(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 120),
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: foreground,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _formatDuration(Duration value) {
  final total = value.inSeconds < 0 ? 0 : value.inSeconds;
  final h = total ~/ 3600;
  final m = (total % 3600) ~/ 60;
  final s = total % 60;
  String two(int v) => v.toString().padLeft(2, '0');
  if (h > 0) return '$h:${two(m)}:${two(s)}';
  return '${two(m)}:${two(s)}';
}
