import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/category_config.dart';
import '../../../config/constants.dart';
import '../../../services/firestore_service.dart';

/// "Discover Something New" section on the initial search screen.
/// Uses real category data from Firestore rendered as compact icon+category chips.
class DiscoverSection extends StatelessWidget {
  const DiscoverSection({super.key, required this.onCategoryTap});

  final void Function(String genre) onCategoryTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fs = context.read<FirestoreService>();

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
                'Discover Something New',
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
            'Explore curated picks across popular categories',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        StreamBuilder<List<Category>>(
          stream: fs.streamCategories(),
          builder: (context, snap) {
            final categories = snap.data ?? const <Category>[];
            if (categories.isEmpty) {
              return const SizedBox(
                height: 80,
                child: Center(child: Text('No categories available')),
              );
            }
            return SizedBox(
              height: 100,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: categories.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, i) =>
                    _DiscoverCard(category: categories[i], onTap: onCategoryTap),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _DiscoverCard extends StatelessWidget {
  const _DiscoverCard({required this.category, required this.onTap});

  final Category category;
  final void Function(String genre) onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final config = CategoryCardConfig.forCategory(category.name);
    final hasImage = category.imageUrl.isNotEmpty &&
        category.imageUrl.startsWith('https://');

    return GestureDetector(
      onTap: () => onTap(category.name),
      child: Container(
        width: 120,
        decoration: BoxDecoration(
          color: config.fallbackColor.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: config.fallbackColor.withValues(alpha: 0.15),
            width: 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (hasImage)
              ClipOval(
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: CachedNetworkImage(
                    imageUrl: category.imageUrl,
                    fit: BoxFit.cover,
                    placeholder: (_, _) => Container(
                      color: config.fallbackColor.withValues(alpha: 0.12),
                      child: Icon(
                        config.icon,
                        size: 22,
                        color: config.fallbackColor,
                      ),
                    ),
                    errorWidget: (_, _, _) => Container(
                      color: config.fallbackColor.withValues(alpha: 0.12),
                      child: Icon(
                        config.icon,
                        size: 22,
                        color: config.fallbackColor,
                      ),
                    ),
                  ),
                ),
              )
            else
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: config.fallbackColor.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  config.icon,
                  size: 22,
                  color: config.fallbackColor,
                ),
              ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                category.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: config.fallbackColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Browse by Genre" section with a 2-column grid of genre cards.
class BrowseByGenre extends StatelessWidget {
  const BrowseByGenre({super.key, required this.onGenreTap});

  final void Function(String genre) onGenreTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fs = context.read<FirestoreService>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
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
        const SizedBox(height: 8),
        StreamBuilder<List<Category>>(
          stream: fs.streamCategories(),
          builder: (context, snap) {
            if (!snap.hasData) {
              return const SizedBox(
                height: 180,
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
                itemBuilder: (context, i) => _GenreCard(
                  category: categories[i],
                  onTap: onGenreTap,
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

/// Premium genre card with image background, gradient overlay, icon and chevron.
class _GenreCard extends StatelessWidget {
  const _GenreCard({required this.category, required this.onTap});

  final Category category;
  final void Function(String genre) onTap;

  @override
  Widget build(BuildContext context) {
    final config = CategoryCardConfig.forCategory(category.name);
    final hasNetworkImage = category.imageUrl.isNotEmpty &&
        category.imageUrl.startsWith('https://');

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => onTap(category.name),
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
                if (hasNetworkImage)
                  CachedNetworkImage(
                    imageUrl: category.imageUrl,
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
                  )
                else
                  Container(
                    color: config.fallbackColor,
                    child: Icon(
                      config.icon,
                      size: 40,
                      color: Colors.white.withValues(alpha: 0.15),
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
