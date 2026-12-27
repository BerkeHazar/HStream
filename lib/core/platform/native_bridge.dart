import 'dart:io';

import 'package:flutter/services.dart';

/// APK kurulum denemesinin sonucu.
enum InstallOutcome {
  /// Sistem yükleyicisi açıldı.
  started,

  /// Kullanıcının "bilinmeyen kaynaklardan yükleme" iznini vermesi gerekiyor.
  permissionRequired,

  /// İndirilen dosyanın imzası mevcut uygulamayla uyuşmadı.
  verifyFailed,

  /// Dosya bulunamadı ya da geçersiz.
  invalidFile,

  /// Yükleyici başlatılamadı.
  error,
}

/// Android tarafındaki yerel köprüler (PiP, güncelleme kurulumu).
///
/// Tüm çağrılar platform kanalı yoksa (ör. test / masaüstü) güvenli biçimde
/// varsayılan değere düşer; böylece arayüz her ortamda çalışır.
class HStreamNative {
  HStreamNative._();

  static const MethodChannel _deviceChannel = MethodChannel('hstream/device');
  static const MethodChannel _pipChannel = MethodChannel('hstream/pip');
  static const EventChannel _pipEvents = EventChannel('hstream/pipEvents');
  static const MethodChannel _updaterChannel = MethodChannel('hstream/updater');
  static const MethodChannel _notificationChannel = MethodChannel(
    'hstream/notifications',
  );

