import 'dart:io';

import 'package:flutter/services.dart';

/// Uygulama genelinde hafif dokunsal geri bildirim.
///
/// Ayarlardan kapatılabilir; kapalıyken hiçbir titreşim gönderilmez.
class HStreamHaptics {
  HStreamHaptics._();

  /// Titreşim açık mı? [HStreamApp] ayar değiştikçe günceller.
  static bool enabled = true;

  static bool get _supported => Platform.isAndroid || Platform.isIOS;

  /// Düğmeye / karta dokununca hissedilir hafif tık.
  static void tap() {
    if (!enabled || !_supported) return;
    HapticFeedback.lightImpact();
  }

  /// Onay, tema değişimi gibi daha belirgin geri bildirim.
  static void medium() {
    if (!enabled || !_supported) return;
    HapticFeedback.mediumImpact();
  }
}
