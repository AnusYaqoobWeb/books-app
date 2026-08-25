import 'package:cached_network_image/cached_network_image.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/category_config.dart';
import '../../config/constants.dart';
import '../../models/book.dart';
import '../../providers/cart_provider.dart';
import '../../services/firestore_service.dart';

import '../../widgets/book_card.dart';
import '../../widgets/section_header.dart';
import '../../widgets/shimmer_widgets.dart';

/// Home: promotional carousel, New Arrivals, Bestsellers,
/// Browse by Genre and Popular Authors.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const _banners = [
    (title: 'Mega Book Sale', subtitle: 'Up to 50% off bestsellers', icon: Icons.local_offer, color: AppColors.primary),
    (title: 'New Arrivals', subtitle: 'Fresh titles every week', icon: Icons.auto_awesome, color: Color(0xFF7B1FA2)),
    (title: 'Free Delivery', subtitle: 'On orders above PKR 500', icon: Icons.local_shipping, color: Color(0xFF00695C)),
  ];

  @override
  Widget build(BuildContext context) {
    final fs = context.read<FirestoreService>();
    final theme = Theme.of(context);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          _appBar(context),
          SliverToBoxAdapter(child: _bannerCarousel(context)),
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
          const SliverToBoxAdapter(child: _GenreSectionHeader()),
          SliverToBoxAdapter(
            child: StreamBuilder<List<Category>>(
              stream: fs.streamCategories(),
              builder: (context, snap) {
                if (!snap.hasData) {
                  return const SizedBox(
                    height: 260,
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final categories = snap.data ?? const <Category>[];
                if (categories.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'No categories yet. Ask an admin to add categories.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium,
                    ),
                  );
                }
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 1.65,
                    ),
                    itemCount: categories.length,
                    itemBuilder: (context, i) =>
                        _GenreCard(category: categories[i]),
                  ),
                );
              },
            ),
          ),
          const SliverToBoxAdapter(child: SectionHeader(title: AppStrings.popularAuthors)),
          SliverToBoxAdapter(child: _PopularAuthors(fs: fs)),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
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

/// Section header with subtitle for Browse by Genre.
class _GenreSectionHeader extends StatelessWidget {
  const _GenreSectionHeader();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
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
              Expanded(
                child: Text(
                  AppStrings.browseByGenre,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 12, top: 4),
            child: Text(
              'Find your next read by what interests you.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Premium genre card with image background, gradient overlay, icon and chevron.
class _GenreCard extends StatelessWidget {
  const _GenreCard({required this.category});

  final Category category;

  @override
  Widget build(BuildContext context) {
    final config = CategoryCardConfig.forCategory(category.name);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.of(context).pushNamed(
          AppRoutes.genreBooks,
          arguments: category.name,
        ),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: config.fallbackColor,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              fit: StackFit.expand,
              children: [
                CachedNetworkImage(
                  imageUrl: config.imageUrl,
                  fit: BoxFit.cover,
                  placeholder: (context, _) => Container(
                    color: config.fallbackColor,
                    child: const Center(
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white38,
                        ),
                      ),
                    ),
                  ),
                  errorWidget: (_, _, _) => Container(
                    color: config.fallbackColor,
                    child: Icon(
                      config.icon,
                      size: 40,
                      color: Colors.white.withValues(alpha: 0.15),
                    ),
                  ),
                ),
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.1),
                        Colors.black.withValues(alpha: 0.55),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Icon(
                            config.icon,
                            size: 22,
                            color: Colors.white.withValues(alpha: 0.55),
                          ),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 16,
                            color: Colors.white.withValues(alpha: 0.55),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        category.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          height: 1.25,
                          letterSpacing: 0.1,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Horizontal author avatars derived from the recent catalog.
class _PopularAuthors extends StatelessWidget {
  const _PopularAuthors({required this.fs});

  final FirestoreService fs;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FutureBuilder(
      future: fs.fetchPopularAuthors(),
      builder: (context, snap) {
        if (!snap.hasData) {
          return const SizedBox(
            height: 120,
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final authors = snap.data ?? const [];
        if (authors.isEmpty) return const SizedBox.shrink();
        return SizedBox(
          height: 120,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: authors.length,
            separatorBuilder: (_, _) => const SizedBox(width: 18),
            itemBuilder: (context, i) {
              final author = authors[i].author;
              return Column(
                children: [
                  CircleAvatar(
                    radius: 34,
                    backgroundColor:
                        AppColors.primary.withValues(alpha: 0.1),
                    child: Text(
                      author.split(' ').map((w) => w[0]).take(2).join(),
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: 90,
                    child: Text(
                      author,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}