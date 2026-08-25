import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:flutter/foundation.dart';

import '../config/constants.dart';
import '../models/address.dart';
import '../models/book.dart';
import '../models/cart.dart';
import '../models/order.dart';
import '../models/payment_method.dart';
import '../models/review.dart';
import '../models/user_model.dart';

/// All Firestore read/write operations. Every mutation uses transactions
/// where atomicity matters (cart, orders, review likes, book ratings).
class FirestoreService {
  FirestoreService({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  // ==========================================================================
  // USERS
  // ==========================================================================

  DocumentReference<Map<String, dynamic>> _userRef(String uid) =>
      _db.collection(Collections.users).doc(uid);

  Stream<AppUser?> streamUser(String uid) {
    return _userRef(uid).snapshots().map((snap) {
      if (!snap.exists) return null;
      return AppUser.fromMap(snap.id, snap.data() ?? {});
    });
  }

  Future<AppUser?> getUser(String uid) async {
    final snap = await _userRef(uid).get();
    if (!snap.exists) return null;
    return AppUser.fromMap(snap.id, snap.data() ?? {});
  }

  /// Admin-only: all users, newest first.
  Stream<List<AppUser>> streamAllUsers() {
    return _db
        .collection(Collections.users)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => AppUser.fromMap(d.id, d.data())).toList());
  }

  Future<void> createUserDoc(AppUser user) {
    return _userRef(user.uid).set(user.toMap(), SetOptions(merge: true));
  }

  Future<void> updateUser(String uid, Map<String, dynamic> data) {
    return _userRef(uid).update(data);
  }

  Future<void> deleteUserDoc(String uid) => _userRef(uid).delete();

  Future<void> saveFcmToken(String uid, String token) {
    return _userRef(uid).update({'fcmToken': token});
  }

  // --------------------------------------------------------------------------
  // Wishlist (stored as an array of bookIds on the user document)
  // --------------------------------------------------------------------------

  Future<void> toggleWishlist(String uid, String bookId) async {
    final user = await getUser(uid);
    final has = user?.isInWishlist(bookId) ?? false;
    await _userRef(uid).update({
      'wishlist': has
          ? FieldValue.arrayRemove([bookId])
          : FieldValue.arrayUnion([bookId]),
    });
  }

  // --------------------------------------------------------------------------
  // Shipping addresses
  // --------------------------------------------------------------------------

  Future<void> addAddress(String uid, Address address) async {
    await _db.runTransaction((tx) async {
      final snap = await tx.get(_userRef(uid));
      final list = (snap.data()?['shippingAddresses'] as List?) ?? const [];
      final first = list.isEmpty;
      final updated = [...list, address.copyWith(isDefault: first).toMap()];
      tx.update(_userRef(uid), {'shippingAddresses': updated});
    });
  }

  Future<void> updateAddress(String uid, Address address) async {
    await _db.runTransaction((tx) async {
      final snap = await tx.get(_userRef(uid));
      final list = _readAddressList(snap);
      final index = list.indexWhere((a) => a['id'] == address.id);
      if (index == -1) return;
      list[index] = address.toMap();
      tx.update(_userRef(uid), {'shippingAddresses': list});
    });
  }

  Future<void> deleteAddress(String uid, String addressId) async {
    await _db.runTransaction((tx) async {
      final snap = await tx.get(_userRef(uid));
      var list = _readAddressList(snap);
      final removedDefault =
          list.any((a) => a['id'] == addressId && a['isDefault'] == true);
      list.removeWhere((a) => a['id'] == addressId);
      if (removedDefault && list.isNotEmpty) {
        list = [
          for (var i = 0; i < list.length; i++)
            if (i == 0) {...list[i], 'isDefault': true} else list[i],
        ];
      }
      tx.update(_userRef(uid), {'shippingAddresses': list});
    });
  }

  Future<void> setDefaultAddress(String uid, String addressId) async {
    await _db.runTransaction((tx) async {
      final snap = await tx.get(_userRef(uid));
      final list = _readAddressList(snap);
      final updated = [
        for (final a in list) {...a, 'isDefault': a['id'] == addressId},
      ];
      tx.update(_userRef(uid), {'shippingAddresses': updated});
    });
  }

  List<Map<String, dynamic>> _readAddressList(
      DocumentSnapshot<Map<String, dynamic>> snap) {
    return List<Map<String, dynamic>>.from(
      ((snap.data()?['shippingAddresses'] as List?) ?? const [])
          .map((e) => Map<String, dynamic>.from(e as Map)),
    );
  }

