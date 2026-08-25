import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/book.dart';
import '../models/cart.dart';
import '../config/constants.dart';
import '../services/firestore_service.dart';
import '../services/guest_cart_service.dart';
import '../utils/error_mapper.dart';

/// Cart state. Streams the `carts/{userId}` document in real time for
/// authenticated users, and uses local [SharedPreferences] storage for
/// guest users. Exposes computed totals (subtotal, tax, delivery, grand total).
class CartProvider extends ChangeNotifier {
  CartProvider({required FirestoreService firestore})
      : _firestore = firestore,
        _guestCart = GuestCartService();

  final FirestoreService _firestore;
  final GuestCartService _guestCart;

  StreamSubscription<Cart?>? _sub;
  String? _uid;
  Cart? _cart;
  bool _loading = true;
  bool _mutationBusy = false;

  Cart? get cart => _cart;
  bool get loading => _loading;
  bool get isEmpty => _cart == null || _cart!.isEmpty;
  int get itemCount => _cart?.itemCount ?? 0;
  double get subtotal => _cart?.subtotal ?? 0;
  double get tax => subtotal * AppConfig.taxRate;
  double get deliveryFee =>
      subtotal >= AppConfig.freeDeliveryThreshold || subtotal == 0
          ? 0
          : AppConfig.deliveryFee;
  double get total => subtotal + tax + deliveryFee;

  /// Called by AuthProvider (via app.dart) when the user changes.
  void attachUser(String? uid) async {
    if (_uid == uid) return;
    final previousUid = _uid;
    _uid = uid;
    _sub?.cancel();
    _cart = null;
    _loading = true;
    notifyListeners();

    if (uid == null) {
      // Switching to guest mode: load cart from local storage.
      await _loadGuestCart();
      return;
    }

    // Switching to authenticated user: merge any guest cart items first.
    if (previousUid == null) {
      await _mergeGuestCartIntoFirestore(uid);
    }

    _sub = _firestore.streamCart(uid).listen(
      (cart) {
        _cart = cart;
        _loading = false;
        notifyListeners();
      },
      onError: (_) {
        _loading = false;
        notifyListeners();
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Guest cart helpers
  // ---------------------------------------------------------------------------

  Future<void> _loadGuestCart() async {
    try {
      final items = await _guestCart.loadCart();
      _cart = Cart(userId: 'guest', items: List<CartItem>.from(items));
    } catch (_) {
      _cart = Cart(userId: 'guest', items: <CartItem>[]);
    }
    _loading = false;
    notifyListeners();
  }

  Future<void> _mergeGuestCartIntoFirestore(String uid) async {
    try {
      final guestItems = await _guestCart.loadCart();
      if (guestItems.isEmpty) return;
      for (final item in guestItems) {
        await _firestore.addToCart(uid, item);
      }
      // Only clear local guest cart after all items merged successfully.
      await _guestCart.clear();
    } catch (_) {
      // Best-effort merge; don't block login on cart errors.
    }
  }

  // ---------------------------------------------------------------------------
  // Public mutations — work for both guest and authenticated users
  // ---------------------------------------------------------------------------

  int quantityOf(String bookId) {
    for (final item in _cart?.items ?? const <CartItem>[]) {
      if (item.bookId == bookId) return item.quantity;
    }
    return 0;
  }

  Future<void> addToCart(Book book, {int quantity = 1}) async {
    final item = CartItem.fromBook(book, quantity: quantity);
    if (_uid == null) {
      await _guestMutation(() => _guestCart.addItem(item));
    } else {
      await _guard(() => _firestore.addToCart(_uid!, item));
    }
  }

  Future<void> updateQuantity(String bookId, int quantity) async {
    if (_uid == null) {
      await _guestMutation(() => _guestCart.updateQuantity(bookId, quantity));
    } else {
      await _guard(() => _firestore.updateCartQuantity(_uid!, bookId, quantity));
    }
  }

  Future<void> removeItem(String bookId) async {
    if (_uid == null) {
      await _guestMutation(() => _guestCart.removeItem(bookId));
    } else {
      await _guard(() => _firestore.removeCartItem(_uid!, bookId));
    }
  }

  Future<void> clearCart() async {
    if (_uid == null) {
      await _guestMutation(() => _guestCart.clear());
    } else {
      await _guard(() => _firestore.clearCart(_uid!));
    }
  }

  /// Performs a mutation on the local guest cart, then refreshes state.
  Future<void> _guestMutation(Future<void> Function() op) async {
    if (_mutationBusy) return;
    _mutationBusy = true;
    try {
      await op();
      await _loadGuestCart();
    } catch (e) {
      throw ErrorMapper.message(e);
    } finally {
      _mutationBusy = false;
    }
  }

  Future<void> _guard(Future<void> Function() op) async {
    final uid = _uid;
    if (uid == null) return;
    if (_mutationBusy) return;
    _mutationBusy = true;
    try {
      await op();
    } catch (e) {
      throw ErrorMapper.message(e);
    } finally {
      _mutationBusy = false;
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
