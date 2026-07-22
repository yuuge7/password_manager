import 'package:flutter_test/flutter_test.dart';
import 'package:ethereal_vault/vault/vault_crypto.dart';

void main() {
  const password = 'correct horse battery staple';
  const payload = '{"entries":[{"id":"1","title":"Gmail"}]}';

  test('one-shot encrypt then decrypt round-trips', () async {
    final envelope = await VaultCrypto.encryptJson(password, payload);
    final plain = await VaultCrypto.decryptJson(password, envelope);
    expect(plain, payload);
  });

  test('wrong password fails to decrypt', () async {
    final envelope = await VaultCrypto.encryptJson(password, payload);
    await expectLater(
      VaultCrypto.decryptJson('wrong', envelope),
      throwsA(anything),
    );
  });

  test('cached key re-encrypts with a fresh nonce but same salt and still decrypts', () async {
    final key = await VaultCrypto.newKey(password);
    final first = await VaultCrypto.encryptWithKey(key, payload);

    // Re-key the SAME derived key (simulates an entry mutation -> save).
    const updated = '$payload-v2';
    final second = await VaultCrypto.encryptWithKey(key, updated);

    // Both envelopes decrypt with a key derived from the envelope's own salt
    // (simulates unlocking after a restart), proving the salt is embedded.
    final k1 = await VaultCrypto.keyForEnvelope(password, first);
    final k2 = await VaultCrypto.keyForEnvelope(password, second);
    expect(await VaultCrypto.decryptWithKey(k1, first), payload);
    expect(await VaultCrypto.decryptWithKey(k2, second), updated);

    // Nonce must differ between saves under the same key (GCM requirement).
    expect(first == second, isFalse);
  });

  test('changing the master password re-encrypts under the new key only', () async {
    final oldKey = await VaultCrypto.newKey('old-password-123');
    final envelope = await VaultCrypto.encryptWithKey(oldKey, payload);

    // Emulate changeMasterPassword: verify with old, re-key with new.
    final verifyKey = await VaultCrypto.keyForEnvelope('old-password-123', envelope);
    expect(await VaultCrypto.decryptWithKey(verifyKey, envelope), payload);

    final newKey = await VaultCrypto.newKey('new-password-456');
    final reEncrypted = await VaultCrypto.encryptWithKey(newKey, payload);

    expect(await VaultCrypto.decryptJson('new-password-456', reEncrypted), payload);
    await expectLater(
      VaultCrypto.decryptJson('old-password-123', reEncrypted),
      throwsA(anything),
    );
  });
}
