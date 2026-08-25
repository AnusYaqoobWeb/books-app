import 'package:flutter/material.dart';

import '../config/constants.dart';

/// Maps a category `iconName` string to a Material [IconData].
class IconMap {
  IconMap._();

  static const Map<String, IconData> _icons = {
    'menu_book': Icons.menu_book,
    'psychology': Icons.psychology,
    'rocket_launch': Icons.rocket_launch,
    'favorite': Icons.favorite,
    'lightbulb': Icons.lightbulb,
    'self_improvement': Icons.self_improvement,
    'person': Icons.person,
    'child_care': Icons.child_care,
    'edit_note': Icons.edit_note,
    'auto_stories': Icons.auto_stories,
    'history_edu': Icons.history_edu,
    'science': Icons.science,
    'sports': Icons.sports,
    'music_note': Icons.music_note,
  };

  static IconData forName(String name) => _icons[name] ?? Icons.menu_book;

  static Color colorFor(String name) {
    final colors = [
      AppColors.primaryLight,
      Colors.teal,
      Colors.deepOrange,
      Colors.purple,
      Colors.pink,
      Colors.indigo,
      Colors.brown,
    ];
    return colors[name.hashCode.abs() % colors.length];
  }
}