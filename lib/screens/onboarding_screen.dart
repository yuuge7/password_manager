import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../widgets/vault_button.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ro = Localizations.localeOf(context).languageCode == 'ro';

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 32),
              Center(
                child: Container(
                  width: 200,
                  height: 200,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        scheme.primary.withValues(alpha: 0.28),
                        scheme.surface,
                      ],
                      stops: const [0.15, 1.0],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: scheme.primary.withValues(alpha: 0.18),
                        blurRadius: 48,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                  child: Icon(Icons.shield_outlined, size: 88, color: scheme.primary),
                ),
              ),
              const SizedBox(height: 36),
              Text(
                ro ? 'Seiful tau\nsigur de parole' : 'Your secure\npassword vault',
                style: theme.textTheme.headlineLarge,
              ),
              const SizedBox(height: 14),
              Text(
                ro
                    ? 'Criptare la nivel militar pentru cheile tale digitale. Datele raman criptate pe dispozitiv.'
                    : 'Military-grade encryption for your digital keys. Data stays encrypted on device.',
                style: theme.textTheme.bodyLarge?.copyWith(color: scheme.onSurfaceVariant, height: 1.5),
              ),
              const SizedBox(height: 32),
              _FeatureRow(icon: Icons.lock_outline_rounded, title: ro ? 'Criptare end-to-end' : 'End-to-end encryption'),
              const SizedBox(height: 14),
              _FeatureRow(icon: Icons.fingerprint_rounded, title: ro ? 'Deblocare biometrica' : 'Biometric unlock'),
              const SizedBox(height: 14),
              _FeatureRow(icon: Icons.auto_awesome_rounded, title: ro ? 'Generator de parole' : 'Password generator'),
              const Spacer(),
              VaultButton(
                text: ro ? 'Incepe' : 'Get started',
                onPressed: () async {
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setBool('onboarding_seen', true);
                  if (!context.mounted) return;
                  context.go('/setup');
                },
              ),
              const SizedBox(height: 12),
              VaultButton(
                text: ro ? 'Importa seif existent' : 'Import existing vault',
                variant: VaultButtonVariant.ghost,
                onPressed: () async {
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setBool('onboarding_seen', true);
                  if (!context.mounted) return;
                  context.go('/restore');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(icon, color: scheme.secondary, size: 24),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            title,
            style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
