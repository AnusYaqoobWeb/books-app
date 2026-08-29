import 'package:flutter/material.dart';

/// Central configuration for category card visuals.
///
/// Maps each category name to its icon and accent color.
/// Category images are managed via Admin Panel + Cloudinary + Firestore.
/// This config only provides icon and color fallbacks.
class CategoryCardConfig {
  final IconData icon;
  final Color fallbackColor;

  const CategoryCardConfig({
    required this.icon,
    required this.fallbackColor,
  });

  static const Map<String, CategoryCardConfig> _configs = {
    'Biography': CategoryCardConfig(
      icon: Icons.person,
      fallbackColor: Color(0xFF3E2723),
    ),
    'Children': CategoryCardConfig(
      icon: Icons.child_care,
      fallbackColor: Color(0xFF1565C0),
    ),
    'Fantasy': CategoryCardConfig(
      icon: Icons.auto_stories,
      fallbackColor: Color(0xFF4A148C),
    ),
    'Fiction': CategoryCardConfig(
      icon: Icons.menu_book,
      fallbackColor: Color(0xFF263238),
    ),
    'Mystery & Thriller': CategoryCardConfig(
      icon: Icons.search,
      fallbackColor: Color(0xFF212121),
    ),
    'Non-fiction': CategoryCardConfig(
      icon: Icons.lightbulb,
      fallbackColor: Color(0xFF0D47A1),
    ),
    'Poetry': CategoryCardConfig(
      icon: Icons.edit_note,
      fallbackColor: Color(0xFF880E4F),
    ),
    'Romance': CategoryCardConfig(
      icon: Icons.favorite,
      fallbackColor: Color(0xFFC62828),
    ),
    'Science Fiction': CategoryCardConfig(
      icon: Icons.rocket_launch,
      fallbackColor: Color(0xFF1A237E),
    ),
    'Self-help': CategoryCardConfig(
      icon: Icons.self_improvement,
      fallbackColor: Color(0xFF1B5E20),
    ),
  };

  /// Returns the config for [categoryName], falling back to a generic
  /// book-related card if the name isn't in the map.
  static CategoryCardConfig forCategory(String categoryName) {
    return _configs[categoryName] ??
        CategoryCardConfig(
          icon: Icons.menu_book,
          fallbackColor: Color(0xFF37474F),
        );
  }
}
