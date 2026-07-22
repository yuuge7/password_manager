import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_localizations.dart';
import '../theme/colors.dart';
import '../vault/vault_notifier.dart';
import '../widgets/glass_container.dart';
import '../widgets/vault_button.dart';
import '../widgets/vault_text_field.dart';

class VaultUnlockScreen extends ConsumerStatefulWidget {
  const VaultUnlockScreen({super.key});

  @override
  ConsumerState<VaultUnlockScreen> createState() => _VaultUnlockScreenState();
}

class _VaultUnlockScreenState extends ConsumerState<VaultUnlockScreen>
    with SingleTickerProviderStateMixin {
  final _passwordController = TextEditingController();
  late final AnimationController _pulse;
  late final Animation<double> _pulseAnim;
  final _auth = LocalAuthentication();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..repeat(reverse: true);
    _pulseAnim = CurvedAnimation(parent: _pulse, curve: Curves.easeInOutCubic);
  }

  @override
  void dispose() {
    _passwordController.dispose();
    _pulse.dispose();
    super.dispose();
  }

  Future<void> _unlock() async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    final pass = _passwordController.text;
    if (pass.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.t('enterMasterPassword'))),
      );
      return;
    }
    setState(() => _busy = true);
    await ref.read(vaultNotifierProvider.notifier).unlock(pass);
    if (!mounted) return;
    setState(() => _busy = false);
    final v = ref.read(vaultNotifierProvider);
    if (v.phase == VaultPhase.unlocked) {
      _passwordController.clear();
      context.go('/dashboard');
    } else if (v.lastError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(v.lastError!)),
      );
    }
  }

  Future<void> _biometric() async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    final enabled = prefs.getBool(kPrefsBiometricEnabled) ?? false;
    if (!enabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.t('enableBiometricFromSettings'))),
      );
      return;
    }
    final supported = await _auth.isDeviceSupported();
    final enrolled = await _auth.getAvailableBiometrics();
    if (!supported || enrolled.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.t('noBiometricEnrolled'))),
      );
      return;
    }
    setState(() => _busy = true);
    try {
      final ok = await _auth.authenticate(
        localizedReason: l.t('unlockLocalizedReason'),
        biometricOnly: true,
      );
      if (!mounted) return;
      if (!ok) {
        setState(() => _busy = false);
        return;
      }
      await ref.read(vaultNotifierProvider.notifier).unlockWithStoredPassphrase();
      if (!mounted) return;
      setState(() => _busy = false);
      final v = ref.read(vaultNotifierProvider);
      if (v.phase == VaultPhase.unlocked) {
        context.go('/dashboard');
      } else if (v.lastError != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(v.lastError!)),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.t('biometricFailed'))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showForgotPasswordInfo() {
    final l = AppLocalizations.of(context);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.info_outline_rounded),
        title: Text(l.t('forgotPasswordTitle')),
        content: Text(l.t('forgotPasswordBody')),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l.t('gotIt')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: VaultBrand.securityBackground,
      body: Stack(
        children: [
          Positioned(
            top: -120,
            right: -80,
            child: AnimatedBuilder(
              animation: _pulseAnim,
              builder: (context, child) {
                return Opacity(
                  opacity: 0.35 + _pulseAnim.value * 0.2,
                  child: Container(
                    width: 280,
                    height: 280,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          scheme.primary.withValues(alpha: 0.35),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 36),
                  ScaleTransition(
                    scale: Tween<double>(begin: 0.94, end: 1).animate(
                      CurvedAnimation(parent: _pulseAnim, curve: Curves.easeOutBack),
                    ),
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [
                              scheme.primary.withValues(alpha: 0.25),
                              scheme.tertiary.withValues(alpha: 0.12),
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: scheme.primary.withValues(alpha: 0.22),
                              blurRadius: 40,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Icon(Icons.shield_outlined, size: 56, color: scheme.primary),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    l.t('unlockVaultTitle'),
                    style: theme.textTheme.headlineLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l.t('unlockVaultSubtitle'),
                    style: theme.textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 36),
                  GlassContainer(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        VaultTextField(
                          label: l.t('masterPassword'),
                          isPassword: true,
                          controller: _passwordController,
                          prefixIcon: Icons.key_outlined,
                        ),
                        const SizedBox(height: 20),
                        VaultButton(
                          text: _busy ? l.t('unlocking') : l.t('unlockVault'),
                          onPressed: _busy ? () {} : _unlock,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(child: Divider(color: scheme.outlineVariant.withValues(alpha: 0.45))),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Text(l.t('or'), style: theme.textTheme.labelMedium),
                      ),
                      Expanded(child: Divider(color: scheme.outlineVariant.withValues(alpha: 0.45))),
                    ],
                  ),
                  const SizedBox(height: 18),
                  VaultButton(
                    text: l.t('useBiometrics'),
                    variant: VaultButtonVariant.secondary,
                    icon: Icons.fingerprint_rounded,
                    onPressed: _busy ? () {} : _biometric,
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: _showForgotPasswordInfo,
                    child: Text(
                      l.t('forgotPasswordHint'),
                      style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
