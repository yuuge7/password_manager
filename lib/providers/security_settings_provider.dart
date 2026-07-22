import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persisted security preferences: auto-lock delay and clipboard auto-clear.
class SecuritySettings {
  const SecuritySettings({
    this.autoLock = Duration.zero,
    this.clipboardClear = const Duration(seconds: 30),
  });

  /// How long the app may stay in the background before the vault locks.
  /// [Duration.zero] means lock as soon as the app is backgrounded.
  final Duration autoLock;

  /// How long a copied secret stays on the clipboard before it is wiped.
  final Duration clipboardClear;

  SecuritySettings copyWith({Duration? autoLock, Duration? clipboardClear}) {
    return SecuritySettings(
      autoLock: autoLock ?? this.autoLock,
      clipboardClear: clipboardClear ?? this.clipboardClear,
    );
  }
}

final securitySettingsProvider =
    NotifierProvider<SecuritySettingsNotifier, SecuritySettings>(
  SecuritySettingsNotifier.new,
);

class SecuritySettingsNotifier extends Notifier<SecuritySettings> {
  static const _autoLockKey = 'auto_lock_seconds';
  static const _clipboardClearKey = 'clipboard_clear_seconds';

  /// One-shot window during which the next app resume must not auto-lock. Used
  /// to bridge excursions into OS UI (file pickers) that background the app.
  DateTime? _suppressResumeUntil;

  @override
  SecuritySettings build() {
    Future.microtask(_hydrate);
    return const SecuritySettings();
  }

  Future<void> _hydrate() async {
    final prefs = await SharedPreferences.getInstance();
    final autoLock = prefs.getInt(_autoLockKey);
    final clip = prefs.getInt(_clipboardClearKey);
    state = state.copyWith(
      autoLock: autoLock == null ? null : Duration(seconds: autoLock),
      clipboardClear: clip == null ? null : Duration(seconds: clip),
    );
  }

  Future<void> setAutoLock(Duration value) async {
    state = state.copyWith(autoLock: value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_autoLockKey, value.inSeconds);
  }

  Future<void> setClipboardClear(Duration value) async {
    state = state.copyWith(clipboardClear: value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_clipboardClearKey, value.inSeconds);
  }

  /// Suppress the very next resume-triggered auto-lock (e.g. before opening a
  /// system file picker). Self-expires so a stale flag can't wedge the lock.
  void suppressAutoLockOnce() {
    _suppressResumeUntil = DateTime.now().add(const Duration(minutes: 5));
  }

  bool consumeSuppressResume() {
    final until = _suppressResumeUntil;
    _suppressResumeUntil = null;
    return until != null && DateTime.now().isBefore(until);
  }
}
