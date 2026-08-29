import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../config/constants.dart';
import '../../models/book.dart';
import '../../providers/book_provider.dart';
import '../../widgets/book_card.dart';
import '../../widgets/shimmer_widgets.dart';
import 'filter_bottom_sheet.dart';
import 'widgets/active_filter_chips.dart';
import 'widgets/discover_section.dart';
import 'widgets/search_suggestions.dart';
import 'widgets/smart_empty_state.dart';
import 'widgets/special_deals_section.dart';
import 'widgets/popular_topics.dart';

/// Premium full-screen search experience: recent searches, discovery,
/// trending, live suggestions, filterable results, and smart empty states.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();

  List<String> _recentSearches = const [];
  bool _submitted = false;
  bool _filtering = false;
  String _activeQuery = '';

  // Filters
  double _minPrice = 0;
  double _maxPrice = 5000;
  Set<String> _genres = {};
  double _minRating = 0;
  bool _inStockOnly = false;
  BookSort _sort = BookSort.relevance;

  // Dynamic price range from catalog
  double _priceRangeMax = 5000;

  @override
  void initState() {
    super.initState();
    _loadRecent();
    _loadPriceRange();
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Recent searches persistence
  // ---------------------------------------------------------------------------

  Future<void> _loadRecent() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(AppConfig.recentSearchesKey) ?? const [];
    if (mounted) setState(() => _recentSearches = list);
  }

  Future<void> _loadPriceRange() async {
    try {
      final provider = context.read<BookProvider>();
      final range = await provider.fetchPriceRange();
      if (!mounted) return;
      setState(() {
        _priceRangeMax = range.max > 0 ? range.max : 5000;
        // Update current filter if it was at the old default
        if (_maxPrice == 5000 && _priceRangeMax != 5000) {
          _maxPrice = _priceRangeMax;
        }
      });
    } catch (_) {}
  }

  Future<void> _saveRecent(String query) async {
    final q = query.trim();
    if (q.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final updated = [
      q,
      ..._recentSearches.where((s) => s != q),
    ].take(AppConfig.recentSearchLimit).toList();
    _recentSearches = updated;
    await prefs.setStringList(AppConfig.recentSearchesKey, updated);
  }

  Future<void> _removeRecent(String query) async {
    final updated = _recentSearches.where((s) => s != query).toList();
    setState(() => _recentSearches = updated);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(AppConfig.recentSearchesKey, updated);
  }

  Future<void> _clearAllRecent() async {
    setState(() => _recentSearches = const []);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppConfig.recentSearchesKey);
  }

  // ---------------------------------------------------------------------------
  // Search handlers
  // ---------------------------------------------------------------------------

  void _onChanged(String value) {
    setState(() => _submitted = false);
    _activeQuery = value;
    if (value.trim().isEmpty) {
      context.read<BookProvider>().clearSearch();
      return;
    }
    context.read<BookProvider>().search(value);
  }

  void _onSubmit(String value) {
    final q = value.trim();
    if (q.isEmpty) return;
    _saveRecent(q);
    setState(() {
      _submitted = true;
      _activeQuery = q;
    });
    _focusNode.unfocus();
    context.read<BookProvider>().searchNow(q);
  }

  void _onSuggestionTap(String text) {
    _controller.text = text;
    _onSubmit(text);
  }

  void _onCategoryTap(String genre) {
    _controller.text = genre;
    _onSubmit(genre);
  }

  void _onGenreBrowse(String genre) {
    Navigator.of(context).pushNamed(AppRoutes.genreBooks, arguments: genre);
  }

  void _onRecentTap(String term) {
    _controller.text = term;
    _saveRecent(term);
    setState(() {
      _submitted = true;
      _activeQuery = term;
    });
    _focusNode.unfocus();
    context.read<BookProvider>().searchNow(term);
  }

  void _clearSearch() {
    _controller.clear();
    context.read<BookProvider>().clearSearch();
    setState(() {
      _submitted = false;
      _activeQuery = '';
    });
  }

  // ---------------------------------------------------------------------------
  // Filters
  // ---------------------------------------------------------------------------

  Future<void> _openFilters() async {
    final result = await showModalBottomSheet<FilterResult>(
      context: context,
      isScrollControlled: true,
      builder: (_) => FilterBottomSheet(
        initial: FilterResult(
          minPrice: _minPrice,
          maxPrice: _maxPrice,
          defaultMaxPrice: _priceRangeMax,
          genres: _genres,
          minRating: _minRating,
          inStockOnly: _inStockOnly,
          sort: _sort,
        ),
        maxPriceCap: _priceRangeMax,
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      _minPrice = result.minPrice;
      _maxPrice = result.maxPrice;
      _genres = result.genres;
      _minRating = result.minRating;
      _inStockOnly = result.inStockOnly;
      _sort = result.sort;
      _filtering = result.isActive;
    });
  }

  List<Book> _applyFilters(List<Book> books) {
    var result = books
        .where((b) =>
            b.effectivePrice >= _minPrice && b.effectivePrice <= _maxPrice)
        .where((b) => _genres.isEmpty || _genres.contains(b.genre))
        .where((b) => b.rating >= _minRating)
        .where((b) => !_inStockOnly || b.inStock)
        .toList();

    switch (_sort) {
      case BookSort.relevance:
        final q = _activeQuery.toLowerCase();
        result.sort((a, b) {
          final sa = _relevanceScore(a, q);
          final sb = _relevanceScore(b, q);
          if (sa != sb) return sb.compareTo(sa);
          return b.rating.compareTo(a.rating);
        });
      case BookSort.priceLowHigh:
        result.sort(
            (a, b) => a.effectivePrice.compareTo(b.effectivePrice));
      case BookSort.priceHighLow:
        result.sort(
            (a, b) => b.effectivePrice.compareTo(a.effectivePrice));
      case BookSort.popularity:
        result.sort((a, b) => b.rating.compareTo(a.rating));
      case BookSort.newest:
        result.sort((a, b) =>
            (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
    }
    return result;
  }

  /// Relevance score: title match > author match > genre match.
  /// Exact prefix match scores higher than contains match.
  int _relevanceScore(Book book, String query) {
    if (query.isEmpty) return 0;
    final title = book.title.toLowerCase();
    final author = book.author.toLowerCase();
    final genre = book.genre.toLowerCase();

    if (title == query) return 100;
    if (title.startsWith(query)) return 90;
    if (title.contains(query)) return 80;

    if (author == query) return 60;
    if (author.startsWith(query)) return 55;
    if (author.contains(query)) return 50;

    if (genre == query) return 30;
    if (genre.startsWith(query)) return 25;
    if (genre.contains(query)) return 20;

    return 0;
  }

  List<FilterChipData> _buildActiveChips() {
    final chips = <FilterChipData>[];
    for (final g in _genres) {
      chips.add(FilterChipData(label: g, value: g));
    }
    if (_minRating > 0) {
      chips.add(FilterChipData(label: '${_minRating.round()}+ Stars', value: _minRating));
    }
    if (_inStockOnly) {
      chips.add(const FilterChipData(label: 'In Stock', value: 'stock'));
    }
    if (_minPrice > 0 || _maxPrice < _priceRangeMax) {
      chips.add(FilterChipData(
        label: 'PKR ${_minPrice.round()} - ${_maxPrice.round()}',
        value: 'price',
      ));
    }
    if (_sort != BookSort.relevance) {
      chips.add(FilterChipData(label: 'Sorted', value: _sort));
    }
    return chips;
  }

  void _removeChip(int index) {
    final chips = _buildActiveChips();
    if (index >= chips.length) return;
    final chip = chips[index];

    setState(() {
      if (chip.value is String && chip.value == 'stock') {
        _inStockOnly = false;
      } else if (chip.value is double) {
        _minRating = 0;
      } else if (chip.value is BookSort) {
        _sort = BookSort.relevance;
      } else if (chip.value == 'price') {
        _minPrice = 0;
        _maxPrice = _priceRangeMax;
      } else if (chip.value is String) {
        _genres.remove(chip.value);
      }
      _filtering = _buildActiveChips().isNotEmpty;
    });
  }

  void _clearAllFilters() {
    setState(() {
      _minPrice = 0;
      _maxPrice = _priceRangeMax;
      _genres = {};
      _minRating = 0;
      _inStockOnly = false;
      _sort = BookSort.relevance;
      _filtering = false;
    });
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<BookProvider>();
    final query = _controller.text.trim();
    final showSuggestions = !_submitted && _focusNode.hasFocus && query.isNotEmpty;
    final showInitial = !_submitted && query.isEmpty;
    final isSearching = provider.searching;
    final hasResults = provider.searchResults.isNotEmpty;
    final showResults = _submitted || (query.isNotEmpty && hasResults);
    final activeChips = _buildActiveChips();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildSearchBar(context, query, showResults: showResults),
            if (showResults && activeChips.isNotEmpty)
              ActiveFilterChips(
                chips: activeChips,
                onRemove: _removeChip,
                onClearAll: _clearAllFilters,
              ),
            Expanded(
              child: _buildBody(
                provider: provider,
                query: query,
                showInitial: showInitial,
                showSuggestions: showSuggestions,
                showResults: showResults,
                isSearching: isSearching,
                hasResults: hasResults,
                activeChips: activeChips,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Search bar
  // ---------------------------------------------------------------------------

  Widget _buildSearchBar(BuildContext context, String query, {required bool showResults}) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          bottom: BorderSide(color: theme.dividerColor, width: 0.5),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 44,
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest
                    .withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(14),
              ),
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                textInputAction: TextInputAction.search,
                onChanged: _onChanged,
                onSubmitted: _onSubmit,
                style: theme.textTheme.bodyMedium,
                decoration: InputDecoration(
                  hintText: 'Search books, authors, ISBN or topics...',
                  hintStyle: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                  ),
                  border: InputBorder.none,
                  filled: false,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: theme.colorScheme.onSurfaceVariant,
                    size: 20,
                  ),
                  prefixIconConstraints:
                      const BoxConstraints(minWidth: 40, minHeight: 40),
                  suffixIcon: query.isNotEmpty
                      ? IconButton(
                          onPressed: _clearSearch,
                          icon: Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          tooltip: 'Clear',
                        )
                      : null,
                ),
              ),
            ),
          ),
          if (showResults) ...[
            const SizedBox(width: 8),
            _FilterButton(
              onTap: _openFilters,
              isActive: _filtering,
            ),
          ],
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Body
  // ---------------------------------------------------------------------------

  Widget _buildBody({
    required BookProvider provider,
    required String query,
    required bool showInitial,
    required bool showSuggestions,
    required bool showResults,
    required bool isSearching,
    required bool hasResults,
    required List<FilterChipData> activeChips,
  }) {
    // Loading
    if (isSearching && showResults) {
      return _buildLoadingState();
    }

    // Live suggestions while typing
    if (showSuggestions) {
      return ListView(
        padding: const EdgeInsets.only(top: 4),
        children: [
          SearchSuggestions(
            query: query,
            onSuggestionTap: _onSuggestionTap,
            onCategoryTap: _onCategoryTap,
          ),
        ],
      );
    }

    // Initial state (no query, no submission)
    if (showInitial) {
      return _buildInitialState();
    }

    // Results state
    if (showResults) {
      final raw = provider.searchResults;
      final books = _applyFilters(raw);

      if (raw.isEmpty) {
        return SmartEmptyState(
          query: _activeQuery.isNotEmpty ? _activeQuery : query,
          onSuggestionTap: _onSuggestionTap,
          onBrowseTap: () {
            // Scroll to top or show categories
          },
        );
      }

      if (books.isEmpty) {
        return _buildFilterEmptyState();
      }

      return _buildResultsList(books, raw.length);
    }

    // Default: show initial
    return _buildInitialState();
  }

  // ---------------------------------------------------------------------------
  // Initial state
  // ---------------------------------------------------------------------------

  Widget _buildInitialState() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),

          // Recent Searches
          if (_recentSearches.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Row(
                children: [
                  Container(
                    width: 4,
                    height: 18,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Recent Searches',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: _clearAllRecent,
                    child: Text(
                      'Clear all',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: AppColors.error,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            for (final term in _recentSearches)
              _RecentSearchTile(
                term: term,
                onTap: () => _onRecentTap(term),
                onRemove: () => _removeRecent(term),
              ),
            const SizedBox(height: 8),
          ],

          // 50% OFF Special Deals
          const SpecialDealsSection(),

          const SizedBox(height: 4),

          // Popular Topics
          PopularTopics(onTap: _onSuggestionTap),

          const SizedBox(height: 4),

          // Browse by Genre
          BrowseByGenre(onGenreTap: _onGenreBrowse),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Loading state
  // ---------------------------------------------------------------------------

  Widget _buildLoadingState() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(
            children: [
              SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Searching...',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
          ),
        ),
        const Expanded(child: ShimmerBookGrid()),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Results list
  // ---------------------------------------------------------------------------

  Widget _buildResultsList(List<Book> books, int totalCount) {
    final theme = Theme.of(context);
    final sortLabels = {
      BookSort.relevance: 'Most Relevant',
      BookSort.popularity: 'Highest Rated',
      BookSort.priceLowHigh: 'Price: Low to High',
      BookSort.priceHighLow: 'Price: High to Low',
      BookSort.newest: 'Newest',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RichText(
                text: TextSpan(
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  children: [
                    const TextSpan(text: 'Search results for '),
                    TextSpan(
                      text: '"$_activeQuery"',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '$totalCount book${totalCount == 1 ? '' : 's'} found',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        // Sort chips
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              _SortDropdown(
                currentSort: _sort,
                sortLabels: sortLabels,
                onSelected: (s) => setState(() => _sort = s),
              ),
              const SizedBox(width: 8),
              Text(
                '${books.length} result${books.length == 1 ? '' : 's'}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 16,
              crossAxisSpacing: 14,
              childAspectRatio: 0.48,
            ),
            itemCount: books.length,
            itemBuilder: (context, i) => BookCard(
              book: books[i],
              hero: true,
              onTap: () => Navigator.of(context).pushNamed(
                AppRoutes.bookDetail,
                arguments: books[i].id,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Filter empty state
  // ---------------------------------------------------------------------------

  Widget _buildFilterEmptyState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.filter_alt_off_rounded,
                size: 48,
                color: AppColors.primary.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'No books match your filters',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Try widening the price range or removing some filters.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _clearAllFilters,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Reset Filters'),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Supporting widgets
// ---------------------------------------------------------------------------

class _FilterButton extends StatelessWidget {
  const _FilterButton({required this.onTap, required this.isActive});

  final VoidCallback onTap;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: isActive
          ? AppColors.primary.withValues(alpha: 0.1)
          : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          child: Badge(
            isLabelVisible: isActive,
            backgroundColor: AppColors.primary,
            child: Icon(
              Icons.tune_rounded,
              size: 20,
              color: isActive
                  ? AppColors.primary
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

class _RecentSearchTile extends StatelessWidget {
  const _RecentSearchTile({
    required this.term,
    required this.onTap,
    required this.onRemove,
  });

  final String term;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(
          Icons.history_rounded,
          size: 18,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      title: Text(
        term,
        style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
      ),
      trailing: GestureDetector(
        onTap: onRemove,
        child: Icon(
          Icons.close,
          size: 16,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      onTap: onTap,
    );
  }
}

class _SortDropdown extends StatelessWidget {
  const _SortDropdown({
    required this.currentSort,
    required this.sortLabels,
    required this.onSelected,
  });

  final BookSort currentSort;
  final Map<BookSort, String> sortLabels;
  final ValueChanged<BookSort> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PopupMenuButton<BookSort>(
      onSelected: onSelected,
      offset: const Offset(0, 36),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.sort, size: 16, color: AppColors.primary),
            const SizedBox(width: 4),
            Text(
              sortLabels[currentSort] ?? 'Sort',
              style: theme.textTheme.labelMedium?.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 2),
            Icon(Icons.arrow_drop_down, size: 18, color: AppColors.primary),
          ],
        ),
      ),
      itemBuilder: (context) => [
        for (final entry in sortLabels.entries)
          PopupMenuItem<BookSort>(
            value: entry.key,
            child: Row(
              children: [
                if (entry.key == currentSort)
                  Icon(Icons.check, size: 16, color: AppColors.primary)
                else
                  const SizedBox(width: 16),
                const SizedBox(width: 8),
                Text(entry.value),
              ],
            ),
          ),
      ],
    );
  }
}