  /// İndirme bildirimleri için bildirim izni ister.
  ///
  /// Android 13+ kullanıcı izni gerektirir; izin verilmişse veya eski
  /// sürümlerde doğrudan `true` döner.
  static Future<bool> requestNotificationPermission() async {
    if (!Platform.isAndroid) return false;
    try {
      final result = await _notificationChannel.invokeMethod<bool>(
        'requestPermission',
      );
      return result ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Devam eden indirme için ilerleme bildirimi gösterir.
  ///
  /// [percent] 0-100 arasıdır; `-1` toplam boyut bilinmediğinde belirsiz
  /// ilerleme çubuğu gösterir.
  static Future<void> showDownloadProgress({
    required int id,
    required String title,
    required int percent,
  }) async {
    if (!Platform.isAndroid) return;
    try {
      await _notificationChannel.invokeMethod<void>('notifyProgress', {
        'id': id,
        'title': title,
        'percent': percent,
      });
    } on PlatformException {
      // Bildirim gösterilemezse indirme devam eder.
    } on MissingPluginException {
      // Test ortamı.
    }
  }

  /// Tamamlanan indirme için bildirim gösterir.
  static Future<void> showDownloadComplete({
    required int id,
    required String title,
  }) async {
    if (!Platform.isAndroid) return;
    try {
      await _notificationChannel.invokeMethod<void>('notifyComplete', {
        'id': id,
        'title': title,
      });
    } on PlatformException {
      // Bildirim gösterilemezse indirme tamamlanmış sayılır.
    } on MissingPluginException {
      // Test ortamı.
    }
  }

  /// İndirmenin aktif bildirimini kaldırır.
  static Future<void> cancelDownloadNotification(int id) async {
    if (!Platform.isAndroid) return;
    try {
      await _notificationChannel.invokeMethod<void>('cancel', {'id': id});
    } on PlatformException {
      // Yok say.
    } on MissingPluginException {
      // Test ortamı.
    }
  }

  /// Arka planda indirmelerin sürmesi için Android ön plan hizmetini başlatır.
  static Future<void> startDownloadsForeground() async {
    if (!Platform.isAndroid) return;
    try {
      await _notificationChannel.invokeMethod<void>('startForeground');
    } on PlatformException {
      // Hizmet başlatılamazsa indirme uygulama açıkken sürer.
    } on MissingPluginException {
      // Test ortamı.
    }
  }

  /// Aktif indirme kalmadığında ön plan hizmetini durdurur.
  static Future<void> stopDownloadsForeground() async {
    if (!Platform.isAndroid) return;
    try {
      await _notificationChannel.invokeMethod<void>('stopForeground');
    } on PlatformException {
      // Yok say.
    } on MissingPluginException {
      // Test ortamı.
    }
  }

  /// Oynatıcı penceresinin parlaklığı (0..1). `null` sistem parlaklığına döner.
  static Future<void> setBrightness(double? value) async {
    if (!Platform.isAndroid) return;
    try {
      await _deviceChannel.invokeMethod<void>('setBrightness', {
        'value': value?.clamp(0.0, 1.0),
      });
    } on PlatformException {
      // Parlaklık değiştirilemezse oynatma etkilenmez.
    } on MissingPluginException {
      // Test ortamı.
    }
  }

  /// Sistem medya sesi (0..1). Oynatıcıdaki ses jesti uygulamanın kendi
  /// sesini değil, sistemin medya sesini değiştirir.
  static Future<void> setSystemVolume(double value) async {
    if (!Platform.isAndroid) return;
    try {
      await _deviceChannel.invokeMethod<void>('setVolume', {
        'value': value.clamp(0.0, 1.0),
      });
    } on PlatformException {
      // Sistem sesi değiştirilemezse oynatma etkilenmez.
    } on MissingPluginException {
      // Test ortamı.
    }
  }

  /// Sistemin güncel medya sesi (0..1); okunamazsa `null`.
  static Future<double?> getSystemVolume() async {
    if (!Platform.isAndroid) return null;
    try {
      return await _deviceChannel.invokeMethod<double>('getVolume');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// Sistemin güncel parlaklığı (0..1); okunamazsa `null`.
  static Future<double?> getBrightness() async {
    if (!Platform.isAndroid) return null;
    try {
      return await _deviceChannel.invokeMethod<double>('getBrightness');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// Resim içinde resim (PiP) platform tarafından destekleniyor mu?
  static Future<bool> isPipSupported() async {
    if (!Platform.isAndroid) return false;
    try {
      final result = await _pipChannel.invokeMethod<bool>('isSupported');
      return result ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Uygulamayı PiP moduna alır. Başarılıysa `true` döner.
  static Future<bool> enterPip({double aspectRatio = 16 / 9}) async {
    if (!Platform.isAndroid) return false;
    try {
      final result = await _pipChannel.invokeMethod<bool>('enterPip', {
        'aspectRatio': aspectRatio,
      });
      return result ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Oynatıcı açıkken ana ekrana geçişte otomatik PiP'yi etkinleştirir/devre
  /// dışı bırakır.
  static Future<void> setAutoEnterPip({
    required bool enabled,
    double aspectRatio = 16 / 9,
  }) async {
    if (!Platform.isAndroid) return;
    try {
      await _pipChannel.invokeMethod<void>('setAutoEnter', {
        'enabled': enabled,
        'aspectRatio': aspectRatio,
      });
    } on PlatformException {
      // Desteklenmeyen sürümlerde yoksay.
    } on MissingPluginException {
      // Test ortamı.
    }
  }

  /// PiP durumu değiştiğinde platformdan gelen bildirimler.
  static Stream<bool> get pipChanges {
    if (!Platform.isAndroid) return const Stream<bool>.empty();
    return _pipEvents
        .receiveBroadcastStream()
        .map((event) => event == true)
        .handleError((Object _) {});
  }

  /// "Bilinmeyen kaynaklardan yükleme" izni verilmiş mi?
  static Future<bool> canInstallPackages() async {
    if (!Platform.isAndroid) return false;
    try {
      final result = await _updaterChannel.invokeMethod<bool>('canInstall');
      return result ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// İzin ayarları ekranını açar.
  static Future<void> openInstallSettings() async {
    if (!Platform.isAndroid) return;
    try {
      await _updaterChannel.invokeMethod<void>('openInstallSettings');
    } on PlatformException {
      // Ayarlar açılamazsa kullanıcı elle deneyebilir.
    } on MissingPluginException {
      // Test ortamı.
    }
  }

  /// APK'yı mevcut uygulamanın imzasıyla doğrulayıp yükleyiciyi açar.
  ///
  /// [expectedSha256] verilmişse dosyanın özeti de karşılaştırılır.
  static Future<InstallOutcome> installApk({
    required String path,
    String? expectedSha256,
  }) async {
    if (!Platform.isAndroid) return InstallOutcome.error;
    try {
      final result = await _updaterChannel.invokeMapMethod<String, Object?>(
        'verifyAndInstall',
        {'path': path, 'sha256': expectedSha256},
      );
      final status = result?['status'] as String?;
      return switch (status) {
        'started' => InstallOutcome.started,
        'permissionRequired' => InstallOutcome.permissionRequired,
        'verifyFailed' => InstallOutcome.verifyFailed,
        'invalidFile' => InstallOutcome.invalidFile,
        _ => InstallOutcome.error,
      };
    } on PlatformException {
      return InstallOutcome.error;
    } on MissingPluginException {
      return InstallOutcome.error;
    }
  }
}
