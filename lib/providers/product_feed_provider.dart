import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../config/constants.dart';
import '../models/book.dart';
import '../services/firestore_service.dart';

/// Feed filter tabs.
enum FeedFilter {
  all,
  newArrivals,
  popular,
  topReviewed,
}

/// Manages the paginated product feed.
///
/// Uses cursor-based Firestore pagination (startAfterDocument) with per-filter state
/// and strict Firestore document-ID deduplication.
class ProductFeedProvider extends ChangeNotifier {
  ProductFeedProvider({required FirestoreService firestore})
      : _firestore = firestore;

  final FirestoreService _firestore;

  // ---------------------------------------------------------------------------
  // Per-filter state
  // ---------------------------------------------------------------------------

  final Map<FeedFilter, List<Book>> _pages = {};
  final Map<FeedFilter, DocumentSnapshot<Map<String, dynamic>>?> _cursors = {};
  final Map<FeedFilter, bool> _hasMore = {};
  final Set<FeedFilter> _loading = {};
  final Map<FeedFilter, String?> _errors = {};

  FeedFilter _activeFilter = FeedFilter.all;
  bool _initialized = false;

  // ---------------------------------------------------------------------------
  // Public getters
  // ---------------------------------------------------------------------------

  FeedFilter get activeFilter => _activeFilter;
  bool get isInitialized => _initialized;

  /// Returns unique books for active filter by Firestore document ID.
  List<Book> get books {
    final raw = _pages[_activeFilter] ?? const [];
    final seen = <String>{};
    final unique = <Book>[];
    for (final b in raw) {
      if (seen.add(b.id)) {
        unique.add(b);
      }
    }
    return unique;
  }

  bool get isLoading => _loading.contains(_activeFilter);
  bool get hasMore => _hasMore[_activeFilter] ?? true;
  String? get error => _errors[_activeFilter];

  bool get isEmpty => books.isEmpty && !isLoading;
  bool get isLoadingNextPage =>
      _loading.contains(_activeFilter) && books.isNotEmpty;

  /// Whether a specific filter has cached data.
  bool hasCachedData(FeedFilter filter) =>
      (_pages[filter]?.isNotEmpty ?? false);

  // ---------------------------------------------------------------------------
  // Filter switching
  // ---------------------------------------------------------------------------

  void setFilter(FeedFilter filter) {
    if (_activeFilter == filter) return;
    _activeFilter = filter;
    notifyListeners();

    if (!hasCachedData(filter)) {
      loadInitial();
    }
  }

  // ---------------------------------------------------------------------------
  // Pagination
  // ---------------------------------------------------------------------------

  /// Loads the first page for the active filter.
  Future<void> loadInitial() async {
    final filter = _activeFilter;
    if (_loading.contains(filter)) return;

    _loading.add(filter);
    _errors[filter] = null;
    notifyListeners();

    try {
      final result = await _fetchPage(filter, startAfter: null);
      final seen = <String>{};
      final uniqueBooks = <Book>[];
      for (final b in result.books) {
        if (seen.add(b.id)) {
          uniqueBooks.add(b);
        }
      }

      _pages[filter] = uniqueBooks;
      _cursors[filter] = result.lastDoc;
      _hasMore[filter] = result.books.length >= AppConfig.feedPageSize;
      _initialized = true;
    } catch (e) {
      _errors[filter] = e.toString();
      debugPrint('[ProductFeed] loadInitial error: $e');
    } finally {
      _loading.remove(filter);
      notifyListeners();
    }
  }

  /// Loads the next page for the active filter.
  Future<void> loadNextPage() async {
    final filter = _activeFilter;
    if (_loading.contains(filter)) return;
    if (!(_hasMore[filter] ?? true)) return;

    _loading.add(filter);
    _errors[filter] = null;
    notifyListeners();

    try {
      final result = await _fetchPage(
        filter,
        startAfter: _cursors[filter],
      );

      if (result.books.isEmpty) {
        _hasMore[filter] = false;
      } else {
        final existing = _pages[filter] ?? const [];
        final existingIds = existing.map((b) => b.id).toSet();
        final newBooks = <Book>[];
        for (final b in result.books) {
          if (existingIds.add(b.id)) {
            newBooks.add(b);
          }
        }

        _pages[filter] = [...existing, ...newBooks];
        _cursors[filter] = result.lastDoc;

        if (result.books.length < AppConfig.feedPageSize) {
          _hasMore[filter] = false;
        }
      }
    } catch (e) {
      _errors[filter] = e.toString();
      debugPrint('[ProductFeed] loadNextPage error: $e');
    } finally {
      _loading.remove(filter);
      notifyListeners();
    }
  }

  /// Retries the last failed page load.
  Future<void> retry() async {
    final filter = _activeFilter;
    if (_pages[filter]?.isEmpty ?? true) {
      return loadInitial();
    }
    return loadNextPage();
  }

  /// Force-refresh the active filter from the beginning.
  Future<void> refresh() async {
    final filter = _activeFilter;
    _pages[filter] = [];
    _cursors[filter] = null;
    _hasMore[filter] = true;
    _errors[filter] = null;
    _initialized = false;
    notifyListeners();
    await loadInitial();
  }

  // ---------------------------------------------------------------------------
  // Internal fetch dispatch
  // ---------------------------------------------------------------------------

  Future<({List<Book> books, DocumentSnapshot<Map<String, dynamic>>? lastDoc})>
      _fetchPage(
    FeedFilter filter, {
    required DocumentSnapshot<Map<String, dynamic>>? startAfter,
  }) async {
    switch (filter) {
      case FeedFilter.all:
        return _firestore.fetchFeedPage(startAfter: startAfter);
      case FeedFilter.newArrivals:
        return _firestore.fetchFeedNewArrivalsPage(startAfter: startAfter);
      case FeedFilter.popular:
        return _firestore.fetchFeedPopularPage(startAfter: startAfter);
      case FeedFilter.topReviewed:
        return _firestore.fetchFeedTopReviewedPage(startAfter: startAfter);
    }
  }
}
