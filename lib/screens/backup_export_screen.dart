import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../l10n/app_localizations.dart';
import '../providers/security_settings_provider.dart';
import '../vault/vault_notifier.dart';
import '../widgets/vault_button.dart';

class BackupExportScreen extends ConsumerStatefulWidget {
  const BackupExportScreen({super.key});

  @override
  ConsumerState<BackupExportScreen> createState() => _BackupExportScreenState();
}

class _BackupExportScreenState extends ConsumerState<BackupExportScreen> {
  bool _busy = false;

  Future<void> _export() async {
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final data = await ref.read(vaultNotifierProvider.notifier).exportEncryptedCopy();
      final bytes = Uint8List.fromList(utf8.encode(data));
      ref.read(securitySettingsProvider.notifier).suppressAutoLockOnce();
      final path = await FilePicker.platform.saveFile(
        dialogTitle: l.t('exportEncryptedBackup'),
        fileName: 'ethereal-vault-backup.enc',
        type: FileType.custom,
        allowedExtensions: const ['enc'],
        // Required on Android & iOS: file_picker writes the file itself there.
        bytes: bytes,
      );
      if (path == null || !mounted) return;
      // On desktop, saveFile only returns the chosen path, so write it here.
      // On Android/iOS the bytes above are already persisted by file_picker.
      if (!Platform.isAndroid && !Platform.isIOS) {
        await File(path).writeAsBytes(bytes);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${l.t('savedTo')} $path')),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${l.t('exportFailed')}: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _importReplace() async {
    ref.read(securitySettingsProvider.notifier).suppressAutoLockOnce();
    final file = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['enc', 'json', 'txt'],
      withData: true,
    );
    if (file == null || file.files.isEmpty) return;
    final content = file.files.single.bytes != null
        ? utf8.decode(file.files.single.bytes!)
        : await File(file.files.single.path!).readAsString();

    if (!mounted) return;
    final importPass = await _askPassword(context, title: AppLocalizations.of(context).t('passwordForThisBackupFile'));
    if (importPass == null || importPass.isEmpty) return;

    setState(() => _busy = true);
    try {
      await ref.read(vaultNotifierProvider.notifier).importVaultReplace(importPass, content);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).t('vaultImportedReplaced'))),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${AppLocalizations.of(context).t('importFailed')}: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _importMerge() async {
    ref.read(securitySettingsProvider.notifier).suppressAutoLockOnce();
    final file = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['enc', 'json', 'txt'],
      withData: true,
    );
    if (file == null || file.files.isEmpty) return;
    final content = file.files.single.bytes != null
        ? utf8.decode(file.files.single.bytes!)
        : await File(file.files.single.path!).readAsString();

    if (!mounted) return;
    final importPass = await _askPassword(context, title: AppLocalizations.of(context).t('passwordForBackupFile'));
    if (importPass == null || importPass.isEmpty) return;

    setState(() => _busy = true);
    try {
      await ref.read(vaultNotifierProvider.notifier).mergeImport(importPass, content);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).t('entriesMerged'))),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${AppLocalizations.of(context).t('mergeFailed')}: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(l.t('backupExport'), style: theme.textTheme.titleLarge),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: scheme.tertiary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: scheme.tertiary.withValues(alpha: 0.35)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline_rounded, color: scheme.tertiary),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        l.t('backupEncryptionInfo'),
                        style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              VaultButton(
                text: _busy ? l.t('working') : l.t('exportEncryptedBackup'),
                icon: Icons.upload_file_rounded,
                onPressed: _busy ? () {} : _export,
              ),
              const SizedBox(height: 12),
              VaultButton(
                text: l.t('importReplace'),
                variant: VaultButtonVariant.secondary,
                icon: Icons.download_rounded,
                onPressed: _busy ? () {} : _importReplace,
              ),
              const SizedBox(height: 12),
              VaultButton(
                text: l.t('importMerge'),
                variant: VaultButtonVariant.ghost,
                icon: Icons.merge_type_rounded,
                onPressed: _busy ? () {} : _importMerge,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<String?> _askPassword(BuildContext context, {required String title}) async {
  final l = AppLocalizations.of(context);
  final c = TextEditingController();
  final result = await showDialog<String?>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: c,
        obscureText: true,
        decoration: InputDecoration(labelText: l.t('backupPassword')),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l.t('cancel'))),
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
