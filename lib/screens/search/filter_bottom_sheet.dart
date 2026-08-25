import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/constants.dart';
import '../../services/firestore_service.dart';

/// Sort options for search results.
enum BookSort { priceLowHigh, priceHighLow, popularity, newest }

/// Result of the filter bottom sheet.
class FilterResult {
  final double minPrice;
  final double maxPrice;
  final Set<String> genres;
  final BookSort sort;

  const FilterResult({
    required this.minPrice,
    required this.maxPrice,
    required this.genres,
    required this.sort,
  });

  bool get isActive =>
      minPrice != 0 || maxPrice != 5000 || genres.isNotEmpty || sort != BookSort.popularity;
}

/// Filter sheet: price range slider, multi-select genre chips and sort.
class FilterBottomSheet extends StatefulWidget {
  const FilterBottomSheet({super.key, required this.initial});

  final FilterResult initial;

  @override
  State<FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<FilterBottomSheet> {
  late double _min;
  late double _max;
  late Set<String> _genres;
  late BookSort _sort;

  static const _priceCap = 5000.0;

  @override
  void initState() {
    super.initState();
    _min = widget.initial.minPrice;
    _max = widget.initial.maxPrice;
    _genres = {...widget.initial.genres};
    _sort = widget.initial.sort;
  }

  void _reset() {
    setState(() {
      _min = 0;
      _max = _priceCap;
      _genres = {};
      _sort = BookSort.popularity;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.85,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 8, 0),
                child: Row(
                  children: [
                    Text(
                      'Filters',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: _reset,
                      child: const Text(AppStrings.reset),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Price range',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      RangeSlider(
                        values: RangeValues(_min, _max),
                        min: 0,
                        max: _priceCap,
                        divisions: 50,
                        activeColor: AppColors.primary,
                        labels: RangeLabels(
                          'PKR ${_min.round()}',
                          'PKR ${_max.round()}',
                        ),
                        onChanged: (v) => setState(() {
                          _min = v.start;
                          _max = v.end;
                        }),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _priceBox('Min', _min),
                          _priceBox('Max', _max),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'Genre',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 10),
                      StreamBuilder<List<Category>>(
                        stream: context.read<FirestoreService>().streamCategories(),
                        builder: (context, snap) {
                          final categories = snap.data ?? const <Category>[];
                          return Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final c in categories)
                                FilterChip(
                                  label: Text(c.name),
                                  selected: _genres.contains(c.name),
                                  onSelected: (sel) => setState(() {
                                    if (sel) {
                                      _genres.add(c.name);
                                    } else {
                                      _genres.remove(c.name);
                                    }
                                  }),
                                ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'Sort by',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      _sortTile(BookSort.popularity, 'Popularity'),
                      _sortTile(BookSort.newest, 'Newest'),
                      _sortTile(BookSort.priceLowHigh, 'Price: Low to High'),
                      _sortTile(BookSort.priceHighLow, 'Price: High to Low'),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(
                    FilterResult(
                      minPrice: _min,
                      maxPrice: _max,
                      genres: _genres,
                      sort: _sort,
                    ),
                  ),
                  child: const Text(AppStrings.apply),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _priceBox(String label, double value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$label: PKR ${value.round()}',
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
      ),
    );
  }

  Widget _sortTile(BookSort sort, String label) {
    return RadioGroup<BookSort>(
      groupValue: _sort,
      onChanged: (v) => setState(() => _sort = v ?? BookSort.popularity),
      child: RadioListTile<BookSort>(
        value: sort,
        title: Text(label),
        dense: true,
        contentPadding: EdgeInsets.zero,
        activeColor: AppColors.primary,
      ),
    );
  }
}