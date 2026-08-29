import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/constants.dart';
import '../../../models/book.dart';
import '../../../services/firestore_service.dart';
import '../../../utils/icon_map.dart';

/// Callback types for suggestion interactions.
typedef OnSuggestionTap = void Function(String text);
typedef OnCategoryTap = void Function(String genre);

/// Live search suggestions shown while the user types.
/// Combines book title suggestions, author suggestions, and category matches.
class SearchSuggestions extends StatelessWidget {
  const SearchSuggestions({
    super.key,
    required this.query,
    required this.onSuggestionTap,
    required this.onCategoryTap,
  });

  final String query;
  final OnSuggestionTap onSuggestionTap;
  final OnCategoryTap onCategoryTap;

  @override
  Widget build(BuildContext context) {
    final fs = context.read<FirestoreService>();

    if (query.trim().isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Book title suggestions from Firestore prefix search
        StreamBuilder<List<Book>>(
          stream: fs.streamSearchSuggestions(query, limit: 5),
          builder: (context, snap) {
            final books = snap.data ?? const [];
            if (books.isEmpty) return const SizedBox.shrink();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionLabel(context, 'Books'),
                for (final book in books.take(5))
                  _SuggestionTile(
                    icon: Icons.menu_book_rounded,
                    title: book.title,
                    subtitle: book.author,
                    onTap: () => onSuggestionTap(book.title),
                  ),
              ],
            );
          },
        ),

        // Category/genre matches
        StreamBuilder<List<Category>>(
          stream: fs.streamCategories(),
          builder: (context, snap) {
            final categories = snap.data ?? const <Category>[];
            if (categories.isEmpty) return const SizedBox.shrink();
            final qLower = query.trim().toLowerCase();
            final matches = categories
                .where((c) => c.name.toLowerCase().contains(qLower))
                .toList();
            if (matches.isEmpty) return const SizedBox.shrink();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionLabel(context, 'Categories'),
                for (final cat in matches.take(3))
                  _SuggestionTile(
                    icon: IconMap.forName(cat.iconName),
                    title: cat.name,
                    subtitle: 'Browse category',
                    onTap: () => onCategoryTap(cat.name),
                  ),
              ],
            );
          },
        ),

        // Search action
        _SuggestionTile(
          icon: Icons.search_rounded,
          title: 'Search "$query"',
          subtitle: null,
          onTap: () => onSuggestionTap(query),
          bold: true,
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _sectionLabel(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text(
        text.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.8,
            ),
      ),
    );
  }
}

class _SuggestionTile extends StatelessWidget {
  const _SuggestionTile({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
    this.bold = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 18, color: AppColors.primary),
      ),
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodyMedium?.copyWith(
          fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            )
          : null,
      trailing: Icon(
        Icons.north_west,
        size: 14,
        color: theme.colorScheme.onSurfaceVariant,
      ),
      onTap: onTap,
    );
  }
}
