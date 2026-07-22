import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../models/vault_entry.dart';
import 'vault_crypto.dart';
import 'vault_paths.dart';

const kPrefsBiometricEnabled = 'biometric_unlock_enabled';

const _kSecurePassphrase = 'vault_biometric_passphrase';

enum VaultPhase { loading, noVault, locked, unlocked }

class VaultState {
  const VaultState({
    required this.phase,
    this.entries = const [],
    this.lastError,
  });

  final VaultPhase phase;
  final List<VaultEntry> entries;
  final String? lastError;

  VaultState copyWith({
    VaultPhase? phase,
    List<VaultEntry>? entries,
    String? lastError,
    bool clearError = false,
  }) {
    return VaultState(
      phase: phase ?? this.phase,
      entries: entries ?? this.entries,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }
}

final vaultNotifierProvider = NotifierProvider<VaultNotifier, VaultState>(VaultNotifier.new);

final vaultEntriesProvider = Provider<List<VaultEntry>>((ref) {
  return ref.watch(vaultNotifierProvider).entries;
});

class VaultNotifier extends Notifier<VaultState> {
  static const _uuid = Uuid();
  static const _storage = FlutterSecureStorage();

  /// The master key derived once at unlock/creation and reused for every save,
  /// so mutating an entry doesn't re-run PBKDF2. `null` means locked.
  VaultKey? _key;

  @override
  VaultState build() {
    final exists = VaultPaths.vaultExists;
    return VaultState(
      phase: exists ? VaultPhase.locked : VaultPhase.noVault,
      entries: const [],
    );
  }

  Future<void> _persistWith(VaultKey key, List<VaultEntry> entries) async {
    final payload = jsonEncode({
      'entries': entries.map((e) => e.toJson()).toList(),
    });
    final envelope = await VaultCrypto.encryptWithKey(key, payload);
    final file = File(VaultPaths.vaultFilePath);
    await file.writeAsString(envelope);
  }

