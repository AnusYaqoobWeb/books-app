import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/constants.dart';
import '../models/book.dart';
import '../providers/auth_provider.dart';
import '../utils/formatters.dart';
import 'book_cover.dart';

/// Horizontal/vertical book card used across home, search and related lists.
///
/// When placed in a horizontal list, pass an explicit [width].
/// When placed in a grid, omit [width] and the card will expand to fill
/// its grid cell using [LayoutBuilder].
class BookCard extends StatelessWidget {
  const BookCard({
    super.key,
    required this.book,
    this.onTap,
    this.width,
    this.hero = false,
    this.showWishlist = true,
  });

  final Book book;
  final VoidCallback? onTap;
  final double? width;
  final bool hero;
  final bool showWishlist;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // If an explicit width is provided (horizontal lists), use it directly.
    if (width != null) {
      return _buildCard(context, theme, width!);
    }

    // Otherwise, expand to fill available width (grids).
    return LayoutBuilder(
      builder: (context, constraints) {
        return _buildCard(context, theme, constraints.maxWidth);
      },
    );
  }

  Widget _buildCard(BuildContext context, ThemeData theme, double cardWidth) {
    final coverHeight = cardWidth * 1.45;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: cardWidth,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              children: [
                BookCover(
                  book: book,
                  width: cardWidth,
                  height: coverHeight,
                  hero: hero,
                ),
                if (showWishlist)
                  Positioned(
                    top: 6,
                    right: 6,
                    child: _WishlistButton(book: book),
                  ),
                if (!book.inStock)
                  Positioned(
                    bottom: 6,
                    left: 6,
                    right: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'Out of stock',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                if (book.hasValidSale)
                  Positioned(
                    top: 6,
                    left: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.error,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '${book.discountPercentage}% OFF',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              book.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              book.author,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            if (book.hasValidSale) ...[
              Text(
                Formatters.price(book.price),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  decoration: TextDecoration.lineThrough,
                  decorationColor: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              Text(
                Formatters.price(book.effectivePrice),
                style: theme.textTheme.titleSmall?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ] else
              Text(
                Formatters.price(book.price),
                style: theme.textTheme.titleSmall?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Heart toggle that writes straight to the user's wishlist.
class _WishlistButton extends StatelessWidget {
  const _WishlistButton({required this.book});

  final Book book;

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, auth, _) {
        if (!auth.isLoggedIn) return const SizedBox.shrink();
        final inWishlist = auth.isInWishlist(book.id);
        return GestureDetector(
          onTap: () async {
            try {
              await auth.toggleWishlist(book.id);
            } catch (e) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(e.toString())),
                );
              }
            }
          },
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.9),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: 4,
                ),
              ],
            ),
            child: Icon(
              inWishlist ? Icons.favorite : Icons.favorite_border,
              size: 18,
              color: inWishlist ? AppColors.error : AppColors.textSecondary,
            ),
          ),
        );
      },
    );
  }
}
