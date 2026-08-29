import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/constants.dart';
import '../providers/product_feed_provider.dart';
import '../utils/cloudinary_optimizer.dart';
import '../widgets/book_card.dart';
import 'feed_skeletons.dart';

/// Provides sliver widgets for the 2-column vertical Product Feed inside a [CustomScrollView].
class ProductFeedSlivers {
  ProductFeedSlivers._();

  /// Header sliver (deprecated - section title removed per target design).
  static List<Widget> buildHeader() {
    return const [];
  }

  /// Tabs sliver (deprecated - filter pills removed per target design).
  static List<Widget> buildTabs() {
    return const [];
  }

  /// Main 2-column product feed sliver with scroll detection and image prefetching.
  static Widget buildFeedScroll({required ScrollController scrollController}) {
    return _FeedScrollHandler(scrollController: scrollController);
  }
}

// =============================================================================
// Feed scroll handler — attaches to parent CustomScrollView's controller,
// triggers pagination when approaching bottom, and prefetches images.
// =============================================================================

class _FeedScrollHandler extends StatefulWidget {
  const _FeedScrollHandler({required this.scrollController});

  final ScrollController scrollController;

  @override
  State<_FeedScrollHandler> createState() => _FeedScrollHandlerState();
}

class _FeedScrollHandlerState extends State<_FeedScrollHandler> {
  final Set<String> _prefetchedUrls = {};
  int _lastPrefetchedBookCount = 0;
  bool _prefetchScheduled = false;

  @override
  void initState() {
    super.initState();
    widget.scrollController.addListener(_onScroll);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<ProductFeedProvider>();
      if (!provider.isInitialized) {
        provider.loadInitial();
      }
    });
  }

  void _onProviderChanged() {
    if (!mounted) return;
    if (_prefetchScheduled) return;

    _prefetchScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _prefetchScheduled = false;
      if (!mounted) return;
      _schedulePrefetch();
    });
  }

  void _schedulePrefetch() {
    final provider = context.read<ProductFeedProvider>();
    final books = provider.books;
    if (books.isEmpty) return;
    if (!provider.hasMore || provider.isLoading) return;

    if (books.length <= _lastPrefetchedBookCount) return;

    _lastPrefetchedBookCount = books.length;
    _prefetchNextImages(context, provider, _prefetchedUrls);
  }

  void _onScroll() {
    if (!mounted) return;
    final provider = context.read<ProductFeedProvider>();
    if (!provider.hasMore || provider.isLoading) return;

    final position = widget.scrollController.position;
    // 500px threshold: ~1.5 grid rows ahead of feed end. Prevents immediate
    // double-fetching on initial load while ensuring smooth scrolling.
    const threshold = 500.0;

    if (position.pixels >= position.maxScrollExtent - threshold) {
      provider.loadNextPage();
    }
  }

  @override
  void didUpdateWidget(covariant _FeedScrollHandler oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scrollController != widget.scrollController) {
      oldWidget.scrollController.removeListener(_onScroll);
      widget.scrollController.addListener(_onScroll);
    }
  }

  @override
  void dispose() {
    widget.scrollController.removeListener(_onScroll);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ProductFeedProvider>(
      builder: (context, provider, _) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _onProviderChanged();
        });

        // Initial loading — show 2-column skeleton grid.
        if (!provider.isInitialized && provider.isLoading) {
          return const FeedSkeletonGrid(count: 6);
        }

        // Empty state.
        if (provider.isEmpty) {
          return SliverToBoxAdapter(
            child: _EmptyFeed(
              hasError: provider.error != null,
              onRetry: provider.retry,
            ),
          );
        }

        final books = provider.books;
        final showBottomLoader = provider.isLoadingNextPage;
        final showError = provider.error != null && books.isNotEmpty;
        final showEnd = !provider.hasMore && !provider.isLoading && books.isNotEmpty;

        return SliverMainAxisGroup(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.452,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    if (index < books.length) {
                      final book = books[index];
                      return BookCard(
                        key: ValueKey('feed-card-${book.id}'),
                        book: book,
                        hero: true,
                        onTap: () => Navigator.of(context).pushNamed(
                          AppRoutes.bookDetail,
                          arguments: book.id,
                        ),
                      );
                    }
                    return const FeedSkeletonCard();
                  },
                  childCount: books.length + (showBottomLoader ? 2 : 0),
                ),
              ),
            ),
            if (showError)
              SliverToBoxAdapter(child: _RetryButton(onPressed: provider.retry)),
            if (showEnd)
              const SliverToBoxAdapter(child: _EndOfFeed()),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        );
      },
    );
  }
}

// =============================================================================
// Image prefetching
// =============================================================================

void _prefetchNextImages(
  BuildContext context,
  ProductFeedProvider provider,
  Set<String> alreadyPrefetched,
) {
  final books = provider.books;
  if (books.isEmpty) return;

  if (!provider.hasMore || provider.isLoading) return;

  final count = books.length;
  final prefetchCount = AppConfig.feedPrefetchThreshold;

  for (int i = count - prefetchCount; i < count; i++) {
    if (i < 0) continue;
    final url = books[i].coverImageUrl;
    if (!url.startsWith('https://')) continue;

    if (!alreadyPrefetched.add(url)) continue;

    final optimized = CloudinaryOptimizer.feedThumbnail(url);
    final imageProvider = CachedNetworkImageProvider(optimized);

    // ignore: unhandled_futures
    precacheImage(imageProvider, context).catchError((_) {});
  }
}

// =============================================================================
// Empty / error state
// =============================================================================

class _EmptyFeed extends StatelessWidget {
  const _EmptyFeed({
    required this.hasError,
    required this.onRetry,
  });

  final bool hasError;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(
              hasError ? Icons.cloud_off_rounded : Icons.menu_book_rounded,
              size: 40,
              color: AppColors.primary.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            hasError
                ? AppStrings.feedLoadError
                : AppStrings.noBooksAvailable,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            hasError ? AppStrings.retry : AppStrings.noBooksAvailableBody,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          if (hasError) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text(AppStrings.feedRetry),
            ),
          ],
        ],
      ),
    );
  }
}

// =============================================================================
// Retry button
// =============================================================================

class _RetryButton extends StatelessWidget {
  const _RetryButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: OutlinedButton.icon(
          onPressed: onPressed,
          icon: const Icon(Icons.refresh, size: 16),
          label: const Text(AppStrings.feedRetry),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 36),
            textStyle: const TextStyle(fontSize: 12),
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// End of feed indicator
// =============================================================================

class _EndOfFeed extends StatelessWidget {
  const _EndOfFeed();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Row(
        children: [
          const Expanded(child: Divider(indent: 40)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              AppStrings.youveReachedTheEnd,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const Expanded(child: Divider(endIndent: 40)),
        ],
      ),
    );
  }
}
