import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:provider/provider.dart';

import '../../config/constants.dart';
import '../../models/book.dart';
import '../../models/review.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../services/firestore_service.dart';
import '../../utils/error_mapper.dart';
import '../../utils/formatters.dart';
import '../../utils/validators.dart';
import '../../widgets/book_card.dart';
import '../../widgets/book_cover.dart';
import '../../widgets/quantity_stepper.dart';
import '../../widgets/rating_stars.dart';
import '../../widgets/review_card.dart';
import '../../widgets/section_header.dart';
import '../../widgets/shimmer_widgets.dart';

/// Full book detail: cover, meta, description, add-to-cart, reviews,
/// write-a-review FAB and related books.
class BookDetailScreen extends StatefulWidget {
  const BookDetailScreen({super.key, required this.bookId});

  final String bookId;

  @override
  State<BookDetailScreen> createState() => _BookDetailScreenState();
}

class _BookDetailScreenState extends State<BookDetailScreen> {
  int _quantity = 1;
  bool _expanded = false;
  bool _addingToCart = false;

  /// Returns true if the user is authenticated, or after a successful
  /// login/signup. Returns false if the user cancelled.
  Future<bool> _requireAuthForCart() async {
    final auth = context.read<AuthProvider>();
    if (auth.isLoggedIn) return true;
    final result = await Navigator.of(context).pushNamed(AppRoutes.login);
    if (!mounted) return false;
    if (result == true) return true;
    return context.read<AuthProvider>().isLoggedIn;
  }

  @override
  Widget build(BuildContext context) {
    final fs = context.read<FirestoreService>();
    return Scaffold(
      body: StreamBuilder<Book?>(
        stream: fs.streamBook(widget.bookId),
        builder: (context, snap) {
          if (snap.hasError) {
            return _notFound(
              context,
              message: 'Something went wrong while loading this book.',
            );
          }
          final book = snap.data;
          if (book == null) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            return _notFound(
              context,
              message: 'This book is no longer available.',
            );
          }
          return CustomScrollView(
            slivers: [
              _sliverAppBar(context, book),
              SliverToBoxAdapter(
                child: StreamBuilder<List<Review>>(
                  stream: fs.streamReviewsForBook(book.id),
                  builder: (context, rSnap) {
                    final reviews = rSnap.data ?? const <Review>[];
                    final computed = bookRatingFrom(reviews);
                    if (reviews.isEmpty) {
                      return Column(
                        children: [
                          _body(context, book, computed.avg, computed.count),
                          _reviewsSection(
                            context,
                            book,
                            reviews,
                            computed.avg,
                            computed.count,
                          ),
                        ],
                      );
                    }
                    final uids = <String>{
                      for (final r in reviews) r.userId,
                    }.toList();
                    return FutureBuilder<Map<String, AppUser>>(
                      future: fs.getUsersByIds(uids),
                      builder: (context, uSnap) {
                        final profiles = uSnap.data ?? const {};
                        final resolved = [
                          for (final r in reviews)
                            r.copyWithProfile(
                              userName: profiles[r.userId]?.name ?? r.userName,
                              userPhotoURL:
                                  profiles[r.userId]?.photoURL ?? r.userPhotoURL,
                            ),
                        ];
                        return Column(
                          children: [
                            _body(context, book, computed.avg, computed.count),
                            _reviewsSection(
                              context,
                              book,
                              resolved,
                              computed.avg,
                              computed.count,
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
              ),
              SliverToBoxAdapter(
                child: StreamBuilder<List<Book>>(
                  stream: fs.streamAllBooks(limit: 100),
                  builder: (context, relSnap) {
                    debugPrint('RELATED: snapshot connection = ${relSnap.connectionState}');
                    debugPrint('RELATED: snapshot hasError = ${relSnap.hasError}');
                    if (relSnap.hasError) {
                      debugPrint('RELATED: error = ${relSnap.error}');
                    }
                    debugPrint('RELATED: snapshot hasData = ${relSnap.hasData}');
                    if (relSnap.hasData) {
                      final allBooks = relSnap.data!;
                      debugPrint('RELATED: all books count = ${allBooks.length}');
                      for (final b in allBooks) {
                        debugPrint('RELATED: book id=${b.id} title="${b.title}" genre="${b.genre}"');
                      }
                    }
                    if (!relSnap.hasData) {
                      if (relSnap.hasError) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Center(
                            child: Text(
                              'Failed to load related books: ${relSnap.error}',
                              style: const TextStyle(color: Colors.red),
                            ),
                          ),
                        );
                      }
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Center(
                          child: SizedBox(
                            height: 310,
                            child: ShimmerBookList(),
                          ),
                        ),
                      );
                    }
                    final allBooks = relSnap.data!;
                    final currentGenre = book.genre.trim().toLowerCase();
                    debugPrint('RELATED: current book id = ${book.id}');
                    debugPrint('RELATED: current book title = ${book.title}');
                    debugPrint('RELATED: current book genre = $currentGenre');
                    final otherBooks = allBooks
                        .where((b) => b.id != book.id)
                        .toList();
                    debugPrint('RELATED: other books count = ${otherBooks.length}');
                    final sameGenreBooks = otherBooks
                        .where((b) =>
                            b.genre.trim().toLowerCase() == currentGenre)
                        .toList();
                    debugPrint('RELATED: same genre count = ${sameGenreBooks.length}');
                    final related = sameGenreBooks.isNotEmpty
                        ? sameGenreBooks
                        : otherBooks;
                    final visibleBooks = related.take(10).toList();
                    debugPrint('RELATED: final related count = ${visibleBooks.length}');
                    if (visibleBooks.isEmpty) {
                      return const SizedBox.shrink();
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SectionHeader(
                            title: AppStrings.relatedBooks),
                        SizedBox(
                          height: 310,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            padding:
                                const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: visibleBooks.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 14),
                            itemBuilder: (context, i) => BookCard(
                              book: visibleBooks[i],
                              width: 140,
                              hero: true,
                              onTap: () {
                                Navigator.of(context).pushNamed(
                                  AppRoutes.bookDetail,
                                  arguments: visibleBooks[i].id,
                                );
                              },
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 120)),
            ],
          );
        },
      ),
      floatingActionButton: _reviewFab(),
    );
  }

  Widget _notFound(BuildContext context, {required String message}) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.menu_book_outlined,
                size: 56,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 16),
              Text(
                message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ],
          ),
        ),
      ),
    );
  }

