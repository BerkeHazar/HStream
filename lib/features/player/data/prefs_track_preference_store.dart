import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/track_preferences.dart';

/// [TrackPreferenceStore] uygulaması: tercihleri SharedPreferences içinde
/// `hs.trackPref.<anahtar>` olarak JSON biçiminde saklar.
class PrefsTrackPreferenceStore implements TrackPreferenceStore {
  PrefsTrackPreferenceStore(this._prefs);

  final SharedPreferences _prefs;

  static const String _prefix = 'hs.trackPref.';

  String _storageKey(String key) =>
      '$_prefix${Uri.encodeComponent(key.trim())}';

  @override
  Future<TrackPreference?> load(String key) async {
    final raw = _prefs.getString(_storageKey(key));
    if (raw == null || raw.isEmpty) return null;
    try {
      return TrackPreference.fromJson(jsonDecode(raw));
    } catch (_) {
      // Bozuk kayıt varsayılan davranışa düşer.
      return null;
    }
  }

  @override
  Future<void> save(String key, TrackPreference preference) async {
    final storageKey = _storageKey(key);
    if (preference.audio == null && preference.subtitle == null) {
      await _prefs.remove(storageKey);
      return;
    }
    await _prefs.setString(storageKey, jsonEncode(preference.toJson()));
  }
}
