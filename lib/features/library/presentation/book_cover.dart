import 'package:flutter/material.dart';

import '../domain/catalog_entry.dart';

/// A book cover: the generated woodcut image (when the work has one) with a
/// title band typeset by Flutter, or a purely typographic cover in the
/// language colour. The image never carries text — diacritics, Greek and
/// Pali would come out garbled from the image model.
class BookCover extends StatelessWidget {
  const BookCover({
    super.key,
    required this.title,
    required this.language,
    this.author,
    this.coverAsset,
    this.downloaded = false,
    this.onTap,
  });

  final String title;
  final String language;
  final String? author;
  final String? coverAsset;
  final bool downloaded;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = languageColor(language);
    final theme = Theme.of(context);
    final subtitle = [
      if (author != null) author!,
      if (language.isNotEmpty) languageName(language),
    ].join(' · ');

    final band = Container(
      width: double.infinity,
      color: color,
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              height: 1.15,
            ),
          ),
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: Colors.white.withValues(alpha: 0.85),
              ),
            ),
          ],
        ],
      ),
    );

    final typographic = Container(
      color: Color.alphaBlend(
        color.withValues(alpha: 0.12),
        const Color(0xFFF3ECDF),
      ),
      alignment: Alignment.center,
      child: Icon(
        Icons.auto_stories_outlined,
        size: 40,
        color: color.withValues(alpha: 0.45),
      ),
    );

    final image = coverAsset == null
        ? typographic
        : Image.asset(
            coverAsset!,
            fit: BoxFit.cover,
            width: double.infinity,
            errorBuilder: (_, _, _) => typographic,
          );

    return Semantics(
      button: onTap != null,
      label: subtitle.isEmpty ? title : '$title, $subtitle',
      excludeSemantics: true,
      child: Card(
        clipBehavior: Clip.antiAlias,
        margin: EdgeInsets.zero,
        elevation: 1,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Column(
                children: [
                  Expanded(child: image),
                  band,
                ],
              ),
              if (downloaded)
                Positioned(
                  top: 6,
                  right: 6,
                  child: CircleAvatar(
                    radius: 12,
                    backgroundColor: color,
                    child: const Icon(
                      Icons.check,
                      size: 14,
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
