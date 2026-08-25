import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter/foundation.dart';

import '../config/constants.dart';
import '../models/address.dart';
import '../models/cart.dart';
import '../models/order.dart';
import '../services/firestore_service.dart';
import '../utils/error_mapper.dart';

/// Order state: real-time order list per user + creation/cancellation.
class OrderProvider extends ChangeNotifier {
  OrderProvider({required FirestoreService firestore}) : _firestore = firestore;

  final FirestoreService _firestore;

  StreamSubscription<List<Order>>? _sub;
  String? _uid;
  List<Order> _orders = const [];
  bool _loading = true;
  bool _placingOrder = false;
  String? _error;

  List<Order> get orders => _orders;
  bool get loading => _loading;
  bool get placingOrder => _placingOrder;
  String? get error => _error;

  List<Order> get activeOrders =>
      _orders.where((o) => o.isActive).toList();

  List<Order> get pastOrders =>
      _orders.where((o) => o.isPast).toList();

  void attachUser(String? uid) {
    final previous = _uid;
    debugPrint('[ORDER DEBUG] attachUser'
        '\n[ORDER DEBUG] Previous UID: $previous'
        '\n[ORDER DEBUG] Firebase Auth UID: $uid'
        '\n[ORDER DEBUG] Starting customer order stream: $uid');
    if (_uid == uid) return;
    _uid = uid;
    _sub?.cancel();
    _orders = const [];
    _loading = true;
    _error = null;
    notifyListeners();
    if (uid == null) return;
    _listen();
  }

  void _listen() {
    _sub = _firestore.streamUserOrders(_uid!).listen(
      (orders) {
        debugPrint('[ORDER DEBUG] PROVIDER RECEIVED ORDERS: ${orders.length}'
            '\n[ORDER DEBUG] PROVIDER ACTIVE ORDERS: ${orders.where((o) => o.isActive).length}'
            '\n[ORDER DEBUG] PROVIDER PAST ORDERS: ${orders.where((o) => o.isPast).length}');
        _orders = orders;
        _loading = false;
        _error = null;
        notifyListeners();
      },
      onError: (e) {
        debugPrint('[ORDER DEBUG] CUSTOMER STREAM ERROR: $e');
        debugPrint('[ORDER PROVIDER] stream error: $e');
        _loading = false;
        _error = ErrorMapper.message(e);
        notifyListeners();
      },
    );
  }

  /// Re-subscribes to the orders stream. Used after a transient error or to
  /// pick up an updated UID without a full auth-state change.
  void retry() {
    final uid = _uid;
    if (uid == null) return;
    _sub?.cancel();
    _loading = true;
    _error = null;
    notifyListeners();
    _listen();
  }

  Future<Order> createOrder({
    required List<CartItem> items,
    required double totalAmount,
    required Address address,
    required String paymentType,
  }) async {
    final uid = _uid;
    final authUid = fb.FirebaseAuth.instance.currentUser?.uid ?? '<none>';
    debugPrint('[ORDER DEBUG] createOrder started'
        '\n[ORDER DEBUG] OrderProvider UID: $uid'
        '\n[ORDER DEBUG] Auth UID: $authUid'
        '\n[ORDER DEBUG] Cart items count: ${items.length}');
    if (uid == null) {
      throw StateError('Not signed in.');
    }
    // Safety: never create an order with the wrong (or empty) userId.
    if (uid.isEmpty || (authUid != '<none>' && uid != authUid)) {
      debugPrint('[ORDER DEBUG] UID MISMATCH'
          '\n[ORDER DEBUG] OrderProvider UID: $uid'
          '\n[ORDER DEBUG] Auth UID: $authUid');
      throw StateError(
          'OrderProvider UID ($uid) does not match the authenticated user ($authUid).');
    }
    // Prevent duplicate submissions if "Place Order" is tapped repeatedly.
    if (_placingOrder) {
      throw StateError('Your order is already being placed.');
    }
    _placingOrder = true;
    notifyListeners();
    try {
      final order = await _firestore.createOrder(
        uid: uid,
        cartItems: items,
        totalAmount: totalAmount,
        address: address,
        paymentType: paymentType,
      );
      final match = order.userId == uid;
      debugPrint('[ORDER DEBUG] ORDER CREATED'
          '\n[ORDER DEBUG] Order ID: ${order.id}'
          '\n[ORDER DEBUG] Stored userId: ${order.userId}'
          '\n[ORDER DEBUG] Stored status: ${order.status}'
          '\n[ORDER DEBUG] Expected customer UID: $uid'
          '\n[ORDER DEBUG] USER ID MATCH: $match');
      _upsertOrder(order);
      return order;
    } catch (e) {
      throw ErrorMapper.message(e);
    } finally {
      _placingOrder = false;
      notifyListeners();
    }
  }

  Future<void> cancelOrder(String orderId) async {
    try {
      await _firestore.cancelOrder(orderId);
      _setStatus(orderId, OrderStatus.cancelled);
    } catch (e) {
      throw ErrorMapper.message(e);
    }
  }

  /// Replaces (or inserts) an order locally so the UI reflects it
  /// immediately. The Firestore stream stays the source of truth and will
  /// emit the same order, so updates are idempotent — an order can never
  /// appear twice.
  void _upsertOrder(Order order) {
    _orders = [
      for (final o in _orders)
        if (o.id != order.id) o,
      order,
    ];
    notifyListeners();
  }

  void _setStatus(String orderId, String status) {
    _orders = [
      for (final o in _orders)
        if (o.id == orderId)
          o.copyWith(status: status, updatedAt: DateTime.now())
        else
          o,
    ];
    notifyListeners();
  }

  Future<Order?> fetchOrder(String orderId) => _firestore.fetchOrder(orderId);

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}