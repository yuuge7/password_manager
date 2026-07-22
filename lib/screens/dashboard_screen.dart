import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:go_router/go_router.dart';

import '../l10n/app_localizations.dart';
import '../models/vault_entry.dart';
import '../vault/vault_notifier.dart';
import 'password_generator_screen.dart';
import 'settings_screen.dart';

enum SortMode { recentlyUsed, alphabetical, recentlyAdded, favoritesFirst }

String sortModeLabel(AppLocalizations l, SortMode mode) {
  return switch (mode) {
    SortMode.recentlyUsed => l.t('sortRecentlyUsed'),
    SortMode.alphabetical => l.t('sortAlphabetical'),
    SortMode.recentlyAdded => l.t('sortRecentlyAdded'),
    SortMode.favoritesFirst => l.t('sortFavoritesFirst'),
  };
}

class VaultDashboardScreen extends ConsumerStatefulWidget {
  const VaultDashboardScreen({super.key});

  @override
  ConsumerState<VaultDashboardScreen> createState() => _VaultDashboardScreenState();
}

class _VaultDashboardScreenState extends ConsumerState<VaultDashboardScreen> {
  int _tab = 0;
  final _search = TextEditingController();
  String _query = '';
  String _category = 'all';
  String? _tag;
  SortMode _sort = SortMode.recentlyUsed;

  static const _categories = [
    'all',
    'favorites',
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

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<VaultEntry> _sorted(List<VaultEntry> list, SortMode mode) {
    // Original index is the final tie-breaker so ordering stays stable for
    // entries that compare equal (e.g. both missing a timestamp).
    int recency(VaultEntry a, VaultEntry b) {
      final am = a.lastOpened?.millisecondsSinceEpoch ?? -1;
      final bm = b.lastOpened?.millisecondsSinceEpoch ?? -1;
      return bm.compareTo(am);
    }

    final indexed = list.asMap().entries.toList(growable: false);
    indexed.sort((a, b) {
      final int primary;
      switch (mode) {
        case SortMode.recentlyUsed:
          primary = recency(a.value, b.value);
        case SortMode.alphabetical:
          primary = a.value.title.toLowerCase().compareTo(b.value.title.toLowerCase());
        case SortMode.recentlyAdded:
          final am = a.value.createdAt?.millisecondsSinceEpoch ?? -1;
          final bm = b.value.createdAt?.millisecondsSinceEpoch ?? -1;
          primary = bm.compareTo(am);
        case SortMode.favoritesFirst:
          if (a.value.favorite != b.value.favorite) {
            primary = a.value.favorite ? -1 : 1;
          } else {
            primary = recency(a.value, b.value);
          }
      }
      if (primary != 0) return primary;
      return a.key.compareTo(b.key);
    });
    return indexed.map((e) => e.value).toList(growable: false);
  }

  List<VaultEntry> _filtered(List<VaultEntry> all, String? tag) {
    var list = all;
    if (_category == 'favorites') {
      list = list.where((e) => e.favorite).toList();
    } else if (_category != 'all') {
      final synonyms = <String, List<String>>{
        'Social': ['Social'],
        'Work': ['Work', 'Munca'],
        'Banking': ['Banking', 'Bancar'],
        'Shopping': ['Shopping', 'Cumparaturi'],
        'Streaming': ['Streaming'],
        'Gaming': ['Gaming', 'Jocuri'],
        'Finance': ['Finance', 'Finante'],
        'Email': ['Email'],
        'Developer': ['Developer', 'Dezvoltare'],
        'Education': ['Education', 'Educatie'],
        'Health': ['Health', 'Sanatate'],
        'Travel': ['Travel', 'Calatorii'],
        'Utilities': ['Utilities', 'Utilitati'],
      };
      final accepted = synonyms[_category] ?? <String>[_category];
      list = list.where((e) => accepted.contains(e.category)).toList();
    }
    if (tag != null) {
      list = list.where((e) => e.tags.contains(tag)).toList();
    }
    if (_query.trim().isEmpty) return _sorted(list.toList(), _sort);
    final q = _query.toLowerCase();
    final out = list
        .where(
          (e) =>
              e.title.toLowerCase().contains(q) ||
              e.username.toLowerCase().contains(q) ||
              e.category.toLowerCase().contains(q) ||
              e.tags.any((t) => t.toLowerCase().contains(q)),
        )
        .toList();
    return _sorted(out, _sort);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final vault = ref.watch(vaultNotifierProvider);
    if (vault.phase != VaultPhase.unlocked) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.go('/unlock');
      });
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final entries = ref.watch(vaultEntriesProvider);
    final allTags = <String>{for (final e in entries) ...e.tags}.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    // Ignore a selected tag that no longer exists (e.g. its last entry was
    // deleted) so the filter can't strand the list in an empty state.
    final effectiveTag = (_tag != null && allTags.contains(_tag)) ? _tag : null;
    final filtered = _filtered(entries, effectiveTag);