  SliverAppBar _sliverAppBar(BuildContext context, Book book) {
    return SliverAppBar(
      expandedHeight: 360,
      pinned: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      leading: IconButton(
        onPressed: () => Navigator.of(context).pop(),
        icon: const Icon(Icons.arrow_back),
      ),
      actions: [_heartAction(context, book)],
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          alignment: Alignment.center,
          child: BookCover(
            book: book,
            width: 210,
            height: 310,
            hero: true,
            borderRadius: 16,
          ),
        ),
      ),
    );
  }

  Widget _heartAction(BuildContext context, Book book) {
    return Consumer<AuthProvider>(
      builder: (context, auth, _) {
        final inWishlist = auth.isInWishlist(book.id);
        return IconButton(
          onPressed: auth.isLoggedIn
              ? () async {
                  try {
                    await auth.toggleWishlist(book.id);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(inWishlist
                              ? 'Removed from wishlist'
                              : 'Added to wishlist'),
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
              : () => Navigator.of(context).pushNamed(AppRoutes.login),
          icon: Icon(
            inWishlist ? Icons.favorite : Icons.favorite_border,
            color: inWishlist ? AppColors.error : null,
          ),
          tooltip: AppStrings.addToWishlist,
        );
      },
    );
  }

  Widget _body(
    BuildContext context,
    Book book,
    double computedRating,
    int computedCount,
  ) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            book.title,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'by ${book.author}',
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Chip(
                label: Text(book.genre),
                visualDensity: VisualDensity.compact,
                backgroundColor: AppColors.primary.withValues(alpha: 0.08),
                side: BorderSide.none,
                labelStyle: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
              GestureDetector(
                onTap: () {
                  final auth = context.read<AuthProvider>();
                  if (auth.isLoggedIn) {
                    _showReviewBottomSheet();
                  } else {
                    Navigator.of(context).pushNamed(
                      AppRoutes.login,
                      arguments: {'returnTo': AppRoutes.bookDetail},
                    );
                  }
                },
                child: RatingStars(rating: computedRating, size: 18),
              ),
              Text(
                '${computedRating.toStringAsFixed(1)} '
                '($computedCount ${AppStrings.reviews.toLowerCase()})',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (book.hasValidSale) ...[
                Text(
                  Formatters.price(book.price),
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    decoration: TextDecoration.lineThrough,
                    decorationColor: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  Formatters.price(book.effectivePrice),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.error,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${book.discountPercentage}% OFF',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ] else
                Text(
                  Formatters.price(book.price),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: book.inStock
                      ? AppColors.success.withValues(alpha: 0.12)
                      : AppColors.error.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  book.inStock
                      ? '${AppStrings.inStock} · ${book.stockQuantity}'
                      : AppStrings.outOfStock,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color:
                        book.inStock ? AppColors.success : AppColors.error,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _description(context, book),
          const SizedBox(height: 20),
          _actionRow(context, book),
        ],
      ),
    );
  }

  Widget _description(BuildContext context, Book book) {
    final theme = Theme.of(context);
    final description = book.description.isEmpty
        ? 'No description available for this book yet.'
        : book.description;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'About this book',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          child: Text(
            description,
            maxLines: _expanded ? null : 4,
            overflow: _expanded ? null : TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.5,
            ),
          ),
        ),
        if (description.length > 160)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => setState(() => _expanded = !_expanded),
              child: Text(
                _expanded ? AppStrings.readLess : AppStrings.readMore,
              ),
            ),
          ),
      ],
    );
  }

  Widget _actionRow(BuildContext context, Book book) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                AppStrings.quantity,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const Spacer(),
              QuantityStepper(
                quantity: _quantity,
                onChanged: (v) => setState(() => _quantity = v),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: Consumer<CartProvider>(
              builder: (context, cart, _) {
                return ElevatedButton.icon(
                  onPressed: book.inStock && !_addingToCart
                      ? () async {
                          final authed = await _requireAuthForCart();
                          if (!authed || !mounted) return;
                          setState(() => _addingToCart = true);
                          try {
                            await cart.addToCart(book, quantity: _quantity);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '${book.title} added to cart',
                                  ),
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
                          } finally {
                            if (mounted) setState(() => _addingToCart = false);
                          }
                        }
                      : null,
                  icon: _addingToCart
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.shopping_cart_outlined),
                  label: Text(
                    book.inStock ? AppStrings.addToCart : AppStrings.outOfStock,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _reviewsSection(
    BuildContext context,
    Book book,
    List<Review> reviews,
    double computedRating,
    int computedCount,
  ) {
    final theme = Theme.of(context);
    final distribution = ratingDistribution(reviews);
    final uid = context.select<AuthProvider, String?>(
      (a) => a.firebaseUser?.uid,
    );
    final isLoggedIn = context.select<AuthProvider, bool>(
      (a) => a.isLoggedIn,
    );
    Review? existingUserReview;
    if (uid != null) {
      for (final r in reviews) {
        if (r.userId == uid) {
          existingUserReview = r;
          break;
        }
      }
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '${AppStrings.reviews} ($computedCount)',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              if (isLoggedIn)
                TextButton.icon(
                  onPressed: () => _showReviewBottomSheet(
                    existing: existingUserReview,
                  ),
                  icon: Icon(
                    existingUserReview == null
                        ? Icons.rate_review_outlined
                        : Icons.edit_outlined,
                    size: 18,
                  ),
                  label: Text(
                    existingUserReview == null
                        ? AppStrings.writeReview
                        : AppStrings.editReview,
                  ),
                )
              else
                TextButton.icon(
                  onPressed: () => Navigator.of(context).pushNamed(
                    AppRoutes.login,
                    arguments: {'returnTo': AppRoutes.bookDetail},
                  ),
                  icon: const Icon(Icons.rate_review_outlined, size: 18),
                  label: const Text(AppStrings.writeReview),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (reviews.isEmpty)
            GestureDetector(
              onTap: () {
                if (isLoggedIn) {
                  _showReviewBottomSheet();
                } else {
                  Navigator.of(context).pushNamed(
                    AppRoutes.login,
                    arguments: {'returnTo': AppRoutes.bookDetail},
                  );
                }
              },
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: theme.dividerColor),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.rate_review_outlined,
                      size: 40,
                      color: theme.colorScheme.onSurfaceVariant
                          .withValues(alpha: 0.5),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      AppStrings.noReviews,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      isLoggedIn
                          ? 'Tap here to be the first!'
                          : 'Sign in to write a review',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            Row(
              children: [
                Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        computedRating.toStringAsFixed(1),
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      RatingStars(rating: computedRating, size: 12),
                    ],
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    children: [
                      for (var star = 5; star >= 1; star--)
                        _distributionBar(
                            star, distribution[star] ?? 0, computedCount),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
          ...reviews.map((r) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: ReviewCard(
                  review: r,
                  onEdit: () => _showReviewBottomSheet(existing: r),
                ),
              )),
        ],
      ),
    );
  }

  Widget _distributionBar(int star, int count, int total) {
    final fraction = total == 0 ? 0.0 : count / total;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: 22,
            child: Text(
              '$star',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
          const Icon(Icons.star, size: 12, color: Colors.amber),
          const SizedBox(width: 8),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: fraction,
                minHeight: 6,
                backgroundColor: Colors.grey.withValues(alpha: 0.2),
                color: Colors.amber,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// FAB: signed-in users see "Write/Edit Review"; guests see "Write a Review"
  /// which redirects to login and returns here after auth.
  Widget? _reviewFab() {
    return Consumer<AuthProvider>(
      builder: (context, auth, _) {
        if (!auth.isLoggedIn) {
          return FloatingActionButton.extended(
            onPressed: () => Navigator.of(context).pushNamed(
              AppRoutes.login,
              arguments: {
                'returnTo': AppRoutes.bookDetail,
              },
            ),
            icon: const Icon(Icons.rate_review_outlined),
            label: const Text(AppStrings.writeReview),
          );
        }
        return FutureBuilder<Review?>(
          future: context
              .read<FirestoreService>()
              .getReview(widget.bookId, auth.firebaseUser!.uid),
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const SizedBox.shrink();
            }
            final existing = snap.data;
            return FloatingActionButton.extended(
              onPressed: () => _showReviewBottomSheet(existing: existing),
              icon: Icon(
                existing == null
                    ? Icons.rate_review_outlined
                    : Icons.edit_outlined,
              ),
              label: Text(
                existing == null
                    ? AppStrings.writeReview
                    : AppStrings.editReview,
              ),
            );
          },
        );
      },
    );
  }

  void _showReviewBottomSheet({Review? existing}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _ReviewBottomSheet(
        bookId: widget.bookId,
        existing: existing,
        onSubmitted: () {
          if (mounted) setState(() {});
        },
      ),
    );
  }
}

class _ReviewBottomSheet extends StatefulWidget {
  const _ReviewBottomSheet({
    required this.bookId,
    this.existing,
    this.onSubmitted,
  });

  final String bookId;
  final Review? existing;
  final VoidCallback? onSubmitted;

  @override
  State<_ReviewBottomSheet> createState() => _ReviewBottomSheetState();
}

class _ReviewBottomSheetState extends State<_ReviewBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  final _textController = TextEditingController();
  double _rating = 5;
  bool _submitting = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    if (widget.existing != null) {
      _rating = widget.existing!.rating.toDouble();
      _textController.text = widget.existing!.reviewText;
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final fs = context.read<FirestoreService>();
    final uid = auth.firebaseUser?.uid;
    if (uid == null) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _submitting = true);
    try {
      if (_isEdit) {
        final updated = widget.existing!.copyWith(
          rating: _rating.toInt(),
          reviewText: _textController.text.trim(),
          updatedAt: DateTime.now(),
        );
        await fs.updateReview(updated);
      } else {
        final review = Review(
          id: Review.docId(widget.bookId, uid),
          bookId: widget.bookId,
          userId: uid,
          userName: auth.user?.name ??
              auth.firebaseUser?.displayName ??
              'Book Lover',
          userPhotoURL: auth.user?.photoURL ?? '',
          rating: _rating.toInt(),
          reviewText: _textController.text.trim(),
          createdAt: DateTime.now(),
        );
        await fs.addReview(review);
      }
      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onSubmitted?.call();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEdit
                  ? 'Your review has been updated.'
                  : 'Thank you! Your review has been posted.',
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(ErrorMapper.message(e))));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(
                _isEdit ? AppStrings.editReview : AppStrings.writeReview,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Center(
              child: RatingBar.builder(
                initialRating: _rating,
                minRating: 1,
                direction: Axis.horizontal,
                allowHalfRating: false,
                itemCount: 5,
                itemSize: 40,
                glowColor: Colors.amber.withValues(alpha: 0.4),
                itemBuilder: (context, _) => const Icon(
                  Icons.star,
                  color: Colors.amber,
                ),
                onRatingUpdate: (v) => setState(() => _rating = v),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                '${_rating.toInt()} / 5',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _textController,
              maxLines: 4,
              maxLength: 500,
              validator: Validators.reviewText,
              decoration: const InputDecoration(
                labelText: 'Your review',
                hintText: 'Share your thoughts about this book...',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed:
                        _submitting ? null : () => Navigator.of(context).pop(),
                    child: const Text(AppStrings.cancel),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _submitting ? null : _submit,
                    child: _submitting
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            _isEdit ? AppStrings.update : 'Submit Review',
                          ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}