  // --------------------------------------------------------------------------
  // Payment methods
  // --------------------------------------------------------------------------

  Future<void> addPaymentMethod(String uid, PaymentMethod method) async {
    await _db.runTransaction((tx) async {
      final snap = await tx.get(_userRef(uid));
      final list = (snap.data()?['paymentMethods'] as List?) ?? const [];
      final first = list.isEmpty;
      final updated = [...list, method.copyWith(isDefault: first).toMap()];
      tx.update(_userRef(uid), {'paymentMethods': updated});
    });
  }

  Future<void> updatePaymentMethod(String uid, PaymentMethod method) async {
    await _db.runTransaction((tx) async {
      final snap = await tx.get(_userRef(uid));
      final list = _readPaymentList(snap);
      final index = list.indexWhere((p) => p['id'] == method.id);
      if (index == -1) return;
      list[index] = method.toMap();
      tx.update(_userRef(uid), {'paymentMethods': list});
    });
  }

  Future<void> deletePaymentMethod(String uid, String methodId) async {
    await _db.runTransaction((tx) async {
      final snap = await tx.get(_userRef(uid));
      var list = _readPaymentList(snap);
      final removedDefault =
          list.any((p) => p['id'] == methodId && p['isDefault'] == true);
      list.removeWhere((p) => p['id'] == methodId);
      if (removedDefault && list.isNotEmpty) {
        list = [
          for (var i = 0; i < list.length; i++)
            if (i == 0) {...list[i], 'isDefault': true} else list[i],
        ];
      }
      tx.update(_userRef(uid), {'paymentMethods': list});
    });
  }

  Future<void> setDefaultPaymentMethod(String uid, String methodId) async {
    await _db.runTransaction((tx) async {
      final snap = await tx.get(_userRef(uid));
      final list = _readPaymentList(snap);
      final updated = [
        for (final p in list) {...p, 'isDefault': p['id'] == methodId},
      ];
      tx.update(_userRef(uid), {'paymentMethods': updated});
    });
  }

  List<Map<String, dynamic>> _readPaymentList(
      DocumentSnapshot<Map<String, dynamic>> snap) {
    return List<Map<String, dynamic>>.from(
      ((snap.data()?['paymentMethods'] as List?) ?? const [])
          .map((e) => Map<String, dynamic>.from(e as Map)),
    );
  }

  // ==========================================================================
  // BOOKS
  // ==========================================================================

  CollectionReference<Map<String, dynamic>> _booksRef() =>
      _db.collection(Collections.books);

  Stream<Book?> streamBook(String id) {
    return _booksRef().doc(id).snapshots().map((snap) {
      if (!snap.exists) return null;
      return Book.fromMap(snap.id, snap.data() ?? {});
    });
  }

  Future<Book?> fetchBook(String id) async {
    final snap = await _booksRef().doc(id).get();
    if (!snap.exists) return null;
    return Book.fromMap(snap.id, snap.data() ?? {});
  }

  Stream<List<Book>> streamNewArrivals({int limit = 10}) {
    return _booksRef()
        .where('isNewArrival', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(_toBooks);
  }

  Stream<List<Book>> streamBestsellers({int limit = 10}) {
    return _booksRef()
        .where('isBestseller', isEqualTo: true)
        .orderBy('rating', descending: true)
        .limit(limit)
        .snapshots()
        .map(_toBooks);
  }

  Stream<List<Book>> streamRelatedBooks(String genre, String excludeId,
      {int limit = 10}) {
    return _booksRef()
        .where('genre', isEqualTo: genre)
        .limit(limit + 1)
        .snapshots()
        .map((snap) =>
            _toBooks(snap).where((b) => b.id != excludeId).take(limit).toList());
  }

  Stream<List<Book>> streamBooksByGenre(
    String genre, {
    int limit = AppConfig.pageSize,
  }) {
    return _booksRef()
        .where('genre', isEqualTo: genre)
        .limit(limit)
        .snapshots()
        .map(_toBooks);
  }

  /// Paginated genre query (used by GenreBooksScreen load-more).
  Future<({List<Book> books, DocumentSnapshot<Map<String, dynamic>>? lastDoc})>
      fetchGenrePage(
    String genre, {
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
    int limit = AppConfig.pageSize,
  }) async {
    var query = _booksRef()
        .where('genre', isEqualTo: genre)
        .orderBy('createdAt', descending: true)
        .limit(limit);
    if (startAfter != null) query = query.startAfterDocument(startAfter);
    final snap = await query.get();
    return (
      books: _toBooks(snap),
      lastDoc: snap.docs.isEmpty ? null : snap.docs.last,
    );
  }

  /// Search across title, author and genre. Firestore has no native OR
  /// operator, so we run three range queries and merge the results.
  Future<List<Book>> searchBooks(
    String query, {
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
    int limit = AppConfig.pageSize,
  }) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];

