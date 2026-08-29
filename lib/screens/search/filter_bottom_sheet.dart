import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/constants.dart';
import '../../services/firestore_service.dart';

/// Sort options for search results.
enum BookSort { relevance, priceLowHigh, priceHighLow, popularity, newest }

/// Result of the filter bottom sheet.
class FilterResult {
  final double minPrice;
  final double maxPrice;
  final double defaultMaxPrice;
  final Set<String> genres;
  final double minRating;
  final bool inStockOnly;
  final BookSort sort;

  const FilterResult({
    required this.minPrice,
    required this.maxPrice,
    this.defaultMaxPrice = 5000,
    required this.genres,
    this.minRating = 0,
    this.inStockOnly = false,
    required this.sort,
  });

  bool get isActive =>
      minPrice != 0 ||
      maxPrice != defaultMaxPrice ||
      genres.isNotEmpty ||
      minRating > 0 ||
      inStockOnly ||
      sort != BookSort.relevance;
}

/// Premium filter sheet: price range, genre chips, rating, availability, sort.
class FilterBottomSheet extends StatefulWidget {
  const FilterBottomSheet({
    super.key,
    required this.initial,
    this.maxPriceCap = 5000,
  });

  final FilterResult initial;
  final double maxPriceCap;

  @override
  State<FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<FilterBottomSheet> {
  late double _min;
  late double _max;
  late Set<String> _genres;
  late BookSort _sort;
  late double _minRating;
  late bool _inStockOnly;

  late final double _priceCap;

  @override
  void initState() {
    super.initState();
    _priceCap = widget.maxPriceCap;
    _min = widget.initial.minPrice;
    _max = widget.initial.maxPrice;
    _genres = {...widget.initial.genres};
    _sort = widget.initial.sort;
    _minRating = widget.initial.minRating;
    _inStockOnly = widget.initial.inStockOnly;
  }

  void _reset() {
    setState(() {
      _min = 0;
      _max = _priceCap;
      _genres = {};
      _sort = BookSort.relevance;
      _minRating = 0;
      _inStockOnly = false;
    });
  }

  bool get _isActive =>
      _min != 0 ||
      _max != _priceCap ||
      _genres.isNotEmpty ||
      _minRating > 0 ||
      _inStockOnly ||
      _sort != BookSort.relevance;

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
              // Header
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
                    if (_isActive)
                      TextButton(
                        onPressed: _reset,
                        child: const Text('Reset All'),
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
                      // Price Range
                      _sectionTitle(context, 'Price Range'),
                      const SizedBox(height: 4),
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

                      // Genre
                      _sectionTitle(context, 'Genre'),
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
                                _GenreFilterChip(
                                  label: c.name,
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

                      // Rating
                      _sectionTitle(context, 'Minimum Rating'),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (var r = 0; r <= 4; r++)
                            _RatingFilterChip(
                              stars: r + 1,
                              selected: _minRating == (r + 1).toDouble(),
                              onTap: () => setState(() {
                                _minRating =
                                    _minRating == (r + 1).toDouble() ? 0 : (r + 1).toDouble();
                              }),
                            ),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // Availability
                      _sectionTitle(context, 'Availability'),
                      const SizedBox(height: 8),
                      _AvailabilitySwitch(
                        value: _inStockOnly,
                        onChanged: (v) => setState(() => _inStockOnly = v),
                      ),

                      const SizedBox(height: 24),

                      // Sort
                      _sectionTitle(context, 'Sort By'),
                      const SizedBox(height: 4),
                      _sortTile(BookSort.relevance, 'Most Relevant'),
                      _sortTile(BookSort.popularity, 'Highest Rated'),
                      _sortTile(BookSort.priceLowHigh, 'Price: Low to High'),
                      _sortTile(BookSort.priceHighLow, 'Price: High to Low'),
                      _sortTile(BookSort.newest, 'Newest'),
                    ],
                  ),
                ),
              ),

              // Apply button
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(
                    FilterResult(
                      minPrice: _min,
                      maxPrice: _max,
                      genres: _genres,
                      minRating: _minRating,
                      inStockOnly: _inStockOnly,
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

  Widget _sectionTitle(BuildContext context, String text) {
    return Text(
      text,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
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
      onChanged: (v) => setState(() => _sort = v ?? BookSort.relevance),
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

class _GenreFilterChip extends StatelessWidget {
  const _GenreFilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: onSelected,
      selectedColor: AppColors.primary.withValues(alpha: 0.12),
      checkmarkColor: AppColors.primary,
      labelStyle: theme.textTheme.bodySmall?.copyWith(
        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
        color: selected ? AppColors.primary : null,
      ),
      side: BorderSide(
        color: selected
            ? AppColors.primary.withValues(alpha: 0.3)
            : theme.dividerColor,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      padding: const EdgeInsets.symmetric(horizontal: 4),
    );
  }
}

class _RatingFilterChip extends StatelessWidget {
  const _RatingFilterChip({
    required this.stars,
    required this.selected,
    required this.onTap,
  });

  final int stars;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.accent.withValues(alpha: 0.15)
              : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
                ? AppColors.accent
                : theme.dividerColor,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ...List.generate(
              stars,
              (_) => const Icon(Icons.star_rounded, size: 14, color: AppColors.accent),
            ),
            const SizedBox(width: 4),
            Text(
              '+',
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: selected ? AppColors.accentDark : theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AvailabilitySwitch extends StatelessWidget {
  const _AvailabilitySwitch({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => onChanged(!value),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: value
                ? AppColors.success.withValues(alpha: 0.08)
                : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: value
                  ? AppColors.success.withValues(alpha: 0.3)
                  : theme.dividerColor,
            ),
          ),
          child: Row(
            children: [
              Icon(
                value ? Icons.check_circle : Icons.circle_outlined,
                size: 20,
                color: value ? AppColors.success : theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 10),
              Text(
                'In Stock Only',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              Switch.adaptive(
                value: value,
                onChanged: onChanged,
                activeTrackColor: AppColors.success,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
