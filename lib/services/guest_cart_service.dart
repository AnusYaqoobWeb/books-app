import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/cart.dart';

/// Local-storage backed cart for guest users.
///
/// Persists cart items in [SharedPreferences] so guests can browse, add
/// and modify their cart without signing in.
class GuestCartService {
  static const _key = 'guest_cart_items';

  /// Returns a mutable list of guest cart items.
  Future<List<CartItem>> loadCart() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return <CartItem>[];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => CartItem.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return <CartItem>[];
    }
  }

  Future<void> _save(List<CartItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(items.map((e) => e.toMap()).toList());
    await prefs.setString(_key, encoded);
  }

  Future<void> addItem(CartItem item) async {
    final items = await loadCart();
    final idx = items.indexWhere((i) => i.bookId == item.bookId);
    if (idx >= 0) {
      items[idx] = items[idx].copyWith(
        quantity: items[idx].quantity + item.quantity,
      );
    } else {
      items.add(item);
    }
    await _save(items);
  }

  Future<void> updateQuantity(String bookId, int quantity) async {
    final items = await loadCart();
    final idx = items.indexWhere((i) => i.bookId == bookId);
    if (idx < 0) return;
    if (quantity <= 0) {
      items.removeAt(idx);
    } else {
      items[idx] = items[idx].copyWith(quantity: quantity);
    }
    await _save(items);
  }

  Future<void> removeItem(String bookId) async {
    final items = await loadCart();
    items.removeWhere((i) => i.bookId == bookId);
    await _save(items);
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
