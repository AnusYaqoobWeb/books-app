import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:flutter/foundation.dart';

import '../config/constants.dart';
import '../models/address.dart';
import '../models/author.dart';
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

  // ==========================================================================
  // ADMIN ACTIONS (audit log)
  // ==========================================================================

  /// Creates an admin moderation audit record.
  Future<void> createAdminAction({
    required String actionType,
    required String targetUserId,
    required String adminUserId,
    String? reason,
  }) {
    return _db.collection(Collections.adminActions).add({
      'actionType': actionType,
      'targetUserId': targetUserId,
      'adminUserId': adminUserId,
      'reason': reason,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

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

  /// Searches books across title, author, and genre.
  /// Firestore range queries are case-sensitive, so we fetch a broad candidate
  /// set and filter client-side with case-insensitive matching.
  Future<List<Book>> searchBooks(
    String query, {
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
    int limit = AppConfig.pageSize,
  }) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];

    // Fetch a broad candidate set from Firestore.
    // The limit is generous to ensure we don't miss valid matches.
    final snap = await _booksRef().limit(200).get();
    final seen = <String>{};
    final books = <Book>[];

    for (final doc in snap.docs) {
      final data = doc.data();
      final title = (data['title'] as String? ?? '').toLowerCase();
      final author = (data['author'] as String? ?? '').toLowerCase();
      final genre = (data['genre'] as String? ?? '').toLowerCase();

      if (title.contains(q) || author.contains(q) || genre.contains(q)) {
        if (seen.add(doc.id)) {
          books.add(Book.fromMap(doc.id, data));
        }
      }
    }

    // Sort by relevance: title matches first, then author, then genre.
    books.sort((a, b) {
      final aTitle = a.title.toLowerCase();
      final bTitle = b.title.toLowerCase();
      final aAuthor = a.author.toLowerCase();
      final bAuthor = b.author.toLowerCase();
      final aGenre = a.genre.toLowerCase();
      final bGenre = b.genre.toLowerCase();

      int score(String t, String au, String g) {
        if (t == q) return 100;
        if (t.startsWith(q)) return 90;
        if (t.contains(q)) return 80;
        if (au == q) return 60;
        if (au.startsWith(q)) return 55;
        if (au.contains(q)) return 50;
        if (g == q) return 30;
        if (g.startsWith(q)) return 25;
        if (g.contains(q)) return 20;
        return 0;
      }

      final sa = score(aTitle, aAuthor, aGenre);
      final sb = score(bTitle, bAuthor, bGenre);
      if (sa != sb) return sb.compareTo(sa);
      return b.rating.compareTo(a.rating);
    });

    return books.take(limit).toList();
  }

  /// Fetches books for trending derivation: bestsellers + top-rated books.
  Future<List<Book>> fetchTrendingBooks() async {
    final futures = await Future.wait([
      _booksRef()
          .where('isBestseller', isEqualTo: true)
          .orderBy('rating', descending: true)
          .limit(30)
          .get(),
      _booksRef()
          .orderBy('rating', descending: true)
          .limit(30)
          .get(),
    ]);
    final seen = <String>{};
    final books = <Book>[];
    for (final snap in futures) {
      for (final book in _toBooks(snap)) {
        if (seen.add(book.id)) books.add(book);
      }
    }
    return books;
  }

  /// Fetches a limited catalog for suggestion/typo detection.
  Future<List<Book>> fetchAllBooksForSuggestions() async {
    final snap = await _booksRef().limit(200).get();
    return _toBooks(snap);
  }

  /// Fetches the actual min/max price from the book catalog.
  /// Returns (min: 0, max: 5000) as fallback if no books exist.
  Future<({double min, double max})> fetchPriceRange() async {
    try {
      final low = await _booksRef().orderBy('price').limit(1).get();
      final high = await _booksRef().orderBy('price', descending: true).limit(1).get();
      final minPrice = low.docs.isNotEmpty
          ? (low.docs.first.data()['price'] as num?)?.toDouble() ?? 0
          : 0.0;
      final maxPrice = high.docs.isNotEmpty
          ? (high.docs.first.data()['price'] as num?)?.toDouble() ?? 5000
          : 5000.0;
      return (min: minPrice, max: maxPrice);
    } catch (_) {
      return (min: 0.0, max: 5000.0);
    }
  }

  /// Prefix-based title search used for live suggestions.
  Stream<List<Book>> streamSearchSuggestions(String query, {int limit = 8}) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return Stream.value(const []);
    return _booksRef()
        .limit(200)
        .snapshots()
        .map((snap) {
      final books = <Book>[];
      for (final doc in snap.docs) {
        final data = doc.data();
        final title = (data['title'] as String? ?? '').toLowerCase();
        if (title.contains(q)) {
          books.add(Book.fromMap(doc.id, data));
          if (books.length >= limit) break;
        }
      }
      return books;
    });
  }

  Stream<List<Book>> streamAllBooks({int limit = AppConfig.pageSize}) {
    return _booksRef()
        .limit(limit)
        .snapshots()
        .map((snap) {
      debugPrint('[streamAllBooks] snapshot docs=${snap.docs.length}');
      return _toBooks(snap);
    });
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

  /// Paginated feed for the "Explore All Books" section on the home screen.
  /// Orders by `createdAt` descending so newest books appear first.
  Future<({List<Book> books, DocumentSnapshot<Map<String, dynamic>>? lastDoc})>
      fetchFeedPage({
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
    int limit = AppConfig.feedPageSize,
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

  /// Paginated feed filtered by new arrivals.
  Future<({List<Book> books, DocumentSnapshot<Map<String, dynamic>>? lastDoc})>
      fetchFeedNewArrivalsPage({
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
    int limit = AppConfig.feedPageSize,
  }) async {
    var query = _booksRef()
        .where('isNewArrival', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .limit(limit);
    if (startAfter != null) query = query.startAfterDocument(startAfter);
    final snap = await query.get();
    return (
      books: _toBooks(snap),
      lastDoc: snap.docs.isEmpty ? null : snap.docs.last,
    );
  }

  /// Paginated feed filtered by bestsellers (ordered by rating).
  Future<({List<Book> books, DocumentSnapshot<Map<String, dynamic>>? lastDoc})>
      fetchFeedPopularPage({
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
    int limit = AppConfig.feedPageSize,
  }) async {
    var query = _booksRef()
        .where('isBestseller', isEqualTo: true)
        .orderBy('rating', descending: true)
        .limit(limit);
    if (startAfter != null) query = query.startAfterDocument(startAfter);
    final snap = await query.get();
    return (
      books: _toBooks(snap),
      lastDoc: snap.docs.isEmpty ? null : snap.docs.last,
    );
  }

  /// Paginated feed for top-reviewed books (ordered by reviewCount desc).
  Future<({List<Book> books, DocumentSnapshot<Map<String, dynamic>>? lastDoc})>
      fetchFeedTopReviewedPage({
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
    int limit = AppConfig.feedPageSize,
  }) async {
    var query = _booksRef()
        .orderBy('reviewCount', descending: true)
        .limit(limit);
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
  // AUTHORS
  // ==========================================================================

  CollectionReference<Map<String, dynamic>> _authorsRef() =>
      _db.collection(Collections.authors);

  Stream<List<Author>> streamPopularAuthors({int limit = 20}) {
    return _authorsRef()
        .where('isPopular', isEqualTo: true)
        .orderBy('name')
        .limit(limit)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => Author.fromMap(d.id, d.data()))
            .toList());
  }

  Stream<List<Author>> streamAllAuthors() {
    return _authorsRef()
        .orderBy('name')
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => Author.fromMap(d.id, d.data()))
            .toList());
  }

  Future<List<Author>> fetchAllAuthors() async {
    final snap = await _authorsRef().orderBy('name').get();
    return snap.docs
        .map((d) => Author.fromMap(d.id, d.data()))
        .toList();
  }

  Stream<List<Book>> streamBooksByAuthorId(String authorId, {int limit = 50}) {
    return _booksRef()
        .where('authorId', isEqualTo: authorId)
        .limit(limit)
        .snapshots()
        .map(_toBooks);
  }

  Stream<List<Book>> streamBooksByAuthor({
    required String authorId,
    required String authorName,
    int limit = 50,
  }) {
    return _booksRef().snapshots().map((snap) {
      final books = _toBooks(snap);
      final normName = authorName.trim().toLowerCase();
      return books.where((b) {
        if (authorId.isNotEmpty && b.authorId == authorId) return true;
        if (normName.isNotEmpty &&
            b.author.trim().toLowerCase() == normName) {
          return true;
        }
        return false;
      }).take(limit).toList();
    });
  }

  Future<int> countBooksByAuthorId(String authorId) async {
    final snap = await _booksRef()
        .where('authorId', isEqualTo: authorId)
        .get();
    return snap.docs.length;
  }

  String newAuthorId() => _authorsRef().doc().id;

  Future<void> createAuthor(Author author) {
    return _authorsRef().doc(author.id).set(author.toMap());
  }

  Future<void> updateAuthor(String id, Map<String, dynamic> data) {
    data['updatedAt'] = DateTime.now();
    return _authorsRef().doc(id).update(data);
  }

  Future<void> deleteAuthor(String id) => _authorsRef().doc(id).delete();

  Future<Author?> fetchAuthor(String id) async {
    final snap = await _authorsRef().doc(id).get();
    if (!snap.exists) return null;
    return Author.fromMap(snap.id, snap.data() ?? {});
  }

  Stream<Author?> streamAuthor(String id) {
    return _authorsRef().doc(id).snapshots().map((snap) {
      if (!snap.exists) return null;
      return Author.fromMap(snap.id, snap.data() ?? {});
    });
  }

  Stream<int> streamAuthorCount() {
    return _authorsRef().snapshots().map((s) => s.docs.length);
  }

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

  String newCategoryId() => _db.collection(Collections.categories).doc().id;

  Future<void> createCategory(Category category) async {
    final data = category.toMap();
    data['createdAt'] = FieldValue.serverTimestamp();
    data['updatedAt'] = FieldValue.serverTimestamp();
    debugPrint('[FirestoreService] Creating category: ${category.name} (id=${category.id})');
    await _db
        .collection(Collections.categories)
        .doc(category.id)
        .set(data);
    debugPrint('[FirestoreService] Category created successfully: ${category.id}');
  }

  Future<void> updateCategory(String id, Map<String, dynamic> data) async {
    data['updatedAt'] = FieldValue.serverTimestamp();
    debugPrint('[FirestoreService] Updating category: $id');
    await _db.collection(Collections.categories).doc(id).update(data);
    debugPrint('[FirestoreService] Category updated successfully: $id');
  }

  Future<void> deleteCategory(String id) async {
    debugPrint('[FirestoreService] Deleting category: $id');
    await _db.collection(Collections.categories).doc(id).delete();
    debugPrint('[FirestoreService] Category deleted successfully: $id');
  }

  /// Returns true if a category with the given [name] already exists.
  /// Optionally excludes [excludeId] (used when editing to skip the current doc).
  Future<bool> categoryNameExists(String name, {String? excludeId}) async {
    final trimmed = name.trim();
    final snap = await _db
        .collection(Collections.categories)
        .where('name', isEqualTo: trimmed)
        .limit(10)
        .get();
    if (excludeId != null) {
      return snap.docs.any((d) => d.id != excludeId);
    }
    return snap.docs.isNotEmpty;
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
            originalPrice: bookSnaps[i].exists
                ? ((bookSnaps[i].data()?['price'] as num?)?.toDouble() ??
                    cartItems[i].priceAtTime)
                : cartItems[i].priceAtTime,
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
  final String imageUrl;
  final int bookCount;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Category({
    required this.id,
    required this.name,
    required this.iconName,
    this.imageUrl = '',
    this.bookCount = 0,
    this.createdAt,
    this.updatedAt,
  });

  factory Category.fromMap(String id, Map<String, dynamic> map) {
    return Category(
      id: id,
      name: map['name'] as String? ?? id,
      iconName: map['iconName'] as String? ?? 'menu_book',
      imageUrl: map['imageUrl'] as String? ?? '',
      bookCount: (map['bookCount'] as num?)?.toInt() ?? 0,
      createdAt: (map['createdAt'] as dynamic)?.toDate(),
      updatedAt: (map['updatedAt'] as dynamic)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'iconName': iconName,
      'imageUrl': imageUrl,
      'bookCount': bookCount,
      if (createdAt != null) 'createdAt': createdAt,
      if (updatedAt != null) 'updatedAt': updatedAt,
    };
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