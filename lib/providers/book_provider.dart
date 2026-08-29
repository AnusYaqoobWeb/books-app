import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../config/constants.dart';
import '../models/book.dart';
import '../services/firestore_service.dart';
import '../utils/error_mapper.dart';

/// Catalog + admin book state: search with debounce, genre browsing with
/// pagination, and admin book CRUD.
class BookProvider extends ChangeNotifier {
  BookProvider({required FirestoreService firestore}) : _firestore = firestore;

  final FirestoreService _firestore;

  // ---------------------------------------------------------------------------
  // Search (debounced)
  // ---------------------------------------------------------------------------

  String _searchQuery = '';
  Timer? _debounce;
  List<Book> _searchResults = const [];
  bool _searching = false;

  String get searchQuery => _searchQuery;
  List<Book> get searchResults => _searchResults;
  bool get searching => _searching;

  /// Debounced (500ms) full-text search across title/author/genre.
  void search(String query) {
    _searchQuery = query;
    _debounce?.cancel();
    if (query.trim().isEmpty) {
      _searchResults = const [];
      _searching = false;
      notifyListeners();
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 500), () async {
      _searching = true;
      notifyListeners();
      try {
        _searchResults = await _firestore.searchBooks(query);
      } catch (_) {
        _searchResults = const [];
      } finally {
        _searching = false;
        notifyListeners();
      }
    });
  }

  /// Immediate (non-debounced) search — used on submit / recent-search tap.
  Future<void> searchNow(String query) async {
    _searchQuery = query;
    _debounce?.cancel();
    if (query.trim().isEmpty) {
      _searchResults = const [];
      _searching = false;
      notifyListeners();
      return;
    }
    _searching = true;
    notifyListeners();
    try {
      _searchResults = await _firestore.searchBooks(query);
    } catch (_) {
      _searchResults = const [];
    } finally {
      _searching = false;
      notifyListeners();
    }
  }

  void clearSearch() {
    _debounce?.cancel();
    _searchQuery = '';
    _searchResults = const [];
    _searching = false;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Trending + suggestion helpers
  // ---------------------------------------------------------------------------

  /// Fetches books for trending derivation (bestsellers + high-rated).
  Future<List<Book>> fetchTrendingBooks() async {
    try {
      return await _firestore.fetchTrendingBooks();
    } catch (_) {
      return const [];
    }
  }

  /// Fetches all books for suggestion/typo detection (limited, efficient).
  Future<List<Book>> fetchAllBooksForSuggestions() async {
    try {
      return await _firestore.fetchAllBooksForSuggestions();
    } catch (_) {
      return const [];
    }
  }

  /// Fetches the actual min/max price from the catalog.
  Future<({double min, double max})> fetchPriceRange() async {
    try {
      return await _firestore.fetchPriceRange();
    } catch (_) {
      return (min: 0.0, max: 5000.0);
    }
  }

  // ---------------------------------------------------------------------------
  // Genre browsing with pagination
  // ---------------------------------------------------------------------------

  final Map<String, List<Book>> _genrePages = {};
  final Map<String, DocumentSnapshot<Map<String, dynamic>>?> _genreCursors = {};
  final Map<String, bool> _genreHasMore = {};
  final Set<String> _genreLoading = {};

  List<Book> booksForGenre(String genre) => _genrePages[genre] ?? const [];

  bool hasMoreForGenre(String genre) => _genreHasMore[genre] ?? true;

  bool isLoadingGenre(String genre) => _genreLoading.contains(genre);

  Future<void> loadGenrePage(String genre, {bool refresh = false}) async {
    if (_genreLoading.contains(genre)) return;
    if (refresh) {
      _genrePages[genre] = [];
      _genreCursors[genre] = null;
      _genreHasMore[genre] = true;
    }
    if (!(_genreHasMore[genre] ?? true)) return;
    _genreLoading.add(genre);
    notifyListeners();
    try {
      final result = await _firestore.fetchGenrePage(
        genre,
        startAfter: _genreCursors[genre],
      );
      if (result.books.isEmpty) {
        _genreHasMore[genre] = false;
      } else {
        _genreCursors[genre] = result.lastDoc;
        _genrePages[genre] = [
          ...(_genrePages[genre] ?? const []),
          ...result.books,
        ];
        if (result.books.length < AppConfig.pageSize) {
          _genreHasMore[genre] = false;
        }
      }
    } catch (_) {
    } finally {
      _genreLoading.remove(genre);
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------------------
  // Admin book management (paginated)
  // ---------------------------------------------------------------------------

  List<Book> _adminBooks = const [];
  bool _adminLoading = true;
  bool _hasMoreAdmin = true;
  DocumentSnapshot<Map<String, dynamic>>? _adminCursor;

  List<Book> get adminBooks => _adminBooks;
  bool get adminLoading => _adminLoading;
  bool get hasMoreAdmin => _hasMoreAdmin;

  Future<void> loadAdminPage({bool refresh = false}) async {
    if (refresh) {
      _adminBooks = [];
      _adminCursor = null;
      _hasMoreAdmin = true;
      _adminLoading = true;
      notifyListeners();
    }
    if (!_hasMoreAdmin) return;
    try {
      final result =
          await _firestore.fetchAllBooks(startAfter: _adminCursor);
      if (result.books.isEmpty) {
        _hasMoreAdmin = false;
      } else {
        _adminCursor = result.lastDoc;
        _adminBooks = [..._adminBooks, ...result.books];
        if (result.books.length < AppConfig.pageSize) _hasMoreAdmin = false;
      }
    } catch (_) {
    } finally {
      _adminLoading = false;
      notifyListeners();
    }
  }

  Future<void> deleteBook(String id) async {
    try {
      await _firestore.deleteBook(id);
      _adminBooks = [
        for (final b in _adminBooks)
          if (b.id != id) b,
      ];
      notifyListeners();
    } catch (e) {
      throw ErrorMapper.message(e);
    }
  }

  Future<void> updateBookFlags(
    String id, {
    bool? isBestseller,
    bool? isNewArrival,
  }) async {
    try {
      await _firestore.updateBook(id, {
        'isBestseller': ?isBestseller,
        'isNewArrival': ?isNewArrival,
      });
      _adminBooks = [
        for (final b in _adminBooks)
          if (b.id == id)
            b.copyWith(
              isBestseller: isBestseller ?? b.isBestseller,
              isNewArrival: isNewArrival ?? b.isNewArrival,
            )
          else
            b,
      ];
      notifyListeners();
    } catch (e) {
      throw ErrorMapper.message(e);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}