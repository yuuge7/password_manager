import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:uuid/uuid.dart';

import '../l10n/app_localizations.dart';
import '../models/vault_entry.dart';
import '../vault/vault_notifier.dart';
import '../widgets/vault_button.dart';
import '../widgets/vault_text_field.dart';

class AddPasswordScreen extends ConsumerStatefulWidget {
  const AddPasswordScreen({super.key});

  @override
  ConsumerState<AddPasswordScreen> createState() => _AddPasswordScreenState();
}

class _AddPasswordScreenState extends ConsumerState<AddPasswordScreen> {
  bool _favorite = false;
  String _type = VaultEntry.typeLogin;
  String _category = 'Social';
  final _categories = [
    'Social',
    'Work',
    'Banking',
    'Shopping',
    'Streaming',
    'Gaming',
    'Finance',
    'Email',
    'Developer',
    'Education',
    'Health',
    'Travel',
    'Utilities',
  ];

  final _title = TextEditingController();
  final _website = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _notes = TextEditingController();
  final _tags = TextEditingController();

  @override
  void dispose() {
    _title.dispose();
    _website.dispose();
    _username.dispose();
    _password.dispose();
    _notes.dispose();
    _tags.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final id = const Uuid().v4();
    final isSecret = _type == VaultEntry.typeSecret;
    final tagList = _tags.text
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    await ref.read(vaultNotifierProvider.notifier).addEntry(
          VaultEntry(
            id: id,
            title: _title.text.isEmpty ? 'Untitled' : _title.text,
            username: isSecret ? '' : _username.text,
            password: _password.text.isEmpty && !isSecret ? 'changeme' : _password.text,
            website: isSecret || _website.text.isEmpty ? null : _website.text,
            notes: _notes.text.isEmpty ? null : _notes.text,
            category: _category,
            tags: tagList,
            favorite: _favorite,
            iconName: isSecret ? 'pin' : VaultEntry.iconNameForCategory(_category),
            createdAt: DateTime.now().toUtc(),
            type: _type,
          ),
        );
    if (!mounted) return;
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isSecret = _type == VaultEntry.typeSecret;

    String localizedCategory(String cat) {
      return switch (cat) {
        'Social' => l.t('social'),
        'Work' => l.t('work'),
        'Banking' => l.t('banking'),
        'Shopping' => l.t('shopping'),
        'Streaming' => l.t('streaming'),
        'Gaming' => l.t('gaming'),
        'Finance' => l.t('finance'),
        'Email' => l.t('email'),
        'Developer' => l.t('developer'),
        'Education' => l.t('education'),
        'Health' => l.t('health'),
        'Travel' => l.t('travel'),
        'Utilities' => l.t('utilities'),
        _ => cat,
      };
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(isSecret ? l.t('newSecret') : l.t('newEntry'), style: theme.textTheme.titleLarge),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            tooltip: l.t('favorites'),
            icon: Icon(
              _favorite ? Icons.star_rounded : Icons.star_outline_rounded,
              color: _favorite ? scheme.secondary : scheme.onSurfaceVariant,
            ),
            onPressed: () => setState(() => _favorite = !_favorite),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<String>(
                segments: [
                  ButtonSegment(
                    value: VaultEntry.typeLogin,
                    label: Text(l.t('typeLogin')),
                    icon: const Icon(Icons.person_outline_rounded),
                  ),
                  ButtonSegment(
                    value: VaultEntry.typeSecret,
                    label: Text(l.t('typeSecret')),
                    icon: const Icon(Icons.pin_rounded),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: (s) => setState(() => _type = s.first),
              ),
              const SizedBox(height: 20),
              VaultTextField(
                label: l.t('title'),
                hint: isSecret ? 'ex: Card PIN' : 'ex: Google',
                controller: _title,
                prefixIcon: Icons.title_rounded,
              ),
              const SizedBox(height: 16),
              if (!isSecret) ...[
                VaultTextField(
                  label: 'Website',
                  hint: 'https://…',
                  controller: _website,
                  prefixIcon: Icons.link_rounded,
                ),
                const SizedBox(height: 16),
                VaultTextField(
                  label: l.t('usernameOrEmail'),
                  controller: _username,
                  prefixIcon: Icons.person_outline_rounded,
                ),
                const SizedBox(height: 16),
              ],
              VaultTextField(
                label: isSecret ? l.t('secretValue') : l.t('password'),
                isPassword: true,
                controller: _password,
                prefixIcon: isSecret ? Icons.pin_outlined : Icons.key_outlined,
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: VaultButton(
                  text: l.t('generateSecurePassword'),
                  variant: VaultButtonVariant.ghost,
                  icon: Icons.auto_awesome_rounded,
                  onPressed: () async {
                    final pwd = await context.push<String>('/generator');
                    if (pwd != null && mounted) _password.text = pwd;
                  },
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l.t('category'),
                style: theme.textTheme.labelMedium?.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _categories.map((cat) {
                  final selected = _category == cat;
                  return FilterChip(
                    selected: selected,
                    label: Text(localizedCategory(cat)),
                    onSelected: (_) => setState(() => _category = cat),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              VaultTextField(
                label: l.t('tags'),
                hint: 'work, email (comma separated)',
                controller: _tags,
                prefixIcon: Icons.label_outline_rounded,
              ),
              const SizedBox(height: 16),
              VaultTextField(
                label: l.t('notes'),
                hint: 'Optional notes',
                controller: _notes,
                prefixIcon: Icons.notes_rounded,
                maxLines: 4,
                minLines: 2,
              ),
              const SizedBox(height: 28),
              VaultButton(text: isSecret ? l.t('saveSecret') : l.t('saveEntry'), onPressed: _save),
            ],
          ),
        ),
      ),
    );
  }
}
