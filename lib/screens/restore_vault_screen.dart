import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/colors.dart';
import '../vault/vault_paths.dart';
import '../widgets/vault_button.dart';

/// Copy an encrypted vault file into the app documents folder, then unlock.
class RestoreVaultScreen extends StatefulWidget {
  const RestoreVaultScreen({super.key});

  @override
  State<RestoreVaultScreen> createState() => _RestoreVaultScreenState();
}

class _RestoreVaultScreenState extends State<RestoreVaultScreen> {
  bool _busy = false;

  Future<void> _pick() async {
    final ro = Localizations.localeOf(context).languageCode == 'ro';
    setState(() => _busy = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['enc', 'json', 'txt', 'vault'],
      );
      if (result == null || result.files.isEmpty) return;
      final path = result.files.single.path;
      if (path == null) return;

      // Restoring overwrites the current vault file — confirm if one exists.
      if (VaultPaths.vaultExists && mounted) {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(ro ? 'Suprascrie seiful?' : 'Overwrite vault?'),
            content: Text(
              ro
                  ? 'Exista deja un seif pe acest dispozitiv. Restaurarea il va inlocui definitiv.'
                  : 'A vault already exists on this device. Restoring will permanently replace it.',
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ro ? 'Anuleaza' : 'Cancel')),
              FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ro ? 'Suprascrie' : 'Overwrite')),
            ],
          ),
        );
        if (confirmed != true) return;
      }

      await File(path).copy(VaultPaths.vaultFilePath);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('onboarding_seen', true);
      if (!mounted) return;
      context.go('/unlock');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Nu s-a putut restaura: $e')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ro = Localizations.localeOf(context).languageCode == 'ro';

    return Scaffold(
      backgroundColor: VaultBrand.securityBackground,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.go('/onboarding'),
        ),
        title: Text(ro ? 'Restaureaza backup' : 'Restore backup', style: theme.textTheme.titleLarge),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                ro
                    ? 'Selecteaza un fisier de backup criptat exportat din aceasta aplicatie.'
                    : 'Select an encrypted vault backup file exported from this app.',
                style: theme.textTheme.bodyLarge,
              ),
              const Spacer(),
              VaultButton(
                text: _busy ? (ro ? 'Se proceseaza…' : 'Working…') : (ro ? 'Alege fisier' : 'Choose file'),
                icon: Icons.folder_open_rounded,
                onPressed: _busy ? () {} : _pick,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
