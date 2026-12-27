import 'dart:io';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter_displaymode/flutter_displaymode.dart';
import 'package:media_kit/media_kit.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/database/app_database.dart';
import 'app_preferences.dart';

/// Açılış sonucunda uygulamanın ihtiyaç duyduğu hazır nesneler.
class BootstrapResult {
  const BootstrapResult({
    required this.sharedPreferences,
    required this.preferences,
    required this.database,
    required this.documentsDir,
    required this.supportDir,
    required this.legacyFilesRemoved,
  });

  final SharedPreferences sharedPreferences;
  final AppPreferences preferences;
  final AppDatabase database;

  /// Kullanıcı belgeleri (yerel M3U kopyaları buraya yazılır).
  final Directory documentsDir;

  /// Uygulama destek klasörü (yeni veritabanı burada tutulur).
  final Directory supportDir;

  /// Temizlenen eski sürüm veritabanı dosyası sayısı.
  final int legacyFilesRemoved;
}

/// Eski sürüm veritabanı dosyalarının adı ve yan dosyaları.
bool isLegacyDatabaseFile(String fileName) =>
    fileName == 'db_rust.sqlite' || fileName.startsWith('db_rust.sqlite-');

/// Yeni veritabanı dosyasının adı (eski `db_rust.sqlite` ile karışmaz).
const String newDatabaseFileName = 'hstream.sqlite';

/// Varsayılan profil adını cihaz diline göre seçer.
///
/// [localeCode] boşsa sistem dili kullanılır; Türkçe dışındaki diller için
/// İngilizce ad üretilir.
String defaultProfileNameFor(String localeCode, {String? systemLanguage}) {
  final lang = localeCode.isNotEmpty ? localeCode : (systemLanguage ?? 'en');
  return lang == 'tr' ? 'Profil 1' : 'Profile 1';
}

/// Eski sürümden kalan veritabanı dosyalarını ve `hstream_*` tercihlerini
/// temizler. Yeni veritabanı sağlıklı açıldıktan sonra çağrılmalıdır; işlem
/// bir kez yapılır ve `hs.legacyCleanupDone` ile işaretlenir.
///
/// Eski veritabanı asla okunmaz veya taşınmaz.
Future<int> runLegacyCleanup({
  required AppPreferences preferences,
  required List<Directory> directories,
}) async {
  if (preferences.legacyCleanupDone) return 0;
  var removed = 0;
  for (final dir in directories) {
    removed += await _deleteLegacyDatabasesIn(dir, depth: 0);
  }
  await preferences.removeLegacyPreferenceKeys();
  await preferences.markLegacyCleanupDone();
  return removed;
}

Future<int> _deleteLegacyDatabasesIn(Directory dir, {required int depth}) async {
  if (depth > 3) return 0;
  var removed = 0;
  try {
    if (!await dir.exists()) return 0;
    await for (final entity in dir.list(followLinks: false)) {
      final name = p.basename(entity.path);
      if (entity is File && isLegacyDatabaseFile(name)) {
        try {
          await entity.delete();
          removed++;
        } on FileSystemException {
          // Dosya kullanımda ya da erişilemezse yoksay.
        }
      } else if (entity is Directory && depth < 3) {
        // Yaygın alt klasörler ve olası eski veri klasörleri.
        if (name == 'databases' ||
            name == 'hstream' ||
            name == 'app_flutter' ||
            name == 'files' ||
            depth < 2) {
          removed += await _deleteLegacyDatabasesIn(
            entity,
            depth: depth + 1,
          );
        }
      }
    }
  } on FileSystemException {
    // Klasör listelenemezse yoksay.
  }
  return removed;
}

/// En az bir profil olduğundan emin olur ve geçerli aktif profili döner.
Future<int> ensureDefaultProfile({
  required AppDatabase database,
  required AppPreferences preferences,
  required String defaultName,
}) async {
  final profiles = await database.profileDao.getAll();
  final int id;
  if (profiles.isEmpty) {
    id = await database.profileDao.create(defaultName);
  } else {
    id = profiles.first.id;
  }
  final current = preferences.activeProfileId;
  if (current == null || !profiles.any((profile) => profile.id == current)) {
    await preferences.setActiveProfileId(id);
    return id;
  }
  return current;
}

