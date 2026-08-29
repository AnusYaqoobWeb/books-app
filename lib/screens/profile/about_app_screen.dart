import 'package:flutter/material.dart';

import '../../config/constants.dart';

/// Professional About App screen - enterprise level.
class AboutAppScreen extends StatelessWidget {
  const AboutAppScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('About BookStore'),
        elevation: 0,
        scrolledUnderElevation: 1,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Brand / Introduction ──────────────────────────────────
              _BrandSection(),
              const SizedBox(height: 28),

              // ── About BookStore ──────────────────────────────────────
              _buildSectionHeader(theme, 'About BookStore'),
              const SizedBox(height: 12),
              _AboutDescription(theme: theme),
              const SizedBox(height: 24),

              // ── What You Can Do ──────────────────────────────────────
              _buildSectionHeader(theme, 'What You Can Do'),
              const SizedBox(height: 12),
              _WhatYouCanDo(theme: theme),
              const SizedBox(height: 24),

              // ── Our Purpose ──────────────────────────────────────────
              _buildSectionHeader(theme, 'Our Purpose'),
              const SizedBox(height: 12),
              _PurposeSection(theme: theme),
              const SizedBox(height: 24),

              // ── Legal ────────────────────────────────────────────────
              _buildSectionHeader(theme, 'Legal'),
              const SizedBox(height: 12),
              _LegalSection(theme: theme),
              const SizedBox(height: 28),

              // ── App Information ──────────────────────────────────────
              _AppInfoSection(theme: theme),
              const SizedBox(height: 16),

              // ── Bottom Note ──────────────────────────────────────────
              _BottomNote(theme: theme),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(ThemeData theme, String title) {
    return Text(
      title,
      style: theme.textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
        letterSpacing: 0.2,
      ),
    );
  }
}

/// App brand header with icon, name, version.
class _BrandSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Center(
      child: Column(
        children: [
          // App icon
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.primary,
                  AppColors.primaryDark,
                ],
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: isDark ? 0.25 : 0.35),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: const Icon(
              Icons.menu_book_rounded,
              size: 42,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            AppStrings.appName,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              height: 1.2,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Your digital bookstore for discovering your next great read.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.2),
              ),
            ),
            child: Text(
              AppStrings.version,
              style: theme.textTheme.labelMedium?.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// About description section.
class _AboutDescription extends StatelessWidget {
  const _AboutDescription({required this.theme});

  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Text(
      'BookStore is a modern digital bookstore designed to make discovering and '
      'purchasing books simple and enjoyable. Browse a curated catalog, explore '
      'genres and authors, discover new titles, save books to your wishlist, and '
      'manage your orders from one convenient place.',
      style: theme.textTheme.bodyMedium?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
        height: 1.6,
      ),
    );
  }
}

/// What You Can Do section - clean list with icons.
class _WhatYouCanDo extends StatelessWidget {
  const _WhatYouCanDo({required this.theme});

  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final items = [
      _FeatureItem(
        icon: Icons.auto_awesome_outlined,
        title: 'Discover Books',
        description: 'Explore books across different genres and collections.',
      ),
      _FeatureItem(
        icon: Icons.search_outlined,
        title: 'Find Your Next Read',
        description: 'Search the catalog and discover books by title, genre, or author.',
      ),
      _FeatureItem(
        icon: Icons.favorite_outline,
        title: 'Save Favorites',
        description: 'Keep books you love in your wishlist for later.',
      ),
      _FeatureItem(
        icon: Icons.shopping_cart_outlined,
        title: 'Shop Easily',
        description: 'Add books to your cart and manage your order.',
      ),
      _FeatureItem(
        icon: Icons.rate_review_outlined,
        title: 'Share Your Experience',
        description: 'Rate and review books you\'ve read.',
      ),
    ];

    return Column(
      children: [
        for (int i = 0; i < items.length; i++) ...[
          _FeatureRow(item: items[i], theme: theme),
          if (i < items.length - 1)
            Divider(
              height: 1,
              thickness: 1,
              indent: 52,
              endIndent: 16,
              color: theme.dividerColor.withValues(alpha: 0.5),
            ),
        ],
      ],
    );
  }
}

class _FeatureItem {
  const _FeatureItem({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({
    required this.item,
    required this.theme,
  });

  final _FeatureItem item;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(item.icon, size: 18, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  item.title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.description,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.4,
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

/// Purpose section.
class _PurposeSection extends StatelessWidget {
  const _PurposeSection({required this.theme});

  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Text(
      'BookStore is designed to provide a simple and enjoyable way to discover '
      'books, explore authors, and manage purchases in one place.',
      style: theme.textTheme.bodyMedium?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
        height: 1.6,
      ),
    );
  }
}

/// Legal section.
class _LegalSection extends StatelessWidget {
  const _LegalSection({required this.theme});

  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return _LegalTile(
      theme: theme,
      icon: Icons.privacy_tip_outlined,
      title: AppStrings.privacyPolicy,
      subtitle: 'Read our privacy policy',
      onTap: () => Navigator.of(context).pushNamed(AppRoutes.privacyPolicy),
    );
  }
}

class _LegalTile extends StatelessWidget {
  const _LegalTile({
    required this.theme,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final ThemeData theme;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: theme.dividerColor),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 20, color: AppColors.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                size: 20,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// App information - minimal.
class _AppInfoSection extends StatelessWidget {
  const _AppInfoSection({required this.theme});

  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          AppStrings.appName,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          AppStrings.version,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

/// Bottom note.
class _BottomNote extends StatelessWidget {
  const _BottomNote({required this.theme});

  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        'Thank you for using BookStore.',
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
        ),
      ),
    );
  }
}