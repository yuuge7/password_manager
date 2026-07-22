import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app/clipboard.dart';
import '../app/haptics.dart';
import '../models/vault_entry.dart';
import '../providers/security_settings_provider.dart';
import '../vault/vault_notifier.dart';
import '../widgets/vault_button.dart';

class PasswordDetailsScreen extends ConsumerStatefulWidget {
  const PasswordDetailsScreen({super.key, this.entry});

  final VaultEntry? entry;

  @override
  ConsumerState<PasswordDetailsScreen> createState() => _PasswordDetailsScreenState();
}

class _PasswordDetailsScreenState extends ConsumerState<PasswordDetailsScreen> {
  bool _obscurePassword = true;
  String? _markedOpenedEntryId;
  Timer? _clipboardTimer;

  @override
  void dispose() {
    _clipboardTimer?.cancel();
    super.dispose();
  }

  Future<void> _copy(String value, {bool sensitive = false}) async {
    final ro = Localizations.localeOf(context).languageCode == 'ro';
    final clearAfter = sensitive
        ? ref.read(securitySettingsProvider).clipboardClear
        : Duration.zero;
    _clipboardTimer?.cancel();
    _clipboardTimer = await copyWithAutoClear(value, clearAfter);
    if (sensitive) {
      hapticSuccess();
    } else {
      hapticLight();
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(sensitive ? (ro ? 'Parola copiata' : 'Password copied') : (ro ? 'Copiat in clipboard' : 'Copied to clipboard')),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ro = Localizations.localeOf(context).languageCode == 'ro';
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final list = ref.watch(vaultEntriesProvider);

    final VaultEntry? resolved;
    if (widget.entry != null) {
      final matches = list.where((x) => x.id == widget.entry!.id).toList();
      resolved = matches.isNotEmpty ? matches.first : widget.entry;
    } else if (list.isNotEmpty) {
      resolved = list.first;
    } else {
      resolved = null;
    }

    if (resolved == null) {
      return Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
            onPressed: () => context.pop(),
          ),
          title: Text(ro ? 'Intrare' : 'Entry'),
        ),
        body: Center(child: Text(ro ? 'Nu exista intrari in seif' : 'No entries in vault')),
      );
    }

    final e = resolved;

    if (_markedOpenedEntryId != e.id) {
      _markedOpenedEntryId = e.id;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref.read(vaultNotifierProvider.notifier).markEntryOpened(e.id);
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(e.title, style: theme.textTheme.titleLarge),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            tooltip: e.favorite ? (ro ? 'Scoate din favorite' : 'Remove favorite') : (ro ? 'Favorit' : 'Favorite'),
            icon: Icon(
              e.favorite ? Icons.star_rounded : Icons.star_outline_rounded,
              color: e.favorite ? scheme.secondary : scheme.onSurfaceVariant,
            ),
            onPressed: () => ref.read(vaultNotifierProvider.notifier).toggleFavorite(e.id),
          ),
          IconButton(
            tooltip: ro ? 'Editeaza' : 'Edit',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => context.push('/edit', extra: e),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Hero(
                  tag: 'entry-icon-${e.id}',
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Icon(e.icon, size: 36, color: scheme.primary),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              if (!e.isSecret) ...[
                _SectionCard(
                  title: ro ? 'Utilizator' : 'Username',
                  child: Row(
                    children: [
                      Expanded(child: Text(e.username, style: theme.textTheme.bodyLarge)),
                      IconButton(
                        tooltip: ro ? 'Copiaza utilizatorul' : 'Copy username',
                        onPressed: () => _copy(e.username),
                        icon: Icon(Icons.copy_rounded, color: scheme.primary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              _SectionCard(
                title: e.isSecret ? 'Secret / PIN' : (ro ? 'Parola' : 'Password'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 220),
                            switchInCurve: Curves.easeOut,
                            switchOutCurve: Curves.easeIn,
                            child: Text(
                              _obscurePassword ? '••••••••••••' : e.password,
                              key: ValueKey(_obscurePassword),
                              style: theme.textTheme.bodyLarge?.copyWith(
                                letterSpacing: _obscurePassword ? 3 : 0,
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: _obscurePassword ? (ro ? 'Afiseaza' : 'Show') : (ro ? 'Ascunde' : 'Hide'),
                          onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                          icon: Icon(
                            _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        IconButton(
                          tooltip: e.isSecret
                              ? (ro ? 'Copiaza secretul' : 'Copy secret')
                              : (ro ? 'Copiaza parola' : 'Copy password'),
                          onPressed: () => _copy(e.password, sensitive: true),
                          icon: Icon(Icons.copy_rounded, color: scheme.primary),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (e.website != null)
                _SectionCard(
                  title: ro ? 'Website' : 'Website',
                  child: Text(e.website!, style: theme.textTheme.bodyLarge),
                ),
              if (e.website != null) const SizedBox(height: 12),
              if (e.notes != null && e.notes!.isNotEmpty)
                _SectionCard(
                  title: ro ? 'Note' : 'Notes',
                  child: Text(e.notes!, style: theme.textTheme.bodyLarge),
                ),
              if (e.notes != null && e.notes!.isNotEmpty) const SizedBox(height: 12),
              _SectionCard(
                title: ro ? 'Categorie' : 'Category',
                child: Text(e.category, style: theme.textTheme.bodyLarge),
              ),
              const SizedBox(height: 12),
              _SectionCard(
                title: ro ? 'Etichete' : 'Tags',
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: e.tags
                      .map(
                        (t) => Chip(
                          label: Text(t),
                          visualDensity: VisualDensity.compact,
                          backgroundColor: scheme.surfaceContainerHighest,
                        ),
                      )
                      .toList(),
                ),
              ),
              const SizedBox(height: 28),
              Row(
                children: [
                  Expanded(
                    child: VaultButton(
                      text: ro ? 'Editeaza' : 'Edit',
                      variant: VaultButtonVariant.secondary,
                      icon: Icons.edit_outlined,
                      onPressed: () => context.push('/edit', extra: e),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: VaultButton(
                      text: ro ? 'Sterge' : 'Delete',
                      variant: VaultButtonVariant.ghost,
                      icon: Icons.delete_outline_rounded,
                      onPressed: () {
                        ref.read(vaultNotifierProvider.notifier).removeEntry(e.id);
                        context.pop();
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Semantics(
      container: true,
      label: title,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHigh.withValues(alpha: 0.95),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.25)),
          boxShadow: [
            BoxShadow(
              color: scheme.shadow.withValues(alpha: 0.05),
              blurRadius: 18,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.labelMedium?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 10),
            child,
          ],
        ),
      ),
    );
  }
}
