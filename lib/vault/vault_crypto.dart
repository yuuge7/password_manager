import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

/// A PBKDF2-derived AES key bound to the salt/iterations it was derived with.
///
/// Deriving the key is deliberately expensive (120k PBKDF2 iterations), so it
/// is done once at unlock/creation and reused for every subsequent save via
/// [VaultCrypto.encryptWithKey]. The salt is kept stable across saves; only the
/// AES-GCM nonce changes per encryption (which is all GCM requires).
class VaultKey {
  const VaultKey(this.secretKey, this.salt, this.iterations);

  final SecretKey secretKey;
  final List<int> salt;
  final int iterations;
}

/// PBKDF2 + AES-256-GCM vault envelope (cross-platform, no native SQLCipher).
class VaultCrypto {
  VaultCrypto._();

  static const _pbkdf2Iterations = 120000;
  static final _aes = AesGcm.with256bits();

  static Future<VaultKey> _derive(
    String password,
    List<int> salt,
    int iterations,
  ) async {
    final pbkdf2 = Pbkdf2.hmacSha256(iterations: iterations, bits: 256);
    final key = await pbkdf2.deriveKeyFromPassword(
      password: password,
      nonce: salt,
    );
    return VaultKey(key, salt, iterations);
  }

  /// Derive a brand-new key with a fresh random salt (vault creation / password
  /// change).
  static Future<VaultKey> newKey(String password) async {
    final salt = List<int>.generate(16, (_) => Random.secure().nextInt(256));
    return _derive(password, salt, _pbkdf2Iterations);
  }

  /// Derive the key matching an existing envelope's salt/iterations (unlock).
  /// Does not verify the password; call [decryptWithKey] to verify.
  static Future<VaultKey> keyForEnvelope(
    String password,
    String envelopeJson,
  ) async {
    final map = jsonDecode(envelopeJson) as Map<String, dynamic>;
    final v = map['v'] as int?;
    if (v != 1) {
      throw FormatException('Unsupported vault version: $v');
    }
    final salt = base64Decode(map['salt'] as String);
    final iterations = map['iterations'] as int? ?? _pbkdf2Iterations;
    return _derive(password, salt, iterations);
  }

  /// Encrypt UTF-8 JSON payload with an already-derived [key]. Cheap: no PBKDF2.
  static Future<String> encryptWithKey(VaultKey key, String plaintextUtf8) async {
    final plain = utf8.encode(plaintextUtf8);
    final box = await _aes.encrypt(plain, secretKey: key.secretKey);
    final env = <String, dynamic>{
      'v': 1,
      'kdf': 'pbkdf2-hmac-sha256',
      'iterations': key.iterations,
      'salt': base64Encode(key.salt),
      'alg': 'aes-256-gcm',
      'nonce': base64Encode(box.nonce),
      'ciphertext': base64Encode(box.cipherText),
      'mac': base64Encode(box.mac.bytes),
    };
    return const JsonEncoder.withIndent('  ').convert(env);
  }

  /// Decrypt an envelope with an already-derived [key]. Throws on a MAC mismatch
  /// (wrong password) or corrupted data.
  static Future<String> decryptWithKey(VaultKey key, String envelopeJson) async {
    final map = jsonDecode(envelopeJson) as Map<String, dynamic>;
    final nonce = base64Decode(map['nonce'] as String);
    final cipherText = base64Decode(map['ciphertext'] as String);
    final mac = Mac(base64Decode(map['mac'] as String));
    final box = SecretBox(cipherText, nonce: nonce, mac: mac);
    final clear = await _aes.decrypt(box, secretKey: key.secretKey);
    return utf8.decode(clear);
  }

  /// One-shot encrypt from a password (fresh salt). Used for standalone exports.
  static Future<String> encryptJson(String password, String plaintextUtf8) async {
    final key = await newKey(password);
    return encryptWithKey(key, plaintextUtf8);
  }

  /// One-shot decrypt from a password. Used when importing an external backup
  /// whose salt/iterations are not known ahead of time.
  static Future<String> decryptJson(String password, String envelopeJson) async {
    final key = await keyForEnvelope(password, envelopeJson);
    return decryptWithKey(key, envelopeJson);
  }
}
