import 'package:flutter/material.dart';

/// Central configuration for category card visuals.
///
/// Maps each category name to its background image URL, icon, and accent color.
/// To replace an image, simply update the [imageUrl] – no widget changes needed.
class CategoryCardConfig {
  final String imageUrl;
  final IconData icon;
  final Color fallbackColor;

  const CategoryCardConfig({
    required this.imageUrl,
    required this.icon,
    required this.fallbackColor,
  });

  static const Map<String, CategoryCardConfig> _configs = {
    'Biography': CategoryCardConfig(
      imageUrl:
          'https://images.unsplash.com/photo-1481627834876-b7833e8f5570?w=800&q=80',
      icon: Icons.person,
      fallbackColor: Color(0xFF3E2723),
    ),
    'Children': CategoryCardConfig(
      imageUrl:
          'https://images.unsplash.com/photo-1512820790803-83ca734da794?w=800&q=80',
      icon: Icons.child_care,
      fallbackColor: Color(0xFF1565C0),
    ),
    'Fantasy': CategoryCardConfig(
      imageUrl:
          'https://images.unsplash.com/photo-1518709268805-4e9042af9f23?w=800&q=80',
      icon: Icons.auto_stories,
      fallbackColor: Color(0xFF4A148C),
    ),
    'Fiction': CategoryCardConfig(
      imageUrl:
          'https://images.unsplash.com/photo-1507842217343-583bb7270b66?w=800&q=80',
      icon: Icons.menu_book,
      fallbackColor: Color(0xFF263238),
    ),
    'Mystery & Thriller': CategoryCardConfig(
      imageUrl:
          'https://images.unsplash.com/photo-1509266244985-94b7e1e9bbce?w=800&q=80',
      icon: Icons.search,
      fallbackColor: Color(0xFF212121),
    ),
    'Non-fiction': CategoryCardConfig(
      imageUrl:
          'https://images.unsplash.com/photo-1456513080510-7bf3a84b82f8?w=800&q=80',
      icon: Icons.lightbulb,
      fallbackColor: Color(0xFF0D47A1),
    ),
    'Poetry': CategoryCardConfig(
      imageUrl:
          'https://images.unsplash.com/photo-1473186505569-9c61870c11f9?w=800&q=80',
      icon: Icons.edit_note,
      fallbackColor: Color(0xFF880E4F),
    ),
    'Romance': CategoryCardConfig(
      imageUrl:
          'https://images.unsplash.com/photo-1518199266791-5375a83190b7?w=800&q=80',
      icon: Icons.favorite,
      fallbackColor: Color(0xFFC62828),
    ),
    'Science Fiction': CategoryCardConfig(
      imageUrl:
          'https://images.unsplash.com/photo-1462331940025-496dfbfc7564?w=800&q=80',
      icon: Icons.rocket_launch,
      fallbackColor: Color(0xFF1A237E),
    ),
    'Self-help': CategoryCardConfig(
      imageUrl:
          'https://images.unsplash.com/photo-1506905925346-21bda4d32df4?w=800&q=80',
      icon: Icons.self_improvement,
      fallbackColor: Color(0xFF1B5E20),
    ),
  };

  /// Returns the config for [categoryName], falling back to a generic
  /// book-related card if the name isn't in the map.
  static CategoryCardConfig forCategory(String categoryName) {
    return _configs[categoryName] ??
        CategoryCardConfig(
          imageUrl:
              'https://images.unsplash.com/photo-1481627834876-b7833e8f5570?w=800&q=80',
          icon: Icons.menu_book,
          fallbackColor: Color(0xFF37474F),
        );
  }
}