    final lower = '${q.substring(0, 1).toUpperCase()}${q.substring(1)}';
    final upper = '$lower\uf8ff';

    final futures = <Future<QuerySnapshot<Map<String, dynamic>>>>[
      _booksRef()
          .where('title', isGreaterThanOrEqualTo: lower)
          .where('title', isLessThanOrEqualTo: upper)
          .orderBy('title')
          .limit(limit)
          .get(),
      _booksRef()
          .where('author', isGreaterThanOrEqualTo: lower)
          .where('author', isLessThanOrEqualTo: upper)
          .orderBy('author')
          .limit(limit)
          .get(),
      _booksRef()
          .where('genre', isGreaterThanOrEqualTo: lower)
          .where('genre', isLessThanOrEqualTo: upper)
          .orderBy('genre')
          .limit(limit)
          .get(),
    ];

    final results = await Future.wait(futures);
    final seen = <String>{};
    final books = <Book>[];
    for (final snap in results) {
      for (final book in _toBooks(snap)) {
        if (seen.add(book.id)) books.add(book);
        if (books.length >= limit) return books;
      }
    }
    return books;
  }

  /// Prefix-based title search used for live suggestions.
  Stream<List<Book>> streamSearchSuggestions(String query, {int limit = 8}) {
    final q = query.trim();
    if (q.isEmpty) return Stream.value(const []);
    final lower = '${q.substring(0, 1).toUpperCase()}${q.substring(1)}';
    final upper = '$lower\uf8ff';
    return _booksRef()
        .where('title', isGreaterThanOrEqualTo: lower)
        .where('title', isLessThanOrEqualTo: upper)
        .orderBy('title')
        .limit(limit)
        .snapshots()
        .map(_toBooks);
  }

  Stream<List<Book>> streamAllBooks({int limit = AppConfig.pageSize}) {
    return _booksRef()
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(_toBooks);
  }

  /// Paginated full catalog (admin book management).
  Future<({List<Book> books, DocumentSnapshot<Map<String, dynamic>>? lastDoc})>
      fetchAllBooks({
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
    int limit = AppConfig.pageSize,
  }) async {
    var query =
        _booksRef().orderBy('createdAt', descending: true).limit(limit);
    if (startAfter != null) query = query.startAfterDocument(startAfter);
    final snap = await query.get();
    return (
      books: _toBooks(snap),
      lastDoc: snap.docs.isEmpty ? null : snap.docs.last,
    );
  }

  /// Fetches a "popular authors" list by aggregating the recent catalog.
  Future<List<({String author, int books})>> fetchPopularAuthors(
      {int limit = 10}) async {
    final snap = await _booksRef()
        .orderBy('createdAt', descending: true)
        .limit(60)
        .get();
    final counts = <String, int>{};
    for (final book in _toBooks(snap)) {
      counts[book.author] = (counts[book.author] ?? 0) + 1;
    }
    final sorted = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return sorted
        .take(limit)
        .map((e) => (author: e.key, books: e.value))
        .toList();
  }

  Future<void> createBook(Book book) {
    return _booksRef().doc(book.id).set(book.toMap());
  }

  /// Generates a fresh document id without writing.
  String newBookId() => _booksRef().doc().id;

  Future<void> updateBook(String id, Map<String, dynamic> data) {
    return _booksRef().doc(id).update(data);
  }

  Future<void> deleteBook(String id) => _booksRef().doc(id).delete();

  List<Book> _toBooks(QuerySnapshot<Map<String, dynamic>> snap) =>
      snap.docs.map((d) => Book.fromMap(d.id, d.data())).toList();

  // ==========================================================================
  // CATEGORIES
  // ==========================================================================

  Stream<List<Category>> streamCategories() {
    return _db
        .collection(Collections.categories)
        .orderBy('createdAt')
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => Category.fromMap(d.id, d.data())).toList());
  }

  // ==========================================================================
  // REVIEWS  (document id = `${bookId}_${userId}` → one per user per book)
  // ==========================================================================

  Stream<List<Review>> streamReviewsForBook(String bookId) {
    return _db
        .collection(Collections.reviews)
        .where('bookId', isEqualTo: bookId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => Review.fromMap(d.id, d.data())).toList());
  }

  /// Returns current [AppUser] profiles for the given UIDs, cached per call.
  /// Missing documents are silently skipped (falls back to review's stored name).
  Future<Map<String, AppUser>> getUsersByIds(List<String> uids) async {
    if (uids.isEmpty) return {};
    final unique = uids.toSet().toList();
    final results = <String, AppUser>{};
    // Firestore `in` query supports up to 30 items.
    for (var i = 0; i < unique.length; i += 30) {
      final batch = unique.sublist(i, (i + 30).clamp(0, unique.length));
      final snap = await _db
          .collection(Collections.users)
          .where(FieldPath.documentId, whereIn: batch)
          .get();
      for (final doc in snap.docs) {
        results[doc.id] = AppUser.fromMap(doc.id, doc.data());
      }
    }
    return results;
  }

  Future<Review?> getReview(String bookId, String userId) async {
    final snap = await _db
        .collection(Collections.reviews)
        .doc(Review.docId(bookId, userId))
        .get();
    if (!snap.exists) return null;
    return Review.fromMap(snap.id, snap.data() ?? {});
  }

  /// Creates a review document. Book aggregate ratings must be maintained
  /// separately via Cloud Functions or admin operations — this prevents
  /// clients from directly manipulating book rating fields.
  Future<void> addReview(Review review) async {
    final existing = await getReview(review.bookId, review.userId);
    if (existing != null) {
      throw StateError('You have already reviewed this book.');
    }
    await _db.collection(Collections.reviews).doc(review.id).set(review.toMap());
  }

  /// Updates a review document. Book aggregate ratings are maintained
  /// separately — see [addReview].
  Future<void> updateReview(Review review) async {
    await _db.collection(Collections.reviews).doc(review.id).update({
      'rating': review.rating,
      'reviewText': review.reviewText,
      'likes': review.likes,
      'likedBy': review.likedBy,
      'updatedAt': DateTime.now(),
    });
  }

  /// Deletes a review document. Book aggregate ratings are maintained
  /// separately — see [addReview].
  Future<void> deleteReview(String reviewId, String bookId) async {
    await _db.collection(Collections.reviews).doc(reviewId).delete();
  }

  /// Toggles a like for the current user (transaction-safe).
  Future<void> toggleReviewLike(String reviewId, String userId) async {
    debugPrint('[REVIEW LIKE] START reviewId=$reviewId userId=$userId');
    await _db.runTransaction((tx) async {
      final ref = _db.collection(Collections.reviews).doc(reviewId);
      debugPrint('[REVIEW LIKE] tx.get() start');
      final snap = await tx.get(ref);
      debugPrint('[REVIEW LIKE] tx.get() done exists=${snap.exists}');
      if (!snap.exists) return;
      final data = snap.data()!;
      final likedBy = List<String>.from((data['likedBy'] as List?) ?? const []);
      final likes = (data['likes'] as num?)?.toInt() ?? 0;
      if (likedBy.contains(userId)) {
        likedBy.remove(userId);
        debugPrint('[REVIEW LIKE] tx.update() unlike likes=${likes - 1}');
        tx.update(ref, {'likedBy': likedBy, 'likes': likes - 1});
      } else {
        likedBy.add(userId);
        debugPrint('[REVIEW LIKE] tx.update() like likes=${likes + 1}');
        tx.update(ref, {'likedBy': likedBy, 'likes': likes + 1});
      }
    });
    debugPrint('[REVIEW LIKE] DONE');
  }

  // ==========================================================================
  // CART  (document id = userId)
  // ==========================================================================

  DocumentReference<Map<String, dynamic>> _cartRef(String uid) =>
      _db.collection(Collections.carts).doc(uid);

  Stream<Cart?> streamCart(String uid) {
    return _cartRef(uid).snapshots().map((snap) {
      if (!snap.exists) return null;
      return Cart.fromMap(snap.id, snap.data() ?? {});
    });
  }

  /// Adds a book (or increments its quantity) atomically. Max qty 10.
  Future<void> addToCart(String uid, CartItem item) {
    return _db.runTransaction((tx) async {
      final snap = await tx.get(_cartRef(uid));
      var items = snap.exists
          ? List<CartItem>.from(
              ((snap.data()?['items'] as List?) ?? const [])
                  .map((e) => CartItem.fromMap(Map<String, dynamic>.from(e as Map))),
            )
          : <CartItem>[];
      final index = items.indexWhere((i) => i.bookId == item.bookId);
      if (index == -1) {
        items.add(item);
      } else {
        final newQty = (items[index].quantity + item.quantity)
            .clamp(1, AppConfig.maxCartQuantity);
        items[index] = items[index].copyWith(quantity: newQty);
      }
      tx.set(_cartRef(uid), Cart(userId: uid, items: items).toMap());
    });
  }

  Future<void> updateCartQuantity(String uid, String bookId, int quantity) {
    return _db.runTransaction((tx) async {
      final snap = await tx.get(_cartRef(uid));
      if (!snap.exists) return;
      final items = List<CartItem>.from(
        ((snap.data()?['items'] as List?) ?? const [])
            .map((e) => CartItem.fromMap(Map<String, dynamic>.from(e as Map))),
      );
      final index = items.indexWhere((i) => i.bookId == bookId);
      if (index == -1) return;
      if (quantity <= 0) {
        items.removeAt(index);
      } else {
        items[index] = items[index]
            .copyWith(quantity: quantity.clamp(1, AppConfig.maxCartQuantity));
      }
      tx.set(_cartRef(uid), Cart(userId: uid, items: items).toMap());
    });
  }

  Future<void> removeCartItem(String uid, String bookId) {
    return _db.runTransaction((tx) async {
      final snap = await tx.get(_cartRef(uid));
      if (!snap.exists) return;
      final items = List<CartItem>.from(
        ((snap.data()?['items'] as List?) ?? const [])
            .map((e) => CartItem.fromMap(Map<String, dynamic>.from(e as Map))),
      )..removeWhere((i) => i.bookId == bookId);
      tx.set(_cartRef(uid), Cart(userId: uid, items: items).toMap());
    });
  }

  Future<void> clearCart(String uid) => _cartRef(uid).delete();

  // ==========================================================================
  // ORDERS
  // ==========================================================================

  CollectionReference<Map<String, dynamic>> _ordersRef() =>
      _db.collection(Collections.orders);

  /// Atomically: creates the order, decrements stock and clears the cart.
   Future<Order> createOrder({
    required String uid,
    required List<CartItem> cartItems,
    required double totalAmount,
    required Address address,
    required String paymentType,
    PaymentMethod? payment,
  }) async {
    final orderId = _ordersRef().doc().id;
    final trackingId = 'BK${DateTime.now().millisecondsSinceEpoch}';
    final user = await getUser(uid);
    final customerName = user?.name ?? '';
    final customerEmail = user?.email ?? '';
    final customerPhone = user?.phone ?? '';
    final isCod = paymentType == PaymentType.cod;

    var items = <Map<String, dynamic>>[];

    await _db.runTransaction((tx) async {
      final bookRefs =
          cartItems.map((i) => _booksRef().doc(i.bookId)).toList();
      final bookSnaps = await Future.wait(bookRefs.map((r) => tx.get(r)));
      for (var i = 0; i < bookSnaps.length; i++) {
        if (!bookSnaps[i].exists) continue;
        final stock =
            (bookSnaps[i].data()?['stockQuantity'] as num?)?.toInt() ?? 0;
        if (stock < cartItems[i].quantity) {
          throw StateError('Insufficient stock for ${cartItems[i].title}');
        }
        tx.update(bookRefs[i], {
          'stockQuantity': stock - cartItems[i].quantity,
        });
      }
      items = [
        for (var i = 0; i < cartItems.length; i++)
          OrderItem(
            bookId: cartItems[i].bookId,
            title: cartItems[i].title,
            author: bookSnaps[i].exists
                ? (bookSnaps[i].data()?['author'] as String? ?? '')
                : '',
            coverImageUrl: cartItems[i].coverImageUrl,
            quantity: cartItems[i].quantity,
            price: cartItems[i].priceAtTime,
          ).toMap(),
      ];
      final storedPayment = isCod
          ? {
              'type': 'cod',
              'last4': '',
              'expiry': '',
              'isDefault': false,
            }
          : (payment?.toMap() ?? {});
      tx.set(_ordersRef().doc(orderId), {
        'userId': uid,
        'items': items,
        'totalAmount': totalAmount,
        'shippingAddress': address.toMap(),
        'paymentMethod': storedPayment,
        'paymentType': paymentType,
        'status': 'pending',
        'trackingId': trackingId,
        'customerName': customerName,
        'customerEmail': customerEmail,
        'customerPhone': customerPhone,
        'orderDate': DateTime.now(),
        'updatedAt': DateTime.now(),
      });
      tx.delete(_cartRef(uid));
    });

    final resolvedPayment = isCod
        ? PaymentMethod(
            id: '',
            type: 'cod',
            last4: '',
            expiry: '',
          )
        : (payment ??
            const PaymentMethod(
                id: '', type: 'card', last4: '', expiry: ''));

    return Order(
      id: orderId,
      userId: uid,
      items: [for (final m in items) OrderItem.fromMap(m)],
      totalAmount: totalAmount,
      shippingAddress: address,
      paymentMethod: resolvedPayment,
      status: 'pending',
      trackingId: trackingId,
      customerName: customerName,
      customerEmail: customerEmail,
      customerPhone: customerPhone,
      orderDate: DateTime.now(),
      updatedAt: DateTime.now(),
      paymentType: paymentType,
    );
  }

  Stream<List<Order>> streamUserOrders(String uid) {
    // No orderBy here: a missing `orderDate` on a legacy document would make
    // Firestore silently drop that document from the result set. Instead we
    // fetch by userId and sort safely in Dart (see `_parseOrders`).
    debugPrint('[ORDER DEBUG] CUSTOMER STREAM START'
        '\n[ORDER DEBUG] Query UID: $uid');
    return _ordersRef()
        .where('userId', isEqualTo: uid)
        .snapshots()
        .map((snap) {
      debugPrint('[ORDER DEBUG] CUSTOMER STREAM SNAPSHOT'
          '\n[ORDER DEBUG] Documents returned: ${snap.docs.length}');
      for (final doc in snap.docs) {
        final data = doc.data();
        debugPrint('[ORDER DEBUG] Customer order:'
            '\n[ORDER DEBUG] id=${doc.id}'
            '\n[ORDER DEBUG] userId=${data['userId']}'
            '\n[ORDER DEBUG] status=${data['status']}');
      }
      return _parseOrders(snap);
    });
  }

  Stream<Order?> streamOrder(String orderId) {
    return _ordersRef().doc(orderId).snapshots().map((snap) {
      if (!snap.exists) return null;
      try {
        return Order.fromMap(snap.id, snap.data() ?? {});
      } catch (e) {
        debugPrint('[orders] Failed to parse order ${snap.id}: $e');
        return null;
      }
    });
  }

  Stream<List<Order>> streamAllOrders() {
    debugPrint('[ORDER DEBUG] ADMIN STREAM');
    return _ordersRef()
        .snapshots()
        .map((snap) {
      debugPrint('[ORDER DEBUG] ADMIN STREAM SNAPSHOT'
          '\n[ORDER DEBUG] Documents returned: ${snap.docs.length}');
      for (final doc in snap.docs) {
        final data = doc.data();
        debugPrint('[ORDER DEBUG] ADMIN ORDER:'
            '\n[ORDER DEBUG] id=${doc.id}'
            '\n[ORDER DEBUG] userId=${data['userId']}'
            '\n[ORDER DEBUG] status=${data['status']}');
      }
      return _parseOrders(snap);
    });
  }

  Future<Order?> fetchOrder(String orderId) async {
    final snap = await _ordersRef().doc(orderId).get();
    if (!snap.exists) return null;
    try {
      return Order.fromMap(snap.id, snap.data() ?? {});
    } catch (e) {
      debugPrint('[orders] Failed to parse order ${snap.id}: $e');
      return null;
    }
  }

  /// Parse a Firestore order snapshot into a list, skipping any document that
  /// fails to parse so that ONE malformed order never blanks the whole screen.
  List<Order> _parseOrders(QuerySnapshot<Map<String, dynamic>> snap) {
    final orders = <Order>[];
    for (final doc in snap.docs) {
      try {
        orders.add(Order.fromMap(doc.id, doc.data()));
      } catch (e) {
        debugPrint('[orders] Skipping malformed order ${doc.id}: $e');
      }
    }
    orders.sort((a, b) {
      final at = a.orderDate ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bt = b.orderDate ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bt.compareTo(at);
    });
    return orders;
  }

  /// Admin: permanently delete an order.
  Future<void> deleteOrder(String orderId) => _ordersRef().doc(orderId).delete();

  /// Admin: update order status. Restores stock when cancelled.
  Future<void> updateOrderStatus(String orderId, String status) {
    return _db.runTransaction((tx) async {
      final ref = _ordersRef().doc(orderId);
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final order = Order.fromMap(snap.id, snap.data() ?? {});
      if (order.status == status) return;
      if (status == 'cancelled' && order.status != 'cancelled') {
        for (final item in order.items) {
          final bookRef = _booksRef().doc(item.bookId);
          final bookSnap = await tx.get(bookRef);
          if (!bookSnap.exists) continue;
          final stock =
              (bookSnap.data()?['stockQuantity'] as num?)?.toInt() ?? 0;
          tx.update(bookRef, {'stockQuantity': stock + item.quantity});
        }
      }
      tx.update(ref, {'status': status, 'updatedAt': DateTime.now()});
    });
  }

  /// User: cancel their own pending order (restores stock).
  Future<void> cancelOrder(String orderId) {
    return updateOrderStatus(orderId, OrderStatus.cancelled);
  }

  // ==========================================================================
  // NOTIFICATIONS
  // ==========================================================================

  Future<void> addNotification({
    required String userId,
    required String title,
    required String body,
    String type = 'info',
  }) {
    return _db.collection(Collections.notifications).add({
      'userId': userId,
      'title': title,
      'body': body,
      'type': type,
      'read': false,
      'createdAt': DateTime.now(),
    });
  }

  Stream<List<AppNotification>> streamUserNotifications(String uid) {
    return _db
        .collection(Collections.notifications)
        .where('userId', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => AppNotification.fromMap(d.id, d.data()))
            .toList());
  }

  Future<void> markNotificationRead(String id) {
    return _db.collection(Collections.notifications).doc(id).update({
      'read': true,
    });
  }

  Future<void> deleteNotification(String id) {
    return _db.collection(Collections.notifications).doc(id).delete();
  }

  // ==========================================================================
  // DEMO SEED (admin-only convenience for first run)
  // ==========================================================================

  Future<void> seedDemoData() async {
    final batch = _db.batch();
    final now = DateTime.now();

    const genres = [
      ('Fiction', 'menu_book'),
      ('Mystery & Thriller', 'psychology'),
      ('Science Fiction', 'rocket_launch'),
      ('Romance', 'favorite'),
      ('Non-fiction', 'lightbulb'),
      ('Self-help', 'self_improvement'),
      ('Biography', 'person'),
      ('Children', 'child_care'),
      ('Poetry', 'edit_note'),
      ('Fantasy', 'auto_stories'),
    ];
    for (var i = 0; i < genres.length; i++) {
      batch.set(
        _db.collection(Collections.categories).doc(genres[i].$1.toLowerCase()),
        {
          'name': genres[i].$1,
          'iconName': genres[i].$2,
          'bookCount': 0,
          'createdAt': now,
        },
      );
    }

    const seeds = [
      (
        title: 'The Silent Harbor',
        author: 'Elena Marsh',
        genre: 'Fiction',
        desc: 'A lighthouse keeper discovers a shipwreck that changes everything about her coastal hometown. A slow-burning literary mystery about memory, grief and the tides that carry secrets.',
        price: 499.0,
      ),
      (
        title: 'Code and Conscience',
        author: 'Dr. Amira Hassan',
        genre: 'Non-fiction',
        desc: 'An ethicist and an engineer walk into the AI boom. A practical, non-technical look at building responsible software in a world that moves faster than our values.',
        price: 649.0,
      ),
      (
        title: 'Midnight in the Archive',
        author: 'Theo Brandt',
        genre: 'Mystery & Thriller',
        desc: 'A junior archivist at a national library uncovers a hidden catalog of books that were never published — and the reasons behind their silence. Part thriller, part love letter to libraries.',
        price: 399.0,
      ),
      (
        title: 'A Garden of Wild Words',
        author: 'Priya Iyer',
        genre: 'Poetry',
        desc: 'Poems about growing up between two cultures — soil, spice, monsoon rain and the language of mothers. Winner of the Willow Prize for poetry.',
        price: 299.0,
      ),
      (
        title: 'The Quantum Orchard',
        author: 'Dr. Lena Voss',
        genre: 'Science Fiction',
        desc: 'On a generation ship bound for Tau Ceti, a botanist grows the last trees of Earth — until one of them starts solving equations. A bold meditation on consciousness.',
        price: 549.0,
      ),
      (
        title: 'Beneath the Peepal Tree',
        author: 'Rohan Mehta',
        genre: 'Fiction',
        desc: 'Three generations of a family return to their ancestral village, where an old peepal tree holds the memory of a secret that could heal them all.',
        price: 449.0,
      ),
      (
        title: 'The Last Lighthouse',
        author: 'Elena Marsh',
        genre: 'Fiction',
        desc: 'When automation replaces every lighthouse on the coast, the final keeper refuses to leave. A quiet fable about purpose, stubbornness and the sea.',
        price: 399.0,
      ),
      (
        title: 'Digital Minimalism for Families',
        author: 'Prof. Sarah Whitmore',
        genre: 'Self-help',
        desc: 'A research-backed guide to reclaiming attention at home: screen boundaries, tech rituals and the art of doing nothing on purpose.',
        price: 349.0,
      ),
      (
        title: 'The Alchemist\'s Daughter',
        author: 'Nadia Rahman',
        genre: 'Fantasy',
        desc: 'In a city where magic is outlawed, a young alchemist inherits her father\'s forbidden workshop and a formula that could end the ban — or start a war.',
        price: 599.0,
      ),
      (
        title: 'Salt and Ash',
        author: 'Priya Iyer',
        genre: 'Biography',
        desc: 'A daughter\'s memoir of her grandmother, a freedom-fighter who never spoke of the past — until the family\'s spice shop was threatened by a developer.',
        price: 499.0,
      ),
      (
        title: 'When Stars Forget to Fall',
        author: 'Leo Castellano',
        genre: 'Romance',
        desc: 'Two astronomers working opposite shifts at the same observatory fall in love through a shared logbook. A tender story of timing, distance and light.',
        price: 379.0,
      ),
      (
        title: 'The Monkey and the Moon',
        author: 'Aisha Khan',
        genre: 'Children',
        desc: 'A mischievous little monkey learns that the moon he loves is not a banana. A playful picture book about wonder, with 32 full-colour illustrations.',
        price: 249.0,
      ),
    ];

    for (var i = 0; i < seeds.length; i++) {
      final s = seeds[i];
      batch.set(_booksRef().doc(), {
        'title': s.title,
        'author': s.author,
        'genre': s.genre,
        'description': s.desc,
        'coverImageUrl': '',
        'price': s.price,
        'rating': 4.5 - (i % 5) * 0.1,
        'reviewCount': 0,
        'ratingSum': 0,
        'stockQuantity': 25 + i * 5,
        'isBestseller': i < 4,
        'isNewArrival': i >= 8,
        'publishedDate': now.subtract(Duration(days: i * 30)),
        'createdAt': now.subtract(Duration(hours: i)),
      });
    }

    await batch.commit();
  }

  // ==========================================================================
  // ADMIN STATS
  // ==========================================================================

  Stream<int> streamBookCount() {
    return _booksRef().snapshots().map((s) => s.docs.length);
  }

  Stream<int> streamUserCount() {
    return _db.collection(Collections.users).snapshots().map((s) => s.docs.length);
  }

  Stream<int> streamOrderCount() {
    return _ordersRef()
        .where('status', isNotEqualTo: 'cancelled')
        .snapshots()
        .map((s) => s.docs.length);
  }

  Stream<double> streamTotalRevenue() {
    return _ordersRef()
        .where('status', isNotEqualTo: 'cancelled')
        .snapshots()
        .map((s) => s.docs.fold<double>(
            0,
            (acc, d) =>
                acc + ((d.data()['totalAmount'] as num?)?.toDouble() ?? 0)));
  }
}

