import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_localizations.dart';
import '../providers/locale_provider.dart';
import '../providers/security_settings_provider.dart';
import '../providers/theme_mode_provider.dart';
import '../vault/vault_notifier.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _biometric = false;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _biometric = prefs.getBool(kPrefsBiometricEnabled) ?? false;
    });
  }

  Future<void> _setBiometric(bool enabled) async {
    final l = AppLocalizations.of(context);
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    final notifier = ref.read(vaultNotifierProvider.notifier);
    if (enabled) {
      final pass = await _promptPassword(
        context,
        title: l.t('confirmMasterPassword'),
        hint: l.t('requiredForBiometric'),
      );
      if (pass == null || pass.isEmpty) return;
      final ok = await notifier.canUnlockWithPassword(pass);
      if (!ok) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l.t('incorrectMasterPassword'))),
          );
        }
        return;
      }
      await notifier.savePassphraseForBiometric(pass);
      await prefs.setBool(kPrefsBiometricEnabled, true);
    } else {
      await notifier.clearBiometricPassphrase();
      await prefs.setBool(kPrefsBiometricEnabled, false);
    }
    if (mounted) setState(() => _biometric = enabled);
  }

  Future<void> _changeMasterPassword() async {
    final l = AppLocalizations.of(context);
    final oldC = TextEditingController();
    final newC = TextEditingController();
    final confirmC = TextEditingController();
    try {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(l.t('changeMasterPassword')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: oldC,
                  obscureText: true,
                  decoration: InputDecoration(labelText: l.t('currentPassword')),
                ),
                TextField(
                  controller: newC,
                  obscureText: true,
                  decoration: InputDecoration(labelText: l.t('newPassword')),
                ),
                TextField(
                  controller: confirmC,
                  obscureText: true,
                  decoration: InputDecoration(labelText: l.t('confirmNewPassword')),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l.t('cancel'))),
            FilledButton(
              onPressed: () {
                if (newC.text.length < 8) return;
                if (newC.text != confirmC.text) return;
                Navigator.pop(ctx, true);
              },
              child: Text(l.t('update')),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
      await ref.read(vaultNotifierProvider.notifier).changeMasterPassword(oldC.text, newC.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.t('masterPasswordUpdated'))),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${l.t('error')}: $e')),
      );
    } finally {
      oldC.dispose();
      newC.dispose();
      confirmC.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final themeMode = ref.watch(themeModeProvider);
    final locale = ref.watch(localeProvider);
    final security = ref.watch(securitySettingsProvider);

    final body = ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
      children: [
        if (widget.embedded) ...[
          Text(l.t('settings'), style: theme.textTheme.headlineSmall),
          const SizedBox(height: 6),
          Text(
            l.t('securityBackupAppearance'),
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 20),
        ],
        _SectionTitle(text: l.t('security')),
        _SettingsCard(
          child: Column(
            children: [
              ListTile(
                leading: Icon(Icons.lock_outline_rounded, color: scheme.onSurfaceVariant),
              title: Text(l.t('lockVault')),
              subtitle: Text(l.t('lockVaultSubtitle')),
                onTap: () async {
                  await ref.read(vaultNotifierProvider.notifier).lock();
                  if (!context.mounted) return;
                  context.go('/unlock');
                },
              ),
              const Divider(height: 1),
              ListTile(
                leading: Icon(Icons.password_rounded, color: scheme.onSurfaceVariant),
                title: Text(l.t('changeMasterPassword')),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: _changeMasterPassword,
              ),
              const Divider(height: 1),
              SwitchListTile.adaptive(
                secondary: Icon(Icons.fingerprint_rounded, color: scheme.onSurfaceVariant),
                title: Text(l.t('biometricUnlock')),
                subtitle: Text(l.t('biometricUnlockSubtitle')),
                value: _biometric,
                onChanged: (v) => _setBiometric(v),
              ),
              const Divider(height: 1),
              ListTile(
                leading: Icon(Icons.timer_outlined, color: scheme.onSurfaceVariant),
                title: Text(l.t('autoLockTimer')),
                subtitle: Text(security.autoLock == Duration.zero ? l.t('immediately') : '${security.autoLock.inMinutes} min'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () async {
                  final next = await showModalBottomSheet<Duration>(
                    context: context,
                    showDragHandle: true,
                    builder: (ctx) => _AutoLockSheet(current: security.autoLock),
                  );
                  if (next != null) {
                    await ref.read(securitySettingsProvider.notifier).setAutoLock(next);
                  }
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _SectionTitle(text: l.t('backup')),
        _SettingsCard(
          child: Column(
            children: [
              ListTile(
                leading: Icon(Icons.upload_file_outlined, color: scheme.onSurfaceVariant),
                title: Text(l.t('exportEncryptedVault')),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push('/backup'),
              ),
              const Divider(height: 1),
              ListTile(
                leading: Icon(Icons.download_outlined, color: scheme.onSurfaceVariant),
                title: Text(l.t('importEncryptedVault')),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push('/backup'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _SectionTitle(text: l.t('preferences')),
        _SettingsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Text(l.t('theme'), style: theme.textTheme.labelLarge),
              ),
              SegmentedButton<ThemeMode>(
                segments: [
                  ButtonSegment(value: ThemeMode.system, label: Text(l.t('system')), icon: Icon(Icons.brightness_auto_rounded)),
                  ButtonSegment(value: ThemeMode.light, label: Text(l.t('light')), icon: Icon(Icons.light_mode_outlined)),
                  ButtonSegment(value: ThemeMode.dark, label: Text(l.t('dark')), icon: Icon(Icons.dark_mode_outlined)),
                ],
                selected: {themeMode},
                onSelectionChanged: (s) {
                  ref.read(themeModeProvider.notifier).setThemeMode(s.first);
                },
              ),
              const SizedBox(height: 8),
              const Divider(height: 1),
              ListTile(
                leading: Icon(Icons.content_paste_go_rounded, color: scheme.onSurfaceVariant),
                title: Text(l.t('clipboardAutoClear')),
                subtitle: Text('${security.clipboardClear.inSeconds} seconds'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () async {
                  final next = await showModalBottomSheet<Duration>(
                    context: context,
                    showDragHandle: true,
                    builder: (ctx) => _ClipboardClearSheet(current: security.clipboardClear),
                  );
                  if (next != null) {
                    await ref.read(securitySettingsProvider.notifier).setClipboardClear(next);
                  }
                },
              ),
              const Divider(height: 1),
              ListTile(
                leading: Icon(Icons.language_rounded, color: scheme.onSurfaceVariant),
                title: Text(l.t('language')),
                subtitle: Text(locale.languageCode == 'ro' ? l.t('romanian') : l.t('english')),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () async {
                  final selected = await showModalBottomSheet<Locale>(
                    context: context,
                    showDragHandle: true,
                    builder: (ctx) => SafeArea(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ListTile(
                            title: Text(l.t('english')),
                            trailing: locale.languageCode == 'en' ? const Icon(Icons.check_rounded) : null,
                            onTap: () => Navigator.pop(ctx, const Locale('en')),
                          ),
                          ListTile(
                            title: Text(l.t('romanian')),
                            trailing: locale.languageCode == 'ro' ? const Icon(Icons.check_rounded) : null,
                            onTap: () => Navigator.pop(ctx, const Locale('ro')),
                          ),
                        ],
                      ),
                    ),
                  );
                  if (selected != null) {
                    await ref.read(localeProvider.notifier).setLocale(selected);
                  }
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _SectionTitle(text: l.t('about')),
        _SettingsCard(
          child: Column(
            children: [
              ListTile(
                leading: Icon(Icons.info_outline_rounded, color: scheme.onSurfaceVariant),
                title: Text(l.t('appVersion')),
                subtitle: const Text('0.1.0'),
              ),
            ],
          ),
        ),
      ],
    );

    if (widget.embedded) {
      return SafeArea(
        bottom: false,
        minimum: const EdgeInsets.only(top: 8),
        child: body,
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(l.t('settings'), style: theme.textTheme.titleLarge)),
      body: SafeArea(child: body),
    );
  }
}

Future<String?> _promptPassword(
  BuildContext context, {
  required String title,
  required String hint,
}) async {
  final c = TextEditingController();
  final result = await showDialog<String?>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: c,
        obscureText: true,
        decoration: InputDecoration(labelText: hint),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(AppLocalizations.of(context).t('cancel'))),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, c.text),
          child: const Text('OK'),
        ),
      ],
    ),
  );
  c.dispose();
  return result;
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 10),
      child: Text(
        text.toUpperCase(),
        style: theme.textTheme.labelMedium?.copyWith(
          color: scheme.primary,
          letterSpacing: 1.2,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerHigh.withValues(alpha: 0.92),
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

class _AutoLockSheet extends StatelessWidget {
  const _AutoLockSheet({required this.current});

  final Duration current;

  static const _options = <Duration>[
    Duration.zero,
    Duration(minutes: 1),
    Duration(minutes: 5),
    Duration(minutes: 15),
    Duration(minutes: 60),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Auto-lock', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            ..._options.map(
              (d) => ListTile(
                title: Text(
                  d == Duration.zero ? 'Immediately' : '${d.inMinutes} minutes',
                ),
                trailing: d == current ? const Icon(Icons.check_rounded) : null,
                onTap: () => Navigator.pop(context, d),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ClipboardClearSheet extends StatelessWidget {
  const _ClipboardClearSheet({required this.current});

  final Duration current;

  static final _options = [10, 30, 60, 120].map((s) => Duration(seconds: s)).toList();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Clipboard auto-clear', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            ..._options.map(
              (d) => ListTile(
                title: Text('${d.inSeconds} seconds'),
                trailing: d == current ? const Icon(Icons.check_rounded) : null,
                onTap: () => Navigator.pop(context, d),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