    return Scaffold(
      extendBody: true,
      floatingActionButton: _tab == 0
          ? FloatingActionButton.large(
              onPressed: () => context.push('/add'),
              tooltip: l.t('addEntry'),
              child: const Icon(Icons.add_rounded),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        height: 72,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          NavigationDestination(
            icon: Icon(Icons.shield_outlined),
            selectedIcon: Icon(Icons.shield_rounded),
            label: l.t('vault'),
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_awesome_outlined),
            selectedIcon: Icon(Icons.auto_awesome_rounded),
            label: l.t('generator'),
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: l.t('settings'),
          ),
        ],
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        child: switch (_tab) {
          0 => _VaultHomeBody(
              key: const ValueKey('vault'),
              search: _search,
              onSearchChanged: (v) => setState(() {
                _query = v;
              }),
              category: _category,
              onCategory: (c) => setState(() => _category = c),
              categories: _categories,
              tag: effectiveTag,
              onTag: (t) => setState(() => _tag = t),
              allTags: allTags,
              sort: _sort,
              onSort: (m) => setState(() => _sort = m),
              entries: filtered,
            ),
          1 => const PasswordGeneratorScreen(embedded: true, key: ValueKey('gen')),
          2 => const SettingsScreen(embedded: true, key: ValueKey('settings')),
          _ => const SizedBox.shrink(),
        },
      ),
    );
  }
}

class _VaultHomeBody extends ConsumerWidget {
  const _VaultHomeBody({
    super.key,
    required this.search,
    required this.onSearchChanged,
    required this.category,
    required this.onCategory,
    required this.categories,
    required this.tag,
    required this.onTag,
    required this.allTags,
    required this.sort,
    required this.onSort,
    required this.entries,
  });

