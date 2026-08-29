import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/constants.dart';
import '../../models/author.dart';
import '../../models/book.dart';
import '../../services/firestore_service.dart';
import '../../utils/cloudinary_optimizer.dart';
import '../../widgets/book_card.dart';

/// Enterprise-grade Author Profile & Book Catalog screen.
class AuthorBooksScreen extends StatelessWidget {
  const AuthorBooksScreen({
    super.key,
    required this.authorId,
    required this.authorName,
    this.authorImageUrl,
    this.authorBio,
  });

  final String authorId;
  final String authorName;
  final String? authorImageUrl;
  final String? authorBio;

  @override
  Widget build(BuildContext context) {
    final fs = context.read<FirestoreService>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: StreamBuilder<Author?>(
          stream: fs.streamAuthor(authorId),
          builder: (context, snap) {
            final displayName = snap.data?.name ?? authorName;
            return Text(
              displayName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700),
            );
          },
        ),
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 1,
      ),
      body: StreamBuilder<Author?>(
        stream: fs.streamAuthor(authorId),
        builder: (context, authorSnap) {
          // Merge stream data with route fallback arguments for immediate display
          final liveAuthor = authorSnap.data;
          final name = liveAuthor?.name ?? authorName;
          final bio = liveAuthor?.bio ?? authorBio ?? '';
          final imageUrl = liveAuthor?.imageUrl ?? authorImageUrl ?? '';
          final isPopular = liveAuthor?.isPopular ?? false;

          return StreamBuilder<List<Book>>(
            stream: fs.streamBooksByAuthor(
              authorId: authorId,
              authorName: name,
            ),
            builder: (context, booksSnap) {
              final books = booksSnap.data ?? const <Book>[];
              final isLoadingBooks =
                  booksSnap.connectionState == ConnectionState.waiting &&
                      books.isEmpty;

              return CustomScrollView(
                slivers: [
                  // ── Author Profile Header ──
                  SliverToBoxAdapter(
                    child: _AuthorHeaderCard(
                      name: name,
                      bio: bio,
                      imageUrl: imageUrl,
                      isPopular: isPopular,
                    ),
                  ),

                  // ── Author Stats Row ──
                  SliverToBoxAdapter(
                    child: _AuthorStatsSection(
                      bookCount: books.length,
                      isPopular: isPopular,
                      isLoading: isLoadingBooks,
                    ),
                  ),

                  // ── Books Section Header ──
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 24, 16, 14),
                      child: Row(
                        children: [
                          Container(
                            width: 4,
                            height: 22,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  AppColors.primary,
                                  AppColors.primaryLight,
                                ],
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                              ),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            AppStrings.booksByAuthor,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const Spacer(),
                          if (!isLoadingBooks)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${books.length} ${books.length == 1 ? 'book' : 'books'}',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11.5,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),

                  // ── Books Grid / Loading / Empty State ──
                  if (isLoadingBooks)
                    SliverToBoxAdapter(
                      child: SizedBox(
                        height: 220,
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: AppColors.primary,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Loading books…',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  else if (books.isEmpty)
                    SliverToBoxAdapter(
                      child: _EmptyBooksState(),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      sliver: SliverGrid(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.46,
                        ),
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final book = books[index];
                            return BookCard(
                              key: ValueKey('author-book-${book.id}'),
                              book: book,
                              hero: true,
                              onTap: () => Navigator.of(context).pushNamed(
                                AppRoutes.bookDetail,
                                arguments: book.id,
                              ),
                            );
                          },
                          childCount: books.length,
                        ),
                      ),
                    ),

                  const SliverToBoxAdapter(child: SizedBox(height: 40)),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

/// Clean, professional author header card (NO giant banner image).
class _AuthorHeaderCard extends StatelessWidget {
  const _AuthorHeaderCard({
    required this.name,
    required this.bio,
    required this.imageUrl,
    required this.isPopular,
  });

  final String name;
  final String bio;
  final String imageUrl;
  final bool isPopular;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasImage = imageUrl.isNotEmpty && imageUrl.startsWith('https://');
    final optimizedUrl =
        hasImage ? CloudinaryOptimizer.sized(imageUrl, 300) : '';

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.dividerColor.withValues(alpha: 0.4),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Author Portrait Avatar
              _AuthorAvatar(
                imageUrl: optimizedUrl,
                hasImage: hasImage,
                name: name,
                radius: 44,
                borderWidth: 3,
              ),
              const SizedBox(width: 16),

              // Name & Popular Badge
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (isPopular)
                      _PopularBadge(),
                  ],
                ),
              ),
            ],
          ),

          // Biography Section
          if (bio.isNotEmpty) ...[
            const SizedBox(height: 20),
            _SectionDivider(),
            const SizedBox(height: 14),
            Text(
              'About the Author',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: theme.colorScheme.onSurfaceVariant,
                letterSpacing: 0.3,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              bio,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
                height: 1.6,
                fontSize: 14,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AuthorAvatar extends StatelessWidget {
  const _AuthorAvatar({
    required this.imageUrl,
    required this.hasImage,
    required this.name,
    required this.radius,
    required this.borderWidth,
  });

  final String imageUrl;
  final bool hasImage;
  final String name;
  final double radius;
  final double borderWidth;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.15),
          width: borderWidth,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipOval(
        child: hasImage
            ? CachedNetworkImage(
                imageUrl: imageUrl,
                fit: BoxFit.cover,
                width: radius * 2,
                height: radius * 2,
                placeholder: (_, _) => _buildPlaceholder(theme),
                errorWidget: (_, _, _) => _buildPlaceholder(theme),
                memCacheWidth: (radius * 2 * 2).round(),
                memCacheHeight: (radius * 2 * 2).round(),
              )
            : _buildPlaceholder(theme),
      ),
    );
  }

  Widget _buildPlaceholder(ThemeData theme) {
    return Container(
      width: radius * 2,
      height: radius * 2,
      color: AppColors.primary.withValues(alpha: 0.1),
      alignment: Alignment.center,
      child: Text(
        name
            .trim()
            .split(RegExp(r'\s+'))
            .map((w) => w.isNotEmpty ? w[0] : '')
            .take(2)
            .join()
            .toUpperCase(),
        style: TextStyle(
          color: AppColors.primary,
          fontWeight: FontWeight.w700,
          fontSize: radius * 0.55,
        ),
      ),
    );
  }
}

