import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/constants.dart';
import '../../../models/book.dart';
import '../../../providers/book_provider.dart';

/// Callback for when a popular topic is tapped.
typedef OnPopularTopicTap = void Function(String text);

/// "Popular Topics" section.
///
/// Derived from the most popular genres (by bestseller count and rating)
/// in the catalog. This is NOT real-time user search analytics.
/// The data source is deterministic from book metadata.
class PopularTopics extends StatefulWidget {
  const PopularTopics({super.key, required this.onTap});

  final OnPopularTopicTap onTap;

  @override
  State<PopularTopics> createState() => _PopularTopicsState();
}

class _PopularTopicsState extends State<PopularTopics> {
  late Future<List<String>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<String>> _load() async {
    try {
      final provider = context.read<BookProvider>();
      final books = await provider.fetchTrendingBooks();
      if (!mounted) return const [];
      return _deriveTopics(books);
    } catch (_) {
      return const [];
    }
  }

  /// Derive genres from book data by frequency and rating.
  List<String> _deriveTopics(List<Book> books) {
    if (books.isEmpty) return const [];

    final genreScores = <String, double>{};
    for (final book in books) {
      if (book.genre.isEmpty) continue;
      var score = book.rating;
      if (book.isBestseller) score += 2;
      genreScores[book.genre] = (genreScores[book.genre] ?? 0) + score;
    }

    final sorted = genreScores.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return sorted.take(6).map((e) => e.key).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Row(
            children: [
              Container(
                width: 4,
                height: 18,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Popular Topics',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 12, top: 2, bottom: 12),
          child: Text(
            'Genres with the most highly rated books',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        FutureBuilder<List<String>>(
          future: _future,
          builder: (context, snap) {
            if (!snap.hasData) {
              return const SizedBox(
                height: 40,
                child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
              );
            }
            final topics = snap.data ?? const [];
            if (topics.isEmpty) return const SizedBox.shrink();

            return SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: topics.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, i) => _TopicChip(
                  label: topics[i],
                  rank: i + 1,
                  onTap: () => widget.onTap(topics[i]),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _TopicChip extends StatelessWidget {
  const _TopicChip({
    required this.label,
    required this.rank,
    required this.onTap,
  });

  final String label;
  final int rank;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppColors.primary.withValues(alpha: 0.08),
                AppColors.primary.withValues(alpha: 0.04),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.15),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _iconForRank(rank),
                size: 14,
                color: AppColors.primary,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _iconForRank(int rank) {
    if (rank <= 2) return Icons.trending_up;
    if (rank <= 4) return Icons.local_fire_department_outlined;
    return Icons.star_outline;
  }
}
