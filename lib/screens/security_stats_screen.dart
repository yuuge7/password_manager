import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_localizations.dart';
import '../vault/vault_notifier.dart';
import '../widgets/password_strength_meter.dart';
import '../widgets/vault_button.dart';

class SecurityStatsScreen extends ConsumerWidget {
  const SecurityStatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final entries = ref.watch(vaultEntriesProvider);
    final total = entries.length;
    // Strength health only applies to passwords, not PINs/secret codes.
    final logins = entries.where((e) => !e.isSecret).toList();
    var strong = 0;
    var weak = 0;
    for (final e in logins) {
      final s = PasswordStrength.score01(e.password);
      if (s >= 0.72) strong++;
      if (s < 0.35) weak++;
    }
    final score01 = logins.isEmpty ? 1.0 : (strong / logins.length).clamp(0.0, 1.0);
    final scorePct = (score01 * 100).round();

    return Scaffold(
      appBar: AppBar(
        title: Text(l.t('securityHealth'), style: theme.textTheme.titleLarge),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 150,
                      height: 150,
                      child: CircularProgressIndicator(
                        value: score01,
                        strokeWidth: 12,
                        backgroundColor: scheme.surfaceContainerHigh,
                        valueColor: AlwaysStoppedAnimation<Color>(scheme.primary),
                        strokeCap: StrokeCap.round,
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$scorePct',
                          style: theme.textTheme.displayMedium?.copyWith(color: scheme.primary),
                        ),
                        Text(l.t('score'), style: theme.textTheme.labelMedium),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      title: l.t('total'),
                      value: '$total',
                      color: scheme.tertiary,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _StatCard(
                      title: l.t('strong'),
                      value: '$strong',
                      color: scheme.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      title: l.t('weak'),
                      value: '$weak',
                      color: scheme.error,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _StatCard(
                      title: l.t('favorites'),
                      value: '${entries.where((e) => e.favorite).length}',
                      color: scheme.secondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              if (weak > 0)
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: scheme.error.withValues(alpha: 0.35)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.warning_amber_rounded, color: scheme.error),
                          const SizedBox(width: 12),
                          Expanded(child: Text(l.t('improveWeakPasswords'), style: theme.textTheme.titleMedium)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        Localizations.localeOf(context).languageCode == 'ro'
                            ? 'Ai $weak intrari cu parole mai slabe. Ia in considerare actualizarea lor.'
                            : 'You have $weak entries with weaker passwords. Consider updating them.',
                        style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 20),
                      VaultButton(
                        text: l.t('reviewVault'),
                        variant: VaultButtonVariant.secondary,
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.title, required this.value, required this.color});

  final String title;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.labelMedium?.copyWith(color: scheme.onSurfaceVariant)),
          const SizedBox(height: 8),
          Text(value, style: theme.textTheme.headlineMedium?.copyWith(color: color)),
        ],
      ),
    );
  }
}