class _PopularBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.accent.withValues(alpha: 0.15),
            AppColors.accent.withValues(alpha: 0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppColors.accent.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.star_rounded,
            size: 15,
            color: AppColors.accent,
          ),
          const SizedBox(width: 6),
          Text(
            'Popular Author',
            style: theme.textTheme.labelSmall?.copyWith(
              color: AppColors.accent,
              fontWeight: FontWeight.w700,
              fontSize: 11.5,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  theme.dividerColor.withValues(alpha: 0),
                  theme.dividerColor.withValues(alpha: 0.5),
                  theme.dividerColor.withValues(alpha: 0),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Stat Cards for Author metadata (Book count, Status).
class _AuthorStatsSection extends StatelessWidget {
  const _AuthorStatsSection({
    required this.bookCount,
    required this.isPopular,
    required this.isLoading,
  });

  final int bookCount;
  final bool isPopular;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Row(
        children: [
          Expanded(
            child: _StatCard(
              icon: Icons.menu_book_rounded,
              label: 'Catalog Books',
              value: isLoading ? '...' : '$bookCount',
              iconColor: AppColors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _StatCard(
              icon: isPopular ? Icons.workspace_premium_rounded : Icons.verified_rounded,
              label: 'Author Status',
              value: isPopular ? 'Popular' : 'Verified',
              iconColor: isPopular ? AppColors.accent : AppColors.primary,
              valueColor: isPopular ? AppColors.accent : AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    this.iconColor,
    this.valueColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? iconColor;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effectiveIconColor = iconColor ?? AppColors.primary;
    final effectiveValueColor = valueColor ?? effectiveIconColor;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: theme.dividerColor.withValues(alpha: 0.4),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: effectiveIconColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              size: 20,
              color: effectiveIconColor,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.2,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: effectiveValueColor,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Polished empty state when author has no books in the catalog.
class _EmptyBooksState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.primary.withValues(alpha: 0.12),
                  AppColors.primary.withValues(alpha: 0.05),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.auto_stories_rounded,
              size: 42,
              color: AppColors.primary.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            AppStrings.noBooksByAuthor,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Check back later for new titles from this author.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
