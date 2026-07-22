import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app/clipboard.dart';
import '../app/haptics.dart';
import '../l10n/app_localizations.dart';
import '../providers/security_settings_provider.dart';
import '../widgets/password_strength_meter.dart';
import '../widgets/vault_button.dart';

class PasswordGeneratorScreen extends ConsumerStatefulWidget {
  const PasswordGeneratorScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  ConsumerState<PasswordGeneratorScreen> createState() => _PasswordGeneratorScreenState();
}

class _PasswordGeneratorScreenState extends ConsumerState<PasswordGeneratorScreen> {
  double _length = 20;
  bool _uppercase = true;
  bool _lowercase = true;
  bool _numbers = true;
  bool _symbols = true;
  late String _generated;
  Timer? _clipboardTimer;

  @override
  void initState() {
    super.initState();
    _generated = _generate();
  }

  @override
  void dispose() {
    _clipboardTimer?.cancel();
    super.dispose();
  }

  String _generate() {
    final rng = Random.secure();

    // One character pool per enabled class, so we can both draw randomly and
    // guarantee at least one character from each enabled class.
    final classes = <List<String>>[];
    List<String> runesOf(String s) => s.runes.map(String.fromCharCode).toList();

    if (_lowercase) classes.add(runesOf('abcdefghijklmnopqrstuvwxyz'));
    if (_uppercase) classes.add(runesOf('ABCDEFGHIJKLMNOPQRSTUVWXYZ'));
    if (_numbers) classes.add(runesOf('0123456789'));
    if (_symbols) classes.add(runesOf(r'''!@#$%^&*()_+-=[]{}|;:,.<>?/'''));

    if (classes.isEmpty) return '';
    final pool = [for (final c in classes) ...c];

    final len = _length.round().clamp(4, 128);
    final chars = List<String>.generate(len, (_) => pool[rng.nextInt(pool.length)]);

    // Guarantee at least one character from every enabled class (when the
    // requested length has room for them), placed at random positions.
    if (len >= classes.length) {
      final positions = List<int>.generate(len, (i) => i)..shuffle(rng);
      for (var i = 0; i < classes.length; i++) {
        final cls = classes[i];
        chars[positions[i]] = cls[rng.nextInt(cls.length)];
      }
    }

    return chars.join();
  }

  void _regenerate() {
    hapticLight();
    setState(() => _generated = _generate());
  }

  double get _strength => PasswordStrength.score01(_generated);

  Future<void> _copy() async {
    _clipboardTimer?.cancel();
    _clipboardTimer = await copyWithAutoClear(
      _generated,
      ref.read(securitySettingsProvider).clipboardClear,
    );
    hapticSuccess();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context).t('passwordCopied')),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final body = SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.embedded) ...[
            Text(l.t('generator'), style: theme.textTheme.headlineSmall),
            const SizedBox(height: 6),
            Text(
              l.t('createStrongPasswords'),
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),
          ],
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: LinearGradient(
                colors: [
                  scheme.surfaceContainerHigh,
                  scheme.surfaceContainer.withValues(alpha: 0.9),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              border: Border.all(color: scheme.primary.withValues(alpha: 0.28)),
              boxShadow: [
                BoxShadow(
                  color: scheme.primary.withValues(alpha: 0.08),
                  blurRadius: 28,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SelectableText(
                  _generated,
                  style: theme.textTheme.titleMedium?.copyWith(
                    letterSpacing: 1.2,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(height: 16),
                PasswordStrengthMeter(strength: _strength),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: VaultButton(
                        text: l.t('regenerate'),
                        variant: VaultButtonVariant.secondary,
                        icon: Icons.refresh_rounded,
                        onPressed: _regenerate,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: VaultButton(
                        text: l.t('copy'),
                        variant: VaultButtonVariant.ghost,
                        icon: Icons.copy_rounded,
                        onPressed: _copy,
                      ),
                    ),
                  ],
                ),
                if (!widget.embedded) ...[
                  const SizedBox(height: 12),
                  VaultButton(
                    text: l.t('usePassword'),
                    icon: Icons.check_rounded,
                    onPressed: () => context.pop(_generated),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 28),
          Text('${l.t('length')}: ${_length.round()}', style: theme.textTheme.titleSmall),
          Slider(
            value: _length,
            min: 8,
            max: 64,
            divisions: 56,
            label: '${_length.round()}',
            onChanged: (v) => setState(() {
              _length = v;
              _generated = _generate();
            }),
          ),
          const SizedBox(height: 8),
          _ToggleRow(
            title: l.t('uppercase'),
            value: _uppercase,
            onChanged: (v) => setState(() {
              _uppercase = v;
              _generated = _generate();
            }),
          ),
          _ToggleRow(
            title: l.t('lowercase'),
            value: _lowercase,
            onChanged: (v) => setState(() {
              _lowercase = v;
              _generated = _generate();
            }),
          ),
          _ToggleRow(
            title: l.t('numbers'),
            value: _numbers,
            onChanged: (v) => setState(() {
              _numbers = v;
              _generated = _generate();
            }),
          ),
          _ToggleRow(
            title: l.t('symbols'),
            value: _symbols,
            onChanged: (v) => setState(() {
              _symbols = v;
              _generated = _generate();
            }),
          ),
        ],
      ),
    );

    if (widget.embedded) {
      return SafeArea(
        bottom: false,
        minimum: const EdgeInsets.only(top: 8),
        child: body,
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l.t('passwordGenerator'), style: theme.textTheme.titleLarge),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(child: body),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: theme.textTheme.bodyLarge),
          Switch.adaptive(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}