Future<AppDatabase> _openHealthyDatabase(File file) async {
  Future<AppDatabase> attempt() async {
    final db = AppDatabase.open(file);
    final rows = await db.customSelect('PRAGMA integrity_check').get();
    final value = rows.isEmpty
        ? ''
        : rows.first.data.values.first?.toString().toLowerCase() ?? '';
    if (value != 'ok') {
      await db.close();
      throw StateError('Veritabanı bütünlük denetimi başarısız: $value');
    }
    return db;
  }

  Future<void> deleteSides() async {
    for (final suffix in const ['', '-wal', '-shm', '-journal']) {
      final side = File('${file.path}$suffix');
      if (await side.exists()) {
        try {
          await side.delete();
        } on FileSystemException {
          // Silinemeyen yan dosya yoksayılır.
        }
      }
    }
  }

  try {
    return await attempt();
  } catch (_) {
    // Yeni veritabanı bozuksa (ör. yarım kalmış ilk açılış) silip yeniden dene.
    await deleteSides();
    try {
      return await attempt();
    } catch (_) {
      // Disk hâlâ açılamıyorsa uygulama kapanmasın: bellekte geçici
      // veritabanıyla aç, sonraki açılışta yeniden denenir.
      await deleteSides();
      return AppDatabase.memory();
    }
  }
}

/// Uygulama çekirdeğini başlatır: tercihler, sağlıklı yeni veritabanı,
/// varsayılan profil, eski sürüm temizliği, oynatma motoru ve 120 Hz isteği.
Future<BootstrapResult> bootstrapCore() async {
  final prefs = await SharedPreferences.getInstance();
  final appPrefs = AppPreferences(prefs);

  final supportDir = await getApplicationSupportDirectory();
  final documentsDir = await getApplicationDocumentsDirectory();
  if (!await supportDir.exists()) {
    await supportDir.create(recursive: true);
  }

  final dbFile = File(p.join(supportDir.path, newDatabaseFileName));
  final db = await _openHealthyDatabase(dbFile);

  final systemLanguage = PlatformDispatcher.instance.locale.languageCode;
  final profileId = await ensureDefaultProfile(
    database: db,
    preferences: appPrefs,
    defaultName: defaultProfileNameFor(
      appPrefs.localeCode,
      systemLanguage: systemLanguage,
    ),
  );
  if (appPrefs.activeProfileId != profileId) {
    await appPrefs.setActiveProfileId(profileId);
  }

  // Yeni veritabanı sağlıklı: eski sürüm kalıntılarını temizle.
  var removed = 0;
  try {
    removed = await runLegacyCleanup(
      preferences: appPrefs,
      directories: [documentsDir, supportDir],
    );
  } catch (_) {
    // Temizlik başarısız olsa da uygulama açılmaya devam eder.
  }

  // Kaynak ekleme sırasında uygulama kapatıldıysa yarım kalan kayıt silinir;
  // aksi hâlde ana sayfa boş açılır ve kurulum sihirbazı atlanır.
  try {
    await db.sourceDao.deleteIncomplete();
  } catch (_) {
    // Temizlik başarısız olsa da açılış devam eder.
  }

  // Daha önce kaynak eklenmişse ilk kurulum sihirbazı atlanır.
  if (!appPrefs.onboardingDone) {
    final sourceCount = await db.sourceDao.count();
    if (sourceCount > 0) {
      await appPrefs.markOnboardingDone();
    }
  }

  try {
    MediaKit.ensureInitialized();
  } catch (_) {
    // Oynatma motoru ilk oynatmada yeniden denenir.
  }
  try {
    await FlutterDisplayMode.setHighRefreshRate();
  } catch (_) {
    // 120 Hz desteklenmeyen cihazlarda yoksay.
  }

  return BootstrapResult(
    sharedPreferences: prefs,
    preferences: appPrefs,
    database: db,
    documentsDir: documentsDir,
    supportDir: supportDir,
    legacyFilesRemoved: removed,
  );
}
