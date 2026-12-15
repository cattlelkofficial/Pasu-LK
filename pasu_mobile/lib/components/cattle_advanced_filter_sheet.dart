import 'package:material_ui/material_ui.dart';

import '../config/sri_lanka_constants.dart';
import '../models/cattle_filter.dart';
import '../services/formatting_service.dart';
import '../theme/pasu_spacing.dart';
import '../widgets/pasu_button.dart';
import '../widgets/pasu_district_picker.dart';
import '../widgets/pasu_overlays.dart';

/// Shared Sri Lankan district selector bottom sheet allowing `"All Districts"`.
Future<String?> showSriLankanDistrictSheet({
  required BuildContext context,
  required String selectedDistrict,
}) {
  final options = ['All Districts', ...SriLankaConstants.districts];
  return showPasuBottomSheet<String>(
    context: context,
    builder: (context) =>
        _DistrictModalSheet(options: options, selected: selectedDistrict),
  );
}

class _DistrictModalSheet extends StatefulWidget {
  const _DistrictModalSheet({required this.options, required this.selected});

  final List<String> options;
  final String selected;

  @override
  State<_DistrictModalSheet> createState() => _DistrictModalSheetState();
}

class _DistrictModalSheetState extends State<_DistrictModalSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final filtered = widget.options
        .where((o) => o.toLowerCase().contains(_query.trim().toLowerCase()))
        .toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.9,
      expand: false,
      builder: (context, scrollController) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              PasuSpacing.md,
              0,
              PasuSpacing.md,
              PasuSpacing.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Select District',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: PasuSpacing.sm),
                TextField(
                  onChanged: (value) => setState(() => _query = value),
                  decoration: const InputDecoration(
                    hintText: 'Search district...',
                    prefixIcon: Icon(Icons.search_rounded, size: 20),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              controller: scrollController,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.symmetric(horizontal: PasuSpacing.xs),
              itemCount: filtered.length,
              itemBuilder: (context, index) {
                final option = filtered[index];
                final isSelected = option == widget.selected;
                return ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(PasuSpacing.radiusMd),
                  ),
                  selected: isSelected,
                  selectedTileColor: scheme.primaryContainer.withValues(
                    alpha: 0.5,
                  ),
                  leading: Icon(
                    isSelected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color: scheme.primary,
                  ),
                  title: Text(
                    option,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                  onTap: () => Navigator.of(context).pop(option),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Reusable advanced livestock filter sheet shared across Explore, Search, and Home.
Future<CattleFilter?> showCattleAdvancedFilterSheet({
  required BuildContext context,
  required CattleFilter initialFilter,
}) {
  return showPasuBottomSheet<CattleFilter>(
    context: context,
    builder: (context) =>
        _CattleAdvancedFilterSheet(initialFilter: initialFilter),
  );
}

class _CattleAdvancedFilterSheet extends StatefulWidget {
  const _CattleAdvancedFilterSheet({required this.initialFilter});

  final CattleFilter initialFilter;

  @override
  State<_CattleAdvancedFilterSheet> createState() =>
      _CattleAdvancedFilterSheetState();
}

class _CattleAdvancedFilterSheetState
    extends State<_CattleAdvancedFilterSheet> {
  static const double _maxPriceCeiling = 1000000;

  late String _breed;
  late String _district;
  late String _gender;
  late RangeValues _priceRange;
  late ({int? min, int? max, String label}) _ageBucket;
  late double? _minYield;
  late bool _verifiedOnly;
  late CattleSortOption _sort;

  static const List<({int? min, int? max, String label})> _ageBuckets = [
    (min: null, max: null, label: 'Any age'),
    (min: 0, max: 12, label: 'Under 1 yr'),
    (min: 12, max: 36, label: '1–3 yrs'),
    (min: 36, max: 60, label: '3–5 yrs'),
    (min: 60, max: null, label: '5+ yrs'),
  ];

  @override
  void initState() {
    super.initState();
    final f = widget.initialFilter;
    _breed = f.breed;
    _district = f.district;
    _gender = f.gender;
    _priceRange = RangeValues(
      (f.minPriceLkr ?? 0).clamp(0, _maxPriceCeiling),
      (f.maxPriceLkr ?? _maxPriceCeiling).clamp(0, _maxPriceCeiling),
    );
    _ageBucket = _ageBuckets.firstWhere(
      (b) => b.min == f.minAgeMonths && b.max == f.maxAgeMonths,
      orElse: () => _ageBuckets.first,
    );
    _minYield = f.minDailyYield;
    _verifiedOnly = f.verifiedSellerOnly;
    _sort = f.sort;
  }

  void _reset() {
    setState(() {
      _breed = 'All';
      _district = 'All Districts';
      _gender = 'All';
      _priceRange = const RangeValues(0, _maxPriceCeiling);
      _ageBucket = _ageBuckets.first;
      _minYield = null;
      _verifiedOnly = false;
      _sort = CattleSortOption.newest;
    });
  }

  CattleFilter _buildFilter() {
    final hasMinPrice = _priceRange.start > 0;
    final hasMaxPrice = _priceRange.end < _maxPriceCeiling;
    return CattleFilter(
      query: widget.initialFilter.query,
      breed: _breed,
      district: _district,
      gender: _gender,
      minPriceLkr: hasMinPrice ? _priceRange.start : null,
      maxPriceLkr: hasMaxPrice ? _priceRange.end : null,
      minAgeMonths: _ageBucket.min,
      maxAgeMonths: _ageBucket.max,
      minDailyYield: _minYield,
      verifiedSellerOnly: _verifiedOnly,
      sort: _sort,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final priceLabel =
        _priceRange.start == 0 && _priceRange.end >= _maxPriceCeiling
        ? 'Any price'
        : '${FormattingService.formatLkr(_priceRange.start)} – '
              '${_priceRange.end >= _maxPriceCeiling ? 'LKR 1,000,000+' : FormattingService.formatLkr(_priceRange.end)}';

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.94,
      expand: false,
      builder: (context, scrollController) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              PasuSpacing.md,
              0,
              PasuSpacing.md,
              PasuSpacing.xs,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Filter & Sort',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                const SizedBox(width: PasuSpacing.xs),
                TextButton(onPressed: _reset, child: const Text('Reset')),
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: ListView(
              controller: scrollController,
              padding: PasuSpacing.screenPadding,
              children: [
                PasuSearchablePickerField(
                  label: 'District',
                  value: _district,
                  options: const [
                    'All Districts',
                    ...SriLankaConstants.districts,
                  ],
                  prefixIcon: Icons.location_on_outlined,
                  onSelected: (value) => setState(() => _district = value),
                ),
                const SizedBox(height: PasuSpacing.lg),
                Text('Breed', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: PasuSpacing.xs),
                Wrap(
                  spacing: PasuSpacing.xs,
                  runSpacing: PasuSpacing.xs,
                  children: [
                    for (final breed in [
                      'All',
                      ...SriLankaConstants.commonBreeds,
                    ])
                      ChoiceChip(
                        label: Text(breed),
                        selected: _breed == breed,
                        onSelected: (_) => setState(() => _breed = breed),
                      ),
                  ],
                ),
                const SizedBox(height: PasuSpacing.lg),
                Text('Gender', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: PasuSpacing.xs),
                Wrap(
                  spacing: PasuSpacing.xs,
                  runSpacing: PasuSpacing.xs,
                  children: [
                    for (final gender in ['All', ...SriLankaConstants.genders])
                      ChoiceChip(
                        label: Text(gender),
                        selected: _gender == gender,
                        onSelected: (_) => setState(() => _gender = gender),
                      ),
                  ],
                ),
                const SizedBox(height: PasuSpacing.lg),
                Container(
                  padding: const EdgeInsets.all(PasuSpacing.sm),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(PasuSpacing.radiusMd),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Text(
                            'Price (LKR)',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(width: PasuSpacing.xs),
                          Expanded(
                            child: Text(
                              priceLabel,
                              textAlign: TextAlign.end,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: scheme.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ),
                        ],
                      ),
                      SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          overlayShape: const RoundSliderOverlayShape(
                            overlayRadius: 14,
                          ),
                        ),
                        child: RangeSlider(
                          values: _priceRange,
                          min: 0,
                          max: _maxPriceCeiling,
                          divisions: 20,
                          onChanged: (values) =>
                              setState(() => _priceRange = values),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: PasuSpacing.lg),
                Text('Age', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: PasuSpacing.xs),
                Wrap(
                  spacing: PasuSpacing.xs,
                  runSpacing: PasuSpacing.xs,
                  children: [
                    for (final bucket in _ageBuckets)
                      ChoiceChip(
                        label: Text(bucket.label),
                        selected: _ageBucket == bucket,
                        onSelected: (_) => setState(() => _ageBucket = bucket),
                      ),
                  ],
                ),
                const SizedBox(height: PasuSpacing.lg),
                Text(
                  'Minimum Milk Yield',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: PasuSpacing.xs),
                Wrap(
                  spacing: PasuSpacing.xs,
                  runSpacing: PasuSpacing.xs,
                  children: [
                    for (final option in [
                      (val: null, label: 'Any'),
                      (val: 5.0, label: '5+ L/day'),
                      (val: 10.0, label: '10+ L/day'),
                      (val: 15.0, label: '15+ L/day'),
                    ])
                      ChoiceChip(
                        label: Text(option.label),
                        selected: _minYield == option.val,
                        onSelected: (_) =>
                            setState(() => _minYield = option.val),
                      ),
                  ],
                ),
                const SizedBox(height: PasuSpacing.md),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Verified sellers only'),
                  value: _verifiedOnly,
                  onChanged: (value) => setState(() => _verifiedOnly = value),
                ),
                const SizedBox(height: PasuSpacing.sm),
                Text('Sort by', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: PasuSpacing.xs),
                Wrap(
                  spacing: PasuSpacing.xs,
                  runSpacing: PasuSpacing.xs,
                  children: [
                    for (final option in CattleSortOption.values)
                      ChoiceChip(
                        label: Text(option.label),
                        selected: _sort == option,
                        onSelected: (_) => setState(() => _sort = option),
                      ),
                  ],
                ),
              ],
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: scheme.surface,
              boxShadow: PasuShadows.dock,
              border: Border(top: BorderSide(color: scheme.outlineVariant)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(PasuSpacing.md),
              child: PasuButton(
                label: 'Apply Filters',
                fullWidth: true,
                onPressed: () => Navigator.of(context).pop(_buildFilter()),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