  final TextEditingController search;
  final ValueChanged<String> onSearchChanged;
  final String category;
  final ValueChanged<String> onCategory;
  final List<String> categories;
  final String? tag;
  final ValueChanged<String?> onTag;
  final List<String> allTags;
  final SortMode sort;
  final ValueChanged<SortMode> onSort;
  final List<VaultEntry> entries;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return CustomScrollView(
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      slivers: [
        SliverToBoxAdapter(
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l.t('yourVault'),
                      style: theme.textTheme.headlineLarge,
                    ),
                  ),
                  PopupMenuButton<SortMode>(
                    tooltip: l.t('sort'),
                    initialValue: sort,
                    onSelected: onSort,
                    icon: Icon(Icons.swap_vert_rounded, color: scheme.onSurfaceVariant),
                    itemBuilder: (context) => [
                      for (final mode in SortMode.values)
                        CheckedPopupMenuItem<SortMode>(
                          value: mode,
                          checked: mode == sort,
                          child: Text(sortModeLabel(l, mode)),
                        ),
                    ],
                  ),
                  IconButton(
                    tooltip: l.t('securityOverview'),
                    onPressed: () => context.push('/stats'),
                    icon: Icon(Icons.insights_outlined, color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: scheme.shadow.withValues(alpha: 0.06),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: TextField(
                controller: search,
                onChanged: onSearchChanged,
                textInputAction: TextInputAction.search,
                style: theme.textTheme.bodyLarge,
                decoration: InputDecoration(
                  hintText: l.t('searchEntries'),
                  border: InputBorder.none,
                  prefixIcon: Icon(Icons.search_rounded, color: scheme.onSurfaceVariant),
                  suffixIcon: search.text.trim().isEmpty
                      ? null
                      : IconButton(
                          tooltip: l.t('clear'),
                          onPressed: () {
                            search.clear();
                            onSearchChanged('');
                          },
                          icon: Icon(Icons.close_rounded, color: scheme.onSurfaceVariant),
                        ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                  hintStyle: theme.textTheme.bodyLarge?.copyWith(
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.65),
                  ),
                ),
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SizedBox(
            height: 62,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
              itemCount: categories.length,
              itemBuilder: (context, index) {
                final c = categories[index];
                final selected = category == c;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    showCheckmark: false,
                    selected: selected,
                    label: Text(
                      switch (c) {
                        'all' => l.t('all'),
                        'favorites' => l.t('favorites'),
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
                        _ => c,
                      },
                    ),
                    onSelected: (_) => onCategory(c),
                  ),
                );
              },
            ),
          ),
        ),
        if (allTags.isNotEmpty)
          SliverToBoxAdapter(
            child: SizedBox(
              height: 52,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                itemCount: allTags.length,
                itemBuilder: (context, index) {
                  final t = allTags[index];
                  final selected = tag == t;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      showCheckmark: false,
                      selected: selected,
                      avatar: Icon(
                        Icons.tag_rounded,
                        size: 18,
                        color: selected
                            ? scheme.onSecondaryContainer
                            : scheme.onSurfaceVariant,
                      ),
                      label: Text(t),
                      // Tapping the active tag again clears the tag filter.
                      onSelected: (_) => onTag(selected ? null : t),
                    ),
                  );
                },
              ),
            ),
          ),
        if (entries.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.inbox_outlined, size: 56, color: scheme.onSurfaceVariant),
                    const SizedBox(height: 16),
                    Text(
                      l.t('noEntriesMatch'),
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l.t('tryAnotherSearch'),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
            sliver: SliverList.separated(
              itemCount: entries.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final e = entries[index];
                return _EntryCard(entry: e);
              },
            ),
          ),
      ],
    );
  }
}

class _EntryCard extends ConsumerWidget {
  const _EntryCard({required this.entry});

  final VaultEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Slidable(
      key: ValueKey(entry.id),
      endActionPane: ActionPane(
        motion: const DrawerMotion(),
        extentRatio: 0.42,
        children: [
          SlidableAction(
            onPressed: (_) => context.push('/edit', extra: entry),
            backgroundColor: scheme.secondaryContainer,
            foregroundColor: scheme.onSecondaryContainer,
            icon: Icons.edit_outlined,
            label: AppLocalizations.of(context).t('edit'),
            borderRadius: BorderRadius.circular(20),
          ),
          SlidableAction(
            onPressed: (_) {
              ref.read(vaultNotifierProvider.notifier).removeEntry(entry.id);
            },
            backgroundColor: scheme.errorContainer,
            foregroundColor: scheme.onErrorContainer,
            icon: Icons.delete_outline_rounded,
            label: AppLocalizations.of(context).t('delete'),
            borderRadius: BorderRadius.circular(20),
          ),
        ],
      ),
      child: Material(
        color: scheme.surfaceContainerHigh.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push('/details', extra: entry),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Hero(
                  tag: 'entry-icon-${entry.id}',
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(entry.icon, color: scheme.primary, size: 28),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              entry.title,
                              style: theme.textTheme.titleMedium,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          IconButton(
                            tooltip: entry.favorite
                                ? AppLocalizations.of(context).t('removeFavorite')
                                : AppLocalizations.of(context).t('addFavorite'),
                            onPressed: () =>
                                ref.read(vaultNotifierProvider.notifier).toggleFavorite(entry.id),
                            icon: Icon(
                              entry.favorite ? Icons.star_rounded : Icons.star_outline_rounded,
                              color: entry.favorite ? scheme.secondary : scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        entry.isSecret ? AppLocalizations.of(context).t('typeSecret') : entry.username,
                        style: theme.textTheme.bodyMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '••••••••••',
                        style: theme.textTheme.bodyLarge?.copyWith(
                          letterSpacing: 2,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
