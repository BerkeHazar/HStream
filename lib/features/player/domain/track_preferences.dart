import 'package:flutter/foundation.dart';

import 'player_service.dart';
import 'track_language.dart';

String? _trimOrNull(String? value) {
  final trimmed = value?.trim();
  return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
}

/// Bir ses/altyazı parçasını yeni bölümlerde yeniden tanımak için kullanılan
/// açıklayıcı imza. Parça kimlikleri (mpv `1`, `2`...) dosyadan dosyaya
/// değişebildiği için dil, başlık ve kodek saklanır.
@immutable
class TrackSignature {
  const TrackSignature({this.language, this.title, this.codec});

  factory TrackSignature.fromTrack(PlayerTrackInfo track) => TrackSignature(
    language: _trimOrNull(track.language),
    title: _trimOrNull(track.title),
    codec: _trimOrNull(track.codec),
  );

  static TrackSignature? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final signature = TrackSignature(
      language: _trimOrNull(raw['language'] as String?),
      title: _trimOrNull(raw['title'] as String?),
      codec: _trimOrNull(raw['codec'] as String?),
    );
    return signature.isEmpty ? null : signature;
  }

  final String? language;
  final String? title;
  final String? codec;

  bool get isEmpty => language == null && title == null && codec == null;

  Map<String, Object?> toJson() => {
    if (language != null) 'language': language,
    if (title != null) 'title': title,
    if (codec != null) 'codec': codec,
  };

  /// Aday parçanın bu imzaya uyup uymadığı.
  ///
  /// Öncelik sırası: normalize edilmiş dil kodu → birebir başlık → başlıktaki
  /// dil adı → (yalnızca dil/başlık yoksa) kodek.
  bool matches(PlayerTrackInfo track) {
    if (track.id == 'no' || track.id == 'auto') return false;
    final sigLang = canonicalLanguageCode(language);
    final trackLang = canonicalLanguageCode(track.language);
    if (sigLang != null && trackLang != null) {
      return sigLang == trackLang;
    }
    final sigTitle = title?.trim().toLowerCase();
    final trackTitle = track.title?.trim().toLowerCase();
    if (sigTitle != null && sigTitle.isNotEmpty) {
      if (trackTitle != null && trackTitle.isNotEmpty) {
        if (sigTitle == trackTitle) return true;
        final sigTitleLang = canonicalLanguageCode(sigTitle);
        final trackTitleLang = canonicalLanguageCode(trackTitle);
        return sigLang == null &&
            sigTitleLang != null &&
            sigTitleLang == trackTitleLang;
      }
      // Başlık yoksa dil kodu eşleşmesi yukarıda yakalandı; buradan sonrası
      // yalnızca kodek karşılaştırmasına izin vermez (yanlış dili seçmemek).
      return false;
    }
    if (sigLang != null) return false;
    final sigCodec = codec?.trim().toLowerCase();
    final trackCodec = track.codec?.trim().toLowerCase();
    return sigCodec != null &&
        sigCodec.isNotEmpty &&
        trackCodec != null &&
        trackCodec.isNotEmpty &&
        sigCodec == trackCodec;
  }

  /// Birden fazla aday varsa en iyi eşleşmeyi seçmek için puan.
  int score(PlayerTrackInfo track) {
    var value = 0;
    final sigLang = canonicalLanguageCode(language);
    final trackLang = canonicalLanguageCode(track.language);
    if (sigLang != null && trackLang == sigLang) value += 4;
    final sigTitle = title?.trim().toLowerCase();
    final trackTitle = track.title?.trim().toLowerCase();
    if (sigTitle != null && trackTitle == sigTitle) value += 2;
    final sigCodec = codec?.trim().toLowerCase();
    final trackCodec = track.codec?.trim().toLowerCase();
    if (sigCodec != null && trackCodec == sigCodec) value += 1;
    return value;
  }

  @override
  bool operator ==(Object other) =>
      other is TrackSignature &&
      other.language == language &&
      other.title == title &&
      other.codec == codec;

  @override
  int get hashCode => Object.hash(language, title, codec);
}

const Object _unset = Object();

/// Bir dizi için hatırlanan ses/altyazı tercihi.
///
/// `audio == null` → uygulama diline göre otomatik ses.
/// `subtitle == null` → altyazı kapalı.
@immutable
class TrackPreference {
  const TrackPreference({this.audio, this.subtitle});

  static TrackPreference? fromJson(Object? raw) {
    if (raw is! Map) return null;
    return TrackPreference(
      audio: TrackSignature.fromJson(raw['audio']),
      subtitle: TrackSignature.fromJson(raw['subtitle']),
    );
  }

  final TrackSignature? audio;
  final TrackSignature? subtitle;

  TrackPreference copyWith({
    Object? audio = _unset,
    Object? subtitle = _unset,
  }) {
    return TrackPreference(
      audio: identical(audio, _unset) ? this.audio : audio as TrackSignature?,
      subtitle: identical(subtitle, _unset)
          ? this.subtitle
          : subtitle as TrackSignature?,
    );
  }

  Map<String, Object?> toJson() => {
    if (audio != null) 'audio': audio!.toJson(),
    if (subtitle != null) 'subtitle': subtitle!.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      other is TrackPreference &&
      other.audio == audio &&
      other.subtitle == subtitle;

  @override
  int get hashCode => Object.hash(audio, subtitle);
}

/// [TrackSignature] ile eşleşen en iyi parçayı döner.
PlayerTrackInfo? bestTrackMatch(
  List<PlayerTrackInfo> tracks,
  TrackSignature? signature,
) {
  if (signature == null || tracks.isEmpty) return null;
  PlayerTrackInfo? best;
  var bestScore = -1;
  for (final track in tracks) {
    if (!signature.matches(track)) continue;
    final score = signature.score(track);
    if (score > bestScore) {
      best = track;
      bestScore = score;
    }
  }
  return best;
}

/// Dizi bazlı parça tercihlerinin kalıcı deposu.
abstract interface class TrackPreferenceStore {
  Future<TrackPreference?> load(String key);
  Future<void> save(String key, TrackPreference preference);
}
