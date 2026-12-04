import 'dart:convert';

import 'package:flutter/painting.dart';

/// One work from `assets/bundles/index.json` (written by
/// `rag/kindlify_sync.py` in WorldLibraryProject).
///
/// `author` and `cover` are optional: older indexes do not have them, and a
/// work without a generated cover gets a typographic one in the app.
class CatalogEntry {
  const CatalogEntry({
    required this.asset,
    required this.slug,
    required this.label,
    this.sourceLanguage = '',
    this.author,
    this.cover,
  });

  factory CatalogEntry.fromJson(Map<String, dynamic> json) {
    final asset = json['asset'] as String;
    String? text(String key) {
      final v = json[key];
      return v is String && v.trim().isNotEmpty ? v.trim() : null;
    }

    return CatalogEntry(
      asset: asset,
      slug: text('slug') ?? asset.replaceAll('_', '-'),
      label: text('label') ?? asset,
      sourceLanguage: text('sourceLanguage') ?? '',
      author: text('author'),
      cover: text('cover'),
    );
  }

  /// Bundle asset name without extension (`zh_daodejing`).
  final String asset;

  /// Book key in the app database (`zh-daodejing`).
  final String slug;
  final String label;

  /// ISO code of the original language (`grc`, `lat`, `pi`, …).
  final String sourceLanguage;
  final String? author;

  /// Cover file name inside `assets/covers/`, e.g. `zh_daodejing.webp`.
  final String? cover;

  String? get coverAsset => cover == null ? null : 'assets/covers/$cover';

  /// Parses the whole index; returns an empty list for anything malformed.
  static List<CatalogEntry> parseIndex(String source) {
    final index = jsonDecode(source);
    if (index is! Map<String, dynamic>) return const [];
    final bundles = index['bundles'];
    if (bundles is! List) return const [];
    return [
      for (final e in bundles)
        if (e is Map<String, dynamic> && e['asset'] is String)
          CatalogEntry.fromJson(e),
    ];
  }
}

/// Czech names of the original languages in the corpus.
const languageNames = {
  'grc': 'řečtina',
  'lat': 'latina',
  'pi': 'pálí',
  'sa': 'sanskrt',
  'zh': 'čínština',
  'lzh': 'klasická čínština',
  'de': 'němčina',
  'ang': 'staroangličtina',
  'non': 'staroseverština',
  'ae': 'avestština',
  'egy': 'egyptština',
  'he': 'hebrejština',
  'ar': 'arabština',
  'en': 'angličtina',
};

String languageName(String code) => languageNames[code] ?? code;

/// Title-band colour per original language; matches the palettes the cover
/// images are generated with (`rag/cover_prompts.py`).
Color languageColor(String code) => switch (code) {
  'grc' => const Color(0xFF9C3D25), // terracotta
  'lat' => const Color(0xFF4E2A5A), // imperial purple
  'pi' => const Color(0xFF7A2E2A), // maroon
  'sa' => const Color(0xFF2E3A6E), // indigo
  'zh' || 'lzh' => const Color(0xFFB0302A), // vermilion
  'ang' => const Color(0xFF45563A), // moss
  'non' => const Color(0xFF34495E), // slate
  'de' => const Color(0xFF2F4A3A), // dark green
  'ae' => const Color(0xFF1F4E79), // lapis
  'egy' => const Color(0xFF1C6B6B), // turquoise
  _ => const Color(0xFF4A4038),
};

/// Lower-case, without diacritics — so "tao te ting" finds "Tao te ťing".
String foldForSearch(String s) {
  final buf = StringBuffer();
  for (final ch in s.toLowerCase().runes) {
    final c = String.fromCharCode(ch);
    buf.write(_fold[c] ?? c);
  }
  return buf.toString();
}

const _foldGroups = {
  'a': 'áàâäãåā',
  'c': 'čćç',
  'd': 'ďḍ',
  'e': 'éèêëěē',
  'h': 'ḥ',
  'i': 'íìîïī',
  'l': 'ľĺ',
  'm': 'ṃ',
  'n': 'ňńñṇ',
  'o': 'óòôöõō',
  'r': 'řŕ',
  's': 'šśṣ',
  't': 'ťṭ',
  'u': 'úùûüůū',
  'y': 'ýÿ',
  'z': 'žź',
  'α': 'ά',
  'ε': 'έ',
  'η': 'ή',
  'ι': 'ίϊΐ',
  'ο': 'ό',
  'υ': 'ύϋΰ',
  'ω': 'ώ',
};

final Map<String, String> _fold = {
  for (final MapEntry(key: base, value: marked) in _foldGroups.entries)
    for (final c in marked.split('')) c: base,
};
