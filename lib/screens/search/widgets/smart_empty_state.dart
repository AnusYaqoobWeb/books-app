import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/constants.dart';
import '../../../models/book.dart';
import '../../../providers/book_provider.dart';
import '../../../widgets/book_card.dart';
import '../../../utils/string_distance.dart';

/// Smart empty state shown when search returns no results.
/// Includes typo detection ("Did you mean...?") and a "You may also like" section.
class SmartEmptyState extends StatefulWidget {
  const SmartEmptyState({
    super.key,
    required this.query,
    required this.onSuggestionTap,
    required this.onBrowseTap,
  });

  final String query;
  final void Function(String text) onSuggestionTap;
  final VoidCallback onBrowseTap;

  @override
  State<SmartEmptyState> createState() => _SmartEmptyStateState();
}

class _SmartEmptyStateState extends State<SmartEmptyState> {
  String? _didYouMean;
  List<Book> _recommendations = const [];
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _loaded = true;
      _loadSuggestions();
    }
  }

  @override
  void didUpdateWidget(SmartEmptyState oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.query != widget.query) {
      _loaded = false;
      _loadSuggestions();
    }
  }

  Future<void> _loadSuggestions() async {
    final provider = context.read<BookProvider>();

    // Get all books for typo detection and recommendations
    final allBooks = await provider.fetchAllBooksForSuggestions();

    if (!mounted) return;

    // Typo detection
    final titles = allBooks.map((b) => b.title).toList();
    final suggestion = StringDistance.bestMatch(widget.query, titles);

    // Recommendations: books with highest ratings (not matching the query)
    final qLower = widget.query.toLowerCase();
    final recs = allBooks
        .where((b) => !b.title.toLowerCase().contains(qLower))
        .where((b) => b.rating > 0)
        .toList()
      ..sort((a, b) => b.rating.compareTo(a.rating));

    setState(() {
      _didYouMean = suggestion;
      _recommendations = recs.take(4).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          const SizedBox(height: 48),

          // Icon
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.search_off_rounded,
              size: 48,
              color: AppColors.primary.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 20),

          // Title
          Text(
            'No books matched your search',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'We couldn\'t find anything for "${widget.query}"',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),

          // Did you mean?
          if (_didYouMean != null) ...[
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Icon(Icons.lightbulb_outline, size: 18, color: AppColors.accentDark),
                  const SizedBox(width: 8),
                  Text(
                    'Did you mean ',
                    style: theme.textTheme.bodyMedium,
                  ),
                  GestureDetector(
                    onTap: () => widget.onSuggestionTap(_didYouMean!),
                    child: Text(
                      _didYouMean!,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                  const Text('?'),
                ],
              ),
            ),
          ],

          const SizedBox(height: 24),

          // Suggestions
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                _suggestionRow(context, Icons.spellcheck, 'Check your spelling'),
                _suggestionRow(context, Icons.swap_horiz, 'Try a different keyword'),
                _suggestionRow(context, Icons.person_outline, 'Search by author name'),
                _suggestionRow(context, Icons.explore_outlined, 'Browse an interest'),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Browse button
          TextButton.icon(
            onPressed: widget.onBrowseTap,
            icon: const Icon(Icons.explore_outlined, size: 18),
            label: const Text('Browse Categories'),
          ),

          // You may also like
          if (_recommendations.isNotEmpty) ...[
            const SizedBox(height: 24),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'You may also like',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 280,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _recommendations.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (context, i) => BookCard(
                  book: _recommendations[i],
                  width: 130,
                  hero: false,
                  showWishlist: false,
                  onTap: () => Navigator.of(context).pushNamed(
                    '/book',
                    arguments: _recommendations[i].id,
                  ),
                ),
              ),
            ),
          ],

          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _suggestionRow(BuildContext context, IconData icon, String text) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              text,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