/// Lightweight category model used by home + genre screens.
class Category {
  final String id;
  final String name;
  final String iconName;
  final int bookCount;

  const Category({
    required this.id,
    required this.name,
    required this.iconName,
    this.bookCount = 0,
  });

  factory Category.fromMap(String id, Map<String, dynamic> map) {
    return Category(
      id: id,
      name: map['name'] as String? ?? id,
      iconName: map['iconName'] as String? ?? 'menu_book',
      bookCount: (map['bookCount'] as num?)?.toInt() ?? 0,
    );
  }
}

/// In-app notification model.
class AppNotification {
  final String id;
  final String userId;
  final String title;
  final String body;
  final String type;
  final bool read;
  final DateTime? createdAt;

  const AppNotification({
    required this.id,
    required this.userId,
    required this.title,
    required this.body,
    this.type = 'info',
    this.read = false,
    this.createdAt,
  });

  factory AppNotification.fromMap(String id, Map<String, dynamic> map) {
    return AppNotification(
      id: id,
      userId: map['userId'] as String? ?? '',
      title: map['title'] as String? ?? '',
      body: map['body'] as String? ?? '',
      type: map['type'] as String? ?? 'info',
      read: map['read'] as bool? ?? false,
      createdAt: (map['createdAt'] as dynamic)?.toDate(),
    );
  }
}