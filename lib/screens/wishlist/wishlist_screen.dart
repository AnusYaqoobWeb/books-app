import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/constants.dart';
import '../../models/book.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../services/firestore_service.dart';
import '../../widgets/book_cover.dart';
import '../../widgets/empty_state.dart';
import '../../utils/formatters.dart';

/// Returns true if the user is authenticated, or after a successful
/// login/signup. Returns false if the user cancelled.
Future<bool> _requireAuthForCart(BuildContext context) async {
  final auth = context.read<AuthProvider>();
  if (auth.isLoggedIn) return true;
  final result = await Navigator.of(context).pushNamed(AppRoutes.login);
  if (!context.mounted) return false;
  if (result == true) return true;
  return context.read<AuthProvider>().isLoggedIn;
}

/// Grid of wishlisted books with remove + add-to-cart actions.
class WishlistScreen extends StatelessWidget {
  const WishlistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.wishlist)),
      body: Consumer<AuthProvider>(
        builder: (context, auth, _) {
          if (!auth.isLoggedIn) {
            return EmptyState(
              icon: Icons.favorite_border,
              title: 'Sign in to see your wishlist',
              body: 'Books you heart will appear here.',
              actionLabel: 'Sign In',
              onAction: () =>
                  Navigator.of(context).pushNamed(AppRoutes.login),
            );
          }
          final ids = auth.wishlist;
          if (ids.isEmpty) {
            return EmptyState(
              icon: Icons.favorite_border,
              title: AppStrings.emptyWishlistTitle,
              body: AppStrings.emptyWishlistBody,
              actionLabel: AppStrings.browseBooks,
              onAction: () => Navigator.of(context).pushNamedAndRemoveUntil(
                AppRoutes.home,
                (route) => false,
              ),
            );
          }
          return _WishlistGrid(ids: ids);
        },
      ),
    );
  }
}

class _WishlistGrid extends StatelessWidget {
  const _WishlistGrid({required this.ids});

  final List<String> ids;

  @override
  Widget build(BuildContext context) {
    final fs = context.read<FirestoreService>();
    return FutureBuilder<List<Book>>(
      future: Future.wait(ids.map(fs.fetchBook)).then(
        (books) => books.whereType<Book>().toList(),
      ),
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final books = snap.data!;
        if (books.isEmpty) {
          return const EmptyState(
            icon: Icons.favorite_border,
            title: AppStrings.emptyWishlistTitle,
            body: AppStrings.emptyWishlistBody,
          );
        }
        return GridView.builder(
          padding: const EdgeInsets.all(16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 16,
            crossAxisSpacing: 14,
            childAspectRatio: 0.48,
          ),
          itemCount: books.length,
          itemBuilder: (context, i) => _WishlistCard(book: books[i]),
        );
      },
    );
  }
}

class _WishlistCard extends StatelessWidget {
  const _WishlistCard({required this.book});

  final Book book;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final coverHeight = constraints.maxWidth * 1.2;
        return GestureDetector(
          onTap: () => Navigator.of(context).pushNamed(
            AppRoutes.bookDetail,
            arguments: book.id,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                children: [
                  BookCover(
                    book: book,
                    width: double.infinity,
                    height: coverHeight,
                    borderRadius: 12,
                  ),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Consumer<AuthProvider>(
                      builder: (context, auth, _) => GestureDetector(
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
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.15),
                                blurRadius: 4,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.favorite,
                            size: 18,
                            color: AppColors.error,
                          ),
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
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                child: Consumer<CartProvider>(
                  builder: (context, cart, _) => OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      textStyle: const TextStyle(fontSize: 12),
                    ),
                    onPressed: book.inStock
                        ? () async {
                            final authed = await _requireAuthForCart(context);
                            if (!authed || !context.mounted) return;
                            try {
                              await cart.addToCart(book);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('${book.title} added to cart'),
                                    action: SnackBarAction(
                                      label: 'View',
                                      onPressed: () => Navigator.of(context)
                                          .pushNamed(AppRoutes.cart),
                                    ),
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
                    child: const Text(AppStrings.addToCart),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}