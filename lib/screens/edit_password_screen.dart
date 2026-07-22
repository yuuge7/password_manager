import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../l10n/app_localizations.dart';
import '../models/vault_entry.dart';
import '../vault/vault_notifier.dart';
import '../widgets/vault_button.dart';
import '../widgets/vault_text_field.dart';

class EditPasswordScreen extends ConsumerStatefulWidget {
  const EditPasswordScreen({super.key, this.entry});

  final VaultEntry? entry;

  @override
  ConsumerState<EditPasswordScreen> createState() => _EditPasswordScreenState();
}

class _EditPasswordScreenState extends ConsumerState<EditPasswordScreen> {
  bool _favorite = false;
  late String _category;
  late String _type;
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

  late TextEditingController _title;
  late TextEditingController _url;
  late TextEditingController _username;
  late TextEditingController _password;
  late TextEditingController _notes;
  late TextEditingController _tags;
  late String _id;
  DateTime? _createdAt;
  DateTime? _lastOpened;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    final e = widget.entry;
    if (e == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.pop();
      });
      _title = TextEditingController();
      _url = TextEditingController();
      _username = TextEditingController();
      _password = TextEditingController();
      _notes = TextEditingController();
      _tags = TextEditingController();
      _category = 'Work';
      _type = VaultEntry.typeLogin;
      _id = '';
      return;
    }
    _ready = true;
    _id = e.id;
    _createdAt = e.createdAt;
    _lastOpened = e.lastOpened;
    _favorite = e.favorite;
    _category = e.category;
    _type = e.type;
    _title = TextEditingController(text: e.title);
    _url = TextEditingController(text: e.website ?? '');
    _username = TextEditingController(text: e.username);
    _password = TextEditingController(text: e.password);
    _notes = TextEditingController(text: e.notes ?? '');
    _tags = TextEditingController(text: e.tags.join(', '));
  }

  @override
  void dispose() {
    _title.dispose();
    _url.dispose();
    _username.dispose();
    _password.dispose();
    _notes.dispose();
    _tags.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_ready) return;
    final isSecret = _type == VaultEntry.typeSecret;
    final tagList = _tags.text
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    await ref.read(vaultNotifierProvider.notifier).updateEntry(
          VaultEntry(
            id: _id,
            title: _title.text.isEmpty ? 'Untitled' : _title.text,
            username: isSecret ? '' : _username.text,
            password: _password.text,
            website: isSecret || _url.text.isEmpty ? null : _url.text,
            notes: _notes.text.isEmpty ? null : _notes.text,
            category: _category,
            tags: tagList,
            favorite: _favorite,
            iconName: isSecret ? 'pin' : VaultEntry.iconNameForCategory(_category),
            lastOpened: _lastOpened,
            createdAt: _createdAt,
            type: _type,
          ),
        );
    if (!mounted) return;
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const Scaffold(body: SizedBox.shrink());
    }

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
        title: Text(isSecret ? l.t('editSecret') : l.t('editEntry'), style: theme.textTheme.titleLarge),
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
                controller: _title,
                prefixIcon: Icons.title_rounded,
              ),
              const SizedBox(height: 16),
              if (!isSecret) ...[
                VaultTextField(
                  label: 'Website',
                  controller: _url,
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
                controller: _tags,
                prefixIcon: Icons.label_outline_rounded,
              ),
              const SizedBox(height: 16),
              VaultTextField(
                label: l.t('notes'),
                controller: _notes,
                prefixIcon: Icons.notes_rounded,
                maxLines: 4,
                minLines: 2,
              ),
              const SizedBox(height: 28),
              VaultButton(text: isSecret ? l.t('saveSecret') : l.t('saveChanges'), onPressed: _save),
            ],
          ),
        ),
      ),
    );
  }
}