  List<VaultEntry> _decodeEntries(String plainJson) {
    final map = jsonDecode(plainJson) as Map<String, dynamic>;
    final list = map['entries'] as List<dynamic>? ?? [];
    return list.map((e) => VaultEntry.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> createVault(String password) async {
    state = state.copyWith(phase: VaultPhase.loading, clearError: true);
    try {
      final key = await VaultCrypto.newKey(password);
      await _persistWith(key, const []);
      _key = key;
      state = VaultState(phase: VaultPhase.unlocked, entries: const []);
    } catch (e) {
      state = state.copyWith(phase: VaultPhase.noVault, lastError: e.toString());
    }
  }

  Future<void> unlock(String password) async {
    state = state.copyWith(phase: VaultPhase.loading, clearError: true);
    try {
      final envelope = await File(VaultPaths.vaultFilePath).readAsString();
      final key = await VaultCrypto.keyForEnvelope(password, envelope);
      final entries = _decodeEntries(await VaultCrypto.decryptWithKey(key, envelope));
      _key = key;
      state = VaultState(phase: VaultPhase.unlocked, entries: entries);
    } catch (_) {
      state = state.copyWith(
        phase: VaultPhase.locked,
        lastError: 'Wrong password or corrupted vault.',
      );
    }
  }

  Future<void> unlockWithStoredPassphrase() async {
    final pass = await _storage.read(key: _kSecurePassphrase);
    if (pass == null || pass.isEmpty) {
      state = state.copyWith(lastError: 'Biometric unlock is not set up.');
      return;
    }
    await unlock(pass);
  }

  Future<void> savePassphraseForBiometric(String password) async {
    await _storage.write(key: _kSecurePassphrase, value: password);
  }

  Future<bool> canUnlockWithPassword(String password) async {
    try {
      final envelope = await File(VaultPaths.vaultFilePath).readAsString();
      final key = await VaultCrypto.keyForEnvelope(password, envelope);
      await VaultCrypto.decryptWithKey(key, envelope);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> clearBiometricPassphrase() async {
    await _storage.delete(key: _kSecurePassphrase);
  }

  Future<void> lock() async {
    _key = null;
    state = VaultState(
      phase: VaultPaths.vaultExists ? VaultPhase.locked : VaultPhase.noVault,
      entries: const [],
    );
  }

  Future<void> _saveIfUnlocked() async {
    final key = _key;
    if (state.phase != VaultPhase.unlocked || key == null) return;
    await _persistWith(key, state.entries);
  }

  Future<void> addEntry(VaultEntry entry) async {
    if (state.phase != VaultPhase.unlocked || _key == null) return;
    state = state.copyWith(entries: [...state.entries, entry]);
    await _saveIfUnlocked();
  }

  Future<void> updateEntry(VaultEntry entry) async {
    if (state.phase != VaultPhase.unlocked || _key == null) return;
    state = state.copyWith(
      entries: [
        for (final e in state.entries)
          if (e.id == entry.id) entry else e,
      ],
    );
    await _saveIfUnlocked();
  }

  Future<void> removeEntry(String id) async {
    if (state.phase != VaultPhase.unlocked || _key == null) return;
    state = state.copyWith(entries: state.entries.where((e) => e.id != id).toList());
    await _saveIfUnlocked();
  }

  Future<void> toggleFavorite(String id) async {
    if (state.phase != VaultPhase.unlocked || _key == null) return;
    state = state.copyWith(
      entries: [
        for (final e in state.entries)
          if (e.id == id) e.copyWith(favorite: !e.favorite) else e,
      ],
    );
    await _saveIfUnlocked();
  }

  Future<void> markEntryOpened(String id) async {
    if (state.phase != VaultPhase.unlocked || _key == null) return;
    final now = DateTime.now().toUtc();
    state = state.copyWith(
      entries: [
        for (final e in state.entries)
          if (e.id == id) e.copyWith(lastOpened: now) else e,
      ],
    );
    await _saveIfUnlocked();
  }

  Future<void> changeMasterPassword(String oldPassword, String newPassword) async {
    final envelope = await File(VaultPaths.vaultFilePath).readAsString();
    // Verifies the old password by decrypting before re-keying.
    final oldKey = await VaultCrypto.keyForEnvelope(oldPassword, envelope);
    final entries = _decodeEntries(await VaultCrypto.decryptWithKey(oldKey, envelope));
    final newKey = await VaultCrypto.newKey(newPassword);
    await _persistWith(newKey, entries);
    _key = newKey;
    state = VaultState(phase: VaultPhase.unlocked, entries: entries);
    final prefs = await SharedPreferences.getInstance();
    final bio = prefs.getBool(kPrefsBiometricEnabled) ?? false;
    if (bio) {
      await savePassphraseForBiometric(newPassword);
    }
  }

  Future<String> exportEncryptedCopy() async {
    if (_key == null) throw StateError('Not unlocked');
    return File(VaultPaths.vaultFilePath).readAsString();
  }

  Future<void> importVaultReplace(String importPassword, String envelopeJson) async {
    final entries = _decodeEntries(
      await VaultCrypto.decryptJson(importPassword, envelopeJson),
    );
    final key = _key;
    if (key == null) throw StateError('Unlock the app before importing.');
    await _persistWith(key, entries);
    state = VaultState(phase: VaultPhase.unlocked, entries: entries);
  }

  Future<void> mergeImport(String importPassword, String envelopeJson) async {
    final imported = _decodeEntries(
      await VaultCrypto.decryptJson(importPassword, envelopeJson),
    );
    final existingIds = state.entries.map((e) => e.id).toSet();
    final merged = [...state.entries];
    for (final e in imported) {
      if (existingIds.contains(e.id)) {
        final fresh = e.copyWith(id: _uuid.v4());
        merged.add(fresh);
        existingIds.add(fresh.id);
      } else {
        merged.add(e);
        existingIds.add(e.id);
      }
    }
    state = state.copyWith(entries: merged);
    await _saveIfUnlocked();
  }
}
