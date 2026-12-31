import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/database/app_database.dart';
import '../../reader/data/bundle_loader.dart';
import '../../reader/domain/reader_notifier.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/catalog_entry.dart';
import 'book_cover.dart';

part 'library_screen.g.dart';

@riverpod
Future<List<Book>> localBooks(Ref ref) {
  return ref.watch(appDatabaseProvider).allBooks();
}

/// The two hand-written demos — the fallback when `index.json` is missing
/// or unreadable. The book slug is the asset name with hyphens.
const _fallbackBundles = [
  CatalogEntry(
    asset: 'dao_de_jing',
    slug: 'dao-de-jing',
    label: 'Tao Te Ťing',
    sourceLanguage: 'zh',
  ),
  CatalogEntry(
    asset: 'analects',
    slug: 'analects',
    label: 'Hovory (Konfucius)',
    sourceLanguage: 'zh',
  ),
];

/// Works shipped as Flutter assets, from `assets/bundles/index.json`
/// (written by `rag/kindlify_sync.py` in WorldLibraryProject) — new works
/// from the library show up without touching Dart.
final bundledBooksProvider = FutureProvider<List<CatalogEntry>>((ref) async {
  try {
    final entries = CatalogEntry.parseIndex(
      await rootBundle.loadString('assets/bundles/index.json'),
    );
    return entries.isEmpty ? _fallbackBundles : entries;
  } catch (_) {
    return _fallbackBundles;
  }
});

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    // Listen to the controller, not onChanged, so programmatic changes
    // (clear button, tests) filter the grid too.
    _search.addListener(() {
      if (_search.text != _query) setState(() => _query = _search.text);
    });
  }

  String? _language;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final booksAsync = ref.watch(localBooksProvider);
    final catalog = ref.watch(bundledBooksProvider).value ?? _fallbackBundles;

    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context).appTitle),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(64),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              key: const Key('library-search'),
              controller: _search,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: AppLocalizations.of(context).librarySearchHint,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: AppLocalizations.of(context).navClear,
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _search.clear();
                        },
                      ),
                isDense: true,
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(28),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
        ),
      ),
      body: booksAsync.when(
        data: (books) => _buildLibrary(context, books, catalog),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Text(AppLocalizations.of(context).errorMessage('$e')),
        ),
      ),
    );
  }

  bool _matches(String title, String? author, String language) {
    if (_language != null && language != _language) return false;
    if (_query.trim().isEmpty) return true;
    final q = foldForSearch(_query.trim());
    return foldForSearch(title).contains(q) ||
        (author != null && foldForSearch(author).contains(q));
  }

  bool _matchesEntry(CatalogEntry? e) =>
      e != null && _matches(e.label, e.author, e.sourceLanguage);

  Widget _buildLibrary(
    BuildContext context,
    List<Book> books,
    List<CatalogEntry> catalog,
  ) {
    final bySlug = {for (final e in catalog) e.slug: e};
    final downloadedSlugs = {for (final b in books) b.slug};
    final mine = [
      for (final b in books)
        if (_matches(b.title, bySlug[b.slug]?.author, b.sourceLanguage) ||
            _matchesEntry(bySlug[b.slug]))
          b,
    ];
    final rest = [
      for (final e in catalog)
        if (!downloadedSlugs.contains(e.slug) &&
            _matches(e.label, e.author, e.sourceLanguage))
          e,
    ];
    final languages = _languageCounts(catalog);

    const grid = SliverGridDelegateWithMaxCrossAxisExtent(
      maxCrossAxisExtent: 180,
      childAspectRatio: 2 / 3,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
    );
    const pad = EdgeInsets.symmetric(horizontal: 16);

    return CustomScrollView(
      slivers: [
        if (languages.length > 1)
          SliverToBoxAdapter(
            child: SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _languageChip(null, AppLocalizations.of(context).libraryAll, catalog.length),
                  for (final (code, n) in languages)
                    _languageChip(code, languageName(code), n),
                ],
              ),
            ),
          ),
        if (mine.isNotEmpty) ...[
          _header(context, AppLocalizations.of(context).libraryMyBooks),
          SliverPadding(
            padding: pad,
            sliver: SliverGrid.builder(
              gridDelegate: grid,
              itemCount: mine.length,
              itemBuilder: (context, i) {
                final b = mine[i];
                final e = bySlug[b.slug];
                return BookCover(
                  key: ValueKey('mine-${b.slug}'),
                  title: b.title,
                  author: e?.author,
                  language: b.sourceLanguage,
                  coverAsset: e?.coverAsset,
                  downloaded: true,
                  onTap: () => _open(b.slug),
                );
              },
            ),
          ),
        ],
        _header(
          context,
          books.isEmpty
              ? AppLocalizations.of(context).libraryTitle
              : AppLocalizations.of(context).libraryMoreWorks,
          trailing: '${rest.length}',
        ),
        if (rest.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Text(
                AppLocalizations.of(context).libraryNoResults,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: pad,
            sliver: SliverGrid.builder(
              gridDelegate: grid,
              itemCount: rest.length,
              itemBuilder: (context, i) {
                final e = rest[i];
                return BookCover(
                  key: ValueKey('catalog-${e.asset}'),
                  title: e.label,
                  author: e.author,
                  language: e.sourceLanguage,
                  coverAsset: e.coverAsset,
                  onTap: () => _loadBundled(e),
                );
              },
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }

  /// Languages present in the catalog, most works first.
  List<(String, int)> _languageCounts(List<CatalogEntry> catalog) {
    final counts = <String, int>{};
    for (final e in catalog) {
      if (e.sourceLanguage.isEmpty) continue;
      counts[e.sourceLanguage] = (counts[e.sourceLanguage] ?? 0) + 1;
    }
    return [for (final MapEntry(:key, :value) in counts.entries) (key, value)]
      ..sort((a, b) => b.$2.compareTo(a.$2));
  }

  Widget _languageChip(String? code, String label, int count) {
    return Padding(
      padding: const EdgeInsets.only(right: 8, top: 4, bottom: 8),
      child: ChoiceChip(
        label: Text('$label $count'),
        selected: _language == code,
        onSelected: (_) => setState(() => _language = code),
      ),
    );
  }

  Widget _header(BuildContext context, String title, {String? trailing}) {
    final theme = Theme.of(context);
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Row(
          children: [
            Expanded(child: Text(title, style: theme.textTheme.titleMedium)),
            if (trailing != null)
              Text(
                trailing,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Drops the search focus before leaving: a field that stays focused
  /// under the reader route keeps a stale text-input connection, and the
  /// keyboard would pop up again on return.
  void _open(String slug) {
    FocusManager.instance.primaryFocus?.unfocus();
    context.push('/reader/$slug');
  }

  Future<void> _loadBundled(CatalogEntry entry) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    messenger.showSnackBar(
      SnackBar(
        content: Text(l10n.libraryLoadingBook(entry.label)),
        duration: const Duration(seconds: 10),
      ),
    );
    try {
      await ref.read(bundleLoaderProvider).loadFromAssets(entry.asset);
      ref.invalidate(localBooksProvider);
      messenger.hideCurrentSnackBar();
      if (mounted) _open(entry.slug);
    } catch (e) {
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(SnackBar(content: Text(l10n.errorMessage('$e'))));
    }
  }
}
