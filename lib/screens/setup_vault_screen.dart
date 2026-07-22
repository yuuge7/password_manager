import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../theme/colors.dart';
import '../vault/vault_notifier.dart';
import '../widgets/glass_container.dart';
import '../widgets/vault_button.dart';
import '../widgets/vault_text_field.dart';

class SetupVaultScreen extends ConsumerStatefulWidget {
  const SetupVaultScreen({super.key});

  @override
  ConsumerState<SetupVaultScreen> createState() => _SetupVaultScreenState();
}

class _SetupVaultScreenState extends ConsumerState<SetupVaultScreen> {
  final _pass = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _pass.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final p = _pass.text;
    final c = _confirm.text;
    if (p.length < 8) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foloseste cel putin 8 caractere.')),
      );
      return;
    }
    if (p != c) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Parolele nu se potrivesc.')),
      );
      return;
    }
    await ref.read(vaultNotifierProvider.notifier).createVault(p);
    final s = ref.read(vaultNotifierProvider);
    if (!mounted) return;
    if (s.phase != VaultPhase.unlocked) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.lastError ?? 'Nu s-a putut crea seiful')),
      );
      return;
    }
    context.go('/dashboard');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ro = Localizations.localeOf(context).languageCode == 'ro';

    return Scaffold(
      backgroundColor: VaultBrand.securityBackground,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.go('/onboarding'),
        ),
        title: Text(ro ? 'Creeaza seif' : 'Create vault', style: theme.textTheme.titleLarge),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                ro ? 'Alege o parola principala puternica' : 'Choose a strong master password',
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                ro
                    ? 'Aceasta parola cripteaza seiful pe dispozitiv. Daca o pierzi, datele nu pot fi recuperate.'
                    : 'This encrypts your vault on device. If you lose it, data cannot be recovered.',
                style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 28),
              GlassContainer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    VaultTextField(
                      label: ro ? 'Parola principala' : 'Master password',
                      isPassword: true,
                      controller: _pass,
                      prefixIcon: Icons.key_outlined,
                    ),
                    const SizedBox(height: 16),
                    VaultTextField(
                      label: ro ? 'Confirma parola' : 'Confirm password',
                      isPassword: true,
                      controller: _confirm,
                      prefixIcon: Icons.key_outlined,
                    ),
                    const SizedBox(height: 24),
                    VaultButton(text: ro ? 'Creeaza seif criptat' : 'Create encrypted vault', onPressed: _create),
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
