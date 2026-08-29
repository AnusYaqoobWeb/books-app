import 'package:cached_network_image/cached_network_image.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/constants.dart';
import '../../models/author.dart';
import '../../models/book.dart';
import '../../providers/cart_provider.dart';
import '../../services/firestore_service.dart';

import '../../widgets/book_card.dart';
import '../../widgets/product_feed_section.dart';
import '../../widgets/section_header.dart';
import '../../widgets/shimmer_widgets.dart';

/// Home: promotional carousel, New Arrivals, Bestsellers,
/// and Popular Authors.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _scrollController = ScrollController();

  static const _banners = [
    (title: 'Mega Book Sale', subtitle: 'Up to 30% off bestsellers', icon: Icons.local_offer, color: AppColors.primary),
    (title: 'New Arrivals', subtitle: 'Fresh titles every week', icon: Icons.auto_awesome, color: Color(0xFF7B1FA2)),
    (title: 'Free Delivery', subtitle: 'On orders above PKR 500', icon: Icons.local_shipping, color: Color(0xFF00695C)),
  ];

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fs = context.read<FirestoreService>();

    return Scaffold(
      body: CustomScrollView(
        controller: _scrollController,
        slivers: [
          _appBar(context),
          SliverToBoxAdapter(child: _bannerCarousel(context)),
          SliverToBoxAdapter(child: _PopularAuthors(fs: fs)),
          const SliverToBoxAdapter(child: SectionHeader(title: AppStrings.newArrivals)),
          SliverToBoxAdapter(
            child: StreamBuilder<List<Book>>(
              stream: fs.streamNewArrivals(),
              builder: (context, snap) {
                if (!snap.hasData) return const ShimmerBookList();
                final books = snap.data ?? const [];
                return _horizontalBookList(books, context);
              },
            ),
          ),
          const SliverToBoxAdapter(child: SectionHeader(title: AppStrings.bestSellers)),
          SliverToBoxAdapter(
            child: StreamBuilder<List<Book>>(
              stream: fs.streamBestsellers(),
              builder: (context, snap) {
                if (!snap.hasData) return const ShimmerBookList();
                final books = snap.data ?? const [];
                return _horizontalBookList(books, context);
              },
            ),
          ),

          // ── Product Feed (2-column bookstore grid) ──
          const SliverToBoxAdapter(child: SectionHeader(title: 'Explore')),
          ProductFeedSlivers.buildFeedScroll(
            scrollController: _scrollController,
          ),
        ],
      ),
    );
  }

  SliverAppBar _appBar(BuildContext context) {
    return SliverAppBar(
      floating: true,
      pinned: true,
      title: Text(
        AppStrings.discover,
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
      ),
      actions: [
        IconButton(
          onPressed: () => Navigator.of(context).pushNamed(AppRoutes.search),
          icon: const Icon(Icons.search),
          tooltip: 'Search',
        ),
        IconButton(
          onPressed: () =>
              Navigator.of(context).pushNamed(AppRoutes.notifications),
          icon: const Icon(Icons.notifications_outlined),
          tooltip: AppStrings.notifications,
        ),
        Consumer<CartProvider>(
          builder: (context, cart, _) {
            final count = cart.itemCount;
            return IconButton(
              onPressed: () =>
                  Navigator.of(context).pushNamed(AppRoutes.cart),
              icon: count > 0
                  ? Badge(
                      label: Text('$count'),
                      child: const Icon(Icons.shopping_cart_outlined),
                    )
                  : const Icon(Icons.shopping_cart_outlined),
              tooltip: AppStrings.cart,
            );
          },
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  Widget _bannerCarousel(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: CarouselSlider.builder(
        itemCount: _banners.length,
        options: CarouselOptions(
          height: 150,
          viewportFraction: 0.92,
          autoPlay: true,
          autoPlayInterval: const Duration(seconds: 4),
          enlargeCenterPage: true,
          enlargeFactor: 0.12,
        ),
        itemBuilder: (context, index, _) {
          final banner = _banners[index];
          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [banner.color, banner.color.withValues(alpha: 0.75)],
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        banner.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        banner.subtitle,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(banner.icon, size: 56, color: Colors.white.withValues(alpha: 0.9)),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _horizontalBookList(List<Book> books, BuildContext context) {
    if (books.isEmpty) {
      return const SizedBox(
        height: 200,
        child: Center(child: Text('No books yet.')),
      );
    }
    return SizedBox(
      height: 310,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: books.length,
        separatorBuilder: (_, _) => const SizedBox(width: 14),
        itemBuilder: (context, i) => BookCard(
          book: books[i],
          width: 140,
          hero: true,
          onTap: () => Navigator.of(context).pushNamed(
            AppRoutes.bookDetail,
            arguments: books[i].id,
          ),
        ),
      ),
    );
  }
}



/// Horizontal author avatars loaded from the Firestore `authors` collection.
class _PopularAuthors extends StatelessWidget {
  const _PopularAuthors({required this.fs});

  final FirestoreService fs;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return StreamBuilder<List<Author>>(
      stream: fs.streamPopularAuthors(),
      builder: (context, snap) {
        final List<Author> authors;
        if (snap.connectionState == ConnectionState.waiting) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader(title: AppStrings.popularAuthors),
              const SizedBox(
                height: 120,
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
          );
        }
        if (snap.hasError) {
          authors = [];
        } else {
          authors = snap.data ?? const [];
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeader(title: AppStrings.popularAuthors),
            if (authors.isEmpty)
              SizedBox(
                height: 120,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      snap.hasError
                          ? 'Could not load popular authors.'
                          : 'No popular authors yet. Add one from Admin.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              )
            else
              SizedBox(
                height: 120,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: authors.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 18),
                  itemBuilder: (context, i) {
                    final author = authors[i];
                    final hasImage = author.imageUrl.isNotEmpty &&
                        author.imageUrl.startsWith('https://');
                    return GestureDetector(
                      onTap: () => Navigator.of(context).pushNamed(
                        AppRoutes.authorBooks,
                        arguments: {
                          'authorId': author.id,
                          'authorName': author.name,
                          'authorImageUrl': author.imageUrl,
                          'authorBio': author.bio,
                        },
                      ),
                          child: Column(
                        children: [
                          CircleAvatar(
                            radius: 34,
                            backgroundColor:
                                AppColors.primary.withValues(alpha: 0.1),
                            backgroundImage:
                                hasImage ? CachedNetworkImageProvider(author.imageUrl) : null,
                            child: hasImage
                                ? null
                                : Text(
                                    author.initials,
                                    style: const TextStyle(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 18,
                                    ),
                                  ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: 90,
                            child: Text(
                              author.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w500,
                              ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}