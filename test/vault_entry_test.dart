import 'package:flutter_test/flutter_test.dart';
import 'package:ethereal_vault/models/vault_entry.dart';

void main() {
  test('secret entry round-trips through JSON', () {
    final entry = VaultEntry(
      id: 'abc',
      title: 'Card PIN',
      username: '',
      password: '4821',
      category: 'Banking',
      type: VaultEntry.typeSecret,
      iconName: 'pin',
      createdAt: DateTime.utc(2026, 1, 2, 3, 4, 5),
    );

    final restored = VaultEntry.fromJson(entry.toJson());

    expect(restored.type, VaultEntry.typeSecret);
    expect(restored.isSecret, isTrue);
    expect(restored.password, '4821');
    expect(restored.createdAt, DateTime.utc(2026, 1, 2, 3, 4, 5));
    expect(restored.icon, isNotNull);
  });

  test('entries saved before the type field default to login', () {
    final legacy = <String, dynamic>{
      'id': 'x',
      'title': 'Gmail',
      'username': 'me@example.com',
      'password': 'hunter2',
      // no 'type', no 'createdAt' key at all
    };

    final entry = VaultEntry.fromJson(legacy);

    expect(entry.type, VaultEntry.typeLogin);
    expect(entry.isSecret, isFalse);
    expect(entry.createdAt, isNull);
  });
}
