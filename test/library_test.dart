import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kindlify/features/library/domain/catalog_entry.dart';
import 'package:kindlify/features/library/presentation/book_cover.dart';
import 'package:kindlify/features/library/presentation/library_screen.dart';
import 'package:kindlify/l10n/app_localizations.dart';

const _catalog = [
  CatalogEntry(
    asset: 'zh_daodejing',
    slug: 'zh-daodejing',
    label: "Tao te ťing — Lao-c'",
    sourceLanguage: 'zh',
    cover: 'zh_daodejing.webp',
  ),
  CatalogEntry(
    asset: 'grc_homer_iliad',
    slug: 'grc-homer-iliad',
    label: 'Ílias',
    sourceLanguage: 'grc',
    author: 'Homér',
  ),
  CatalogEntry(
    asset: 'lat_vergil_aeneid',
    slug: 'lat-vergil-aeneid',
    label: 'Aeneis',
    sourceLanguage: 'lat',
    author: 'Vergilius',
  ),
];

Future<void> pumpLibrary(WidgetTester tester) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        localBooksProvider.overrideWith((ref) async => []),
        bundledBooksProvider.overrideWith((ref) async => _catalog),
      ],
      child: const MaterialApp(
        locale: Locale('cs'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: LibraryScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('CatalogEntry', () {
    test('parses index with and without the new optional fields', () {
      final entries = CatalogEntry.parseIndex('''
        {"bundles": [
          {"asset": "analects", "slug": "analects", "label": "Hovory", "sourceLanguage": "zh"},
          {"asset": "grc_x", "label": "X", "author": "Homér", "cover": "grc_x.webp"},
          {"label": "no asset"},
          "garbage"
        ]}''');
      expect(entries.map((e) => e.asset), ['analects', 'grc_x']);
      expect(entries[0].cover, isNull);
      expect(entries[0].coverAsset, isNull);
      expect(entries[1].slug, 'grc-x');
      expect(entries[1].author, 'Homér');
      expect(entries[1].coverAsset, 'assets/covers/grc_x.webp');
    });

    test('malformed index gives an empty list', () {
      expect(CatalogEntry.parseIndex('[]'), isEmpty);
      expect(CatalogEntry.parseIndex('{"bundles": 3}'), isEmpty);
    });

    test('search folding ignores case and diacritics', () {
      expect(foldForSearch('Tao te ťing'), 'tao te ting');
      expect(foldForSearch('Ílias'), 'ilias');
      expect(foldForSearch('Dīgha Nikāya'), 'digha nikaya');
      expect(foldForSearch('Ἰλιάς').contains('α'), isTrue);
    });

    test('every corpus language has a Czech name', () {
      for (final code in [
        'grc',
        'lat',
        'pi',
        'sa',
        'lzh',
        'zh',
        'de',
        'ang',
        'non',
        'ae',
        'egy',
      ]) {
        expect(languageName(code), isNot(code));
      }
    });
  });

  testWidgets('BookCover falls back to a typographic cover', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SizedBox(
          width: 160,
          height: 240,
          child: BookCover(
            title: 'Ílias',
            author: 'Homér',
            language: 'grc',
            coverAsset: 'assets/covers/missing.webp',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Ílias'), findsOneWidget);
    expect(find.text('Homér · řečtina'), findsOneWidget);
    expect(find.byIcon(Icons.auto_stories_outlined), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('library shows a cover grid and filters it', (tester) async {
    await pumpLibrary(tester);
    expect(find.byType(BookCover), findsNWidgets(3));
    expect(find.text('Knihovna'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('library-search')), 'vergil');
    await tester.pumpAndSettle();
    expect(find.byType(BookCover), findsOneWidget);
    expect(find.text('Aeneis'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('library-search')),
      'tao te ting',
    );
    await tester.pumpAndSettle();
    expect(find.text("Tao te ťing — Lao-c'"), findsOneWidget);

    await tester.enterText(find.byKey(const Key('library-search')), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('Nic nenalezeno'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('library-search')), '');
    await tester.tap(find.text('řečtina 1'));
    await tester.pumpAndSettle();
    expect(find.byType(BookCover), findsOneWidget);
    expect(find.text('Ílias'), findsOneWidget);
  });
}
