import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Gizli bilgiler (Xtream kullanıcı adı/şifresi, ebeveyn PIN özeti) için
/// soyut depolama. Testlerde [InMemorySecretStore] kullanılır.
abstract interface class SecretStore {
  Future<void> write(String key, String value);
  Future<String?> read(String key);
  Future<void> delete(String key);
}

/// Android Keystore destekli platform güvenli deposu.
class SecureSecretStore implements SecretStore {
  SecureSecretStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// Bellek içi sahte depo (birim / widget testleri için).
class InMemorySecretStore implements SecretStore {
  final Map<String, String> _values = {};

  @override
  Future<void> write(String key, String value) async {
    _values[key] = value;
  }

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> delete(String key) async {
    _values.remove(key);
  }

  Map<String, String> snapshot() => Map.unmodifiable(_values);
}
