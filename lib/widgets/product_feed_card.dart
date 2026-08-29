import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/constants.dart';
import '../models/book.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../utils/cloudinary_optimizer.dart';
import '../utils/formatters.dart';

/// Clean, premium bookstore product card designed specifically for the 2-column grid feed.
class ProductFeedCard extends StatelessWidget {
  const ProductFeedCard({
    super.key,
    required this.book,
  });

  final Book book;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: () => Navigator.of(context).pushNamed(
        AppRoutes.bookDetail,
        arguments: book.id,
      ),
      behavior: HitTestBehavior.opaque,
      child: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Book Cover Stack (Portrait Aspect Ratio ~ 0.70) ──
            AspectRatio(
              aspectRatio: 0.70,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(12),
                      ),
                      child: _BookCoverImage(book: book),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: _WishlistOverlay(book: book),
                  ),
                ],
              ),
            ),

            // ── Book Information & Compact Action ──
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          book.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          book.author,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            Formatters.price(book.effectivePrice),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        _CompactAddToCartButton(book: book),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Optimised Cloudinary cover image with graceful fallback placeholder.
class _BookCoverImage extends StatelessWidget {
  const _BookCoverImage({required this.book});

  final Book book;

  @override
  Widget build(BuildContext context) {
    final isValidUrl = book.coverImageUrl.startsWith('https://');
    final optimizedUrl =
        isValidUrl ? CloudinaryOptimizer.feedThumbnail(book.coverImageUrl) : '';

    if (!isValidUrl) {
      return _coverPlaceholder(context);
    }

    return CachedNetworkImage(
      imageUrl: optimizedUrl,
      fit: BoxFit.cover,
      memCacheWidth: CloudinaryOptimizer.feedThumbWidth,
      placeholder: (_, _) => _coverPlaceholder(context),
      errorWidget: (_, _, _) => _coverPlaceholder(context),
    );
  }

  Widget _coverPlaceholder(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primary.withValues(alpha: 0.85),
            AppColors.primaryDark,
          ],
        ),
      ),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.auto_stories, color: Colors.white70, size: 28),
          const SizedBox(height: 6),
          Text(
            book.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Top-right wishlist heart overlay button.
class _WishlistOverlay extends StatelessWidget {
  const _WishlistOverlay({required this.book});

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
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Icon(
              inWishlist ? Icons.favorite : Icons.favorite_border,
              size: 16,
              color: inWishlist ? AppColors.error : AppColors.textSecondary,
            ),
          ),
        );
      },
    );
  }
}

/// Compact Add to Cart button for grid cards.
class _CompactAddToCartButton extends StatelessWidget {
  const _CompactAddToCartButton({required this.book});

  final Book book;

  @override
  Widget build(BuildContext context) {
    return Consumer<CartProvider>(
      builder: (context, cart, _) {
        final inCart = cart.quantityOf(book.id) > 0;

        return GestureDetector(
          onTap: book.inStock
              ? () async {
                  try {
                    await cart.addToCart(book);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            inCart
                                ? 'Quantity updated in cart'
                                : 'Added to cart',
                          ),
                          duration: const Duration(seconds: 1),
                        ),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(e.toString())),
                      );
                    }
                  }
                }
              : null,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              color: book.inStock
                  ? (inCart ? AppColors.success : AppColors.primary)
                  : AppColors.textSecondary.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  inCart ? Icons.check : Icons.add_shopping_cart,
                  size: 13,
                  color: Colors.white,
                ),
                const SizedBox(width: 3),
                Text(
                  inCart ? 'Added' : 'Add',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
