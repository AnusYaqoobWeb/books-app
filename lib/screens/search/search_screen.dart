import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../config/constants.dart';
import '../../models/book.dart';
import '../../providers/book_provider.dart';
import '../../widgets/book_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/shimmer_widgets.dart';
import 'filter_bottom_sheet.dart';

/// Search screen: debounced search, recent searches, live suggestions,
/// and filterable + sortable results.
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

  // Filters
  double _minPrice = 0;
  double _maxPrice = 5000;
  Set<String> _genres = {};
  BookSort _sort = BookSort.popularity;

  @override
  void initState() {
    super.initState();
    _loadRecent();
    _focusNode.addListener(() {
      if (_focusNode.hasFocus && _controller.text.isNotEmpty) {
        context.read<BookProvider>().search(_controller.text);
      }
    });
  }

  Future<void> _loadRecent() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(AppConfig.recentSearchesKey) ?? const [];
    if (mounted) setState(() => _recentSearches = list);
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

  void _onChanged(String value) {
    setState(() => _submitted = false);
    if (value.trim().isEmpty) {
      context.read<BookProvider>().clearSearch();
      return;
    }
    context.read<BookProvider>().search(value);
  }

  void _onSubmit(String value) {
    if (value.trim().isEmpty) return;
    _saveRecent(value);
    setState(() => _submitted = true);
    _focusNode.unfocus();
    context.read<BookProvider>().searchNow(value);
  }

  Future<void> _openFilters() async {
    final result = await showModalBottomSheet<FilterResult>(
      context: context,
      isScrollControlled: true,
      builder: (_) => FilterBottomSheet(
        initial: FilterResult(
          minPrice: _minPrice,
          maxPrice: _maxPrice,
          genres: _genres,
          sort: _sort,
        ),
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      _minPrice = result.minPrice;
      _maxPrice = result.maxPrice;
      _genres = result.genres;
      _sort = result.sort;
      _filtering = result.isActive;
    });
  }

  List<Book> _applyFilters(List<Book> books) {
    var result = books
        .where((b) => b.price >= _minPrice && b.price <= _maxPrice)
        .where((b) => _genres.isEmpty || _genres.contains(b.genre))
        .toList();
    switch (_sort) {
      case BookSort.priceLowHigh:
        result.sort((a, b) => a.price.compareTo(b.price));
      case BookSort.priceHighLow:
        result.sort((a, b) => b.price.compareTo(a.price));
      case BookSort.popularity:
        result.sort((a, b) => b.rating.compareTo(a.rating));
      case BookSort.newest:
        result.sort((a, b) =>
            (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
    }
    return result;
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<BookProvider>();
    final query = _controller.text.trim();

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          controller: _controller,
          focusNode: _focusNode,
          textInputAction: TextInputAction.search,
          onChanged: _onChanged,
          onSubmitted: _onSubmit,
          decoration: InputDecoration(
            hintText: AppStrings.searchHint,
            border: InputBorder.none,
            filled: false,
            prefixIcon: const Icon(Icons.search),
            suffixIcon: query.isNotEmpty
                ? IconButton(
                    onPressed: () {
                      _controller.clear();
                      provider.clearSearch();
                      setState(() => _submitted = false);
                    },
                    icon: const Icon(Icons.close),
                  )
                : null,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _openFilters,
            icon: Badge(
              isLabelVisible: _filtering,
              child: const Icon(Icons.tune),
            ),
            tooltip: 'Filters',
          ),
        ],
      ),
      body: _buildBody(provider, query),
    );
  }

  Widget _buildBody(BookProvider provider, String query) {
    // Suggestions / idle states while the field has focus.
    if (!_submitted && query.isEmpty) {
      return _recentSearchesView(provider);
    }
    if (provider.searching) {
      return const ShimmerBookGrid();
    }

    final raw = provider.searchResults;
    final books = _applyFilters(raw);

    if (raw.isEmpty) {
      return EmptyState(
        icon: Icons.search_off,
        title: AppStrings.noResultsTitle,
        body: AppStrings.noResultsBody,
      );
    }
    if (books.isEmpty) {
      return EmptyState(
        icon: Icons.filter_alt_off,
        title: 'No books match your filters',
        body: 'Try widening the price range or removing some genres.',
        actionLabel: 'Reset Filters',
        onAction: () => setState(() {
          _minPrice = 0;
          _maxPrice = 5000;
          _genres = {};
          _sort = BookSort.popularity;
          _filtering = false;
        }),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Text(
            '${books.length} result${books.length == 1 ? '' : 's'}'
            '${_filtering ? ' (filtered)' : ''}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.all(16),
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

  Widget _recentSearchesView(BookProvider provider) {
    final theme = Theme.of(context);
    if (_recentSearches.isEmpty) {
      return EmptyState(
        icon: Icons.travel_explore,
        title: 'Find your next read',
        body: 'Search by title, author or genre — '
            'for example "mystery", "Elena Marsh" or "The Silent Harbor".',
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Text(
              'Recent searches',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            TextButton(
              onPressed: () async {
                final prefs = await SharedPreferences.getInstance();
                await prefs.remove(AppConfig.recentSearchesKey);
                if (mounted) setState(() => _recentSearches = const []);
              },
              child: const Text('Clear'),
            ),
          ],
        ),
        const SizedBox(height: 4),
        for (final term in _recentSearches)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.history),
            title: Text(term),
            trailing: const Icon(Icons.north_west, size: 16),
            onTap: () {
              _controller.text = term;
              _saveRecent(term);
              setState(() => _submitted = true);
              provider.searchNow(term);
              _focusNode.unfocus();
            },
          ),
      ],
    );
  }
}