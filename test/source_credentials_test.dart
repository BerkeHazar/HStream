import 'package:flutter_test/flutter_test.dart';
import 'package:hstream/core/storage/secret_store.dart';
import 'package:hstream/features/sources/data/source_credentials.dart';

void main() {
  late InMemorySecretStore secrets;
  late SourceCredentialsStore store;

  setUp(() {
    secrets = InMemorySecretStore();
    store = SourceCredentialsStore(secrets);
  });

  test('kaydedilen giriş bilgisi geri okunur', () async {
    await store.save(
      7,
      const SourceCredentials(username: 'kullanici', password: 'sifre'),
    );
    final read = await store.read(7);
    expect(read?.username, 'kullanici');
    expect(read?.password, 'sifre');
  });

  test('bozuk veya beklenmeyen türde kayıt null döner', () async {
    const values = [
      'bozuk {',
      'null',
      '[]',
      '"metin"',
      '42',
      '{"username": 1, "password": "x"}',
      '{"username": "x"}',
      '{"username": "x", "password": null}',
      '{"username": "", "password": "x"}',
    ];
    for (final raw in values) {
      await secrets.write(SourceCredentialsStore.keyFor(7), raw);
      expect(await store.read(7), isNull, reason: raw);
    }
  });
}
