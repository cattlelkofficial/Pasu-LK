import '../models/cattle_listing.dart';

/// Sort orders supported across Home, Explore, and Search cattle feeds.
enum CattleSortOption {
  newest('Newest'),
  priceLowToHigh('Lowest LKR'),
  priceHighToLow('Highest LKR'),
  highestYield('Highest Yield');

  const CattleSortOption(this.label);

  final String label;
}

/// Immutable filter & sort specification shared across Explore, Search, and Home.
class CattleFilter {
  const CattleFilter({
    this.query = '',
    this.breed = 'All',
    this.district = 'All Districts',
    this.gender = 'All',
    this.minPriceLkr,
    this.maxPriceLkr,
    this.minAgeMonths,
    this.maxAgeMonths,
    this.minDailyYield,
    this.verifiedSellerOnly = false,
    this.sort = CattleSortOption.newest,
  });

  final String query;
  final String breed;
  final String district;
  final String gender;
  final double? minPriceLkr;
  final double? maxPriceLkr;
  final int? minAgeMonths;
  final int? maxAgeMonths;
  final double? minDailyYield;
  final bool verifiedSellerOnly;
  final CattleSortOption sort;

  bool get hasBreedFilter => breed != 'All' && breed.trim().isNotEmpty;

  bool get hasDistrictFilter =>
      district != 'All Districts' && district.trim().isNotEmpty;

  bool get hasGenderFilter => gender != 'All' && gender.trim().isNotEmpty;

  bool get hasQuery => query.trim().isNotEmpty;

  bool get isEmpty =>
      !hasQuery &&
      !hasBreedFilter &&
      !hasDistrictFilter &&
      !hasGenderFilter &&
      minPriceLkr == null &&
      maxPriceLkr == null &&
      minAgeMonths == null &&
      maxAgeMonths == null &&
      minDailyYield == null &&
      !verifiedSellerOnly &&
      sort == CattleSortOption.newest;

  /// Count of active criteria excluding sort (or including non-default sort if desired).
  int get activeFilterCount =>
      (hasBreedFilter ? 1 : 0) +
      (hasDistrictFilter ? 1 : 0) +
      (hasGenderFilter ? 1 : 0) +
      (minPriceLkr != null || maxPriceLkr != null ? 1 : 0) +
      (minAgeMonths != null || maxAgeMonths != null ? 1 : 0) +
      (minDailyYield != null && minDailyYield! > 0 ? 1 : 0) +
      (verifiedSellerOnly ? 1 : 0) +
      (sort != CattleSortOption.newest ? 1 : 0);

  CattleFilter copyWith({
    String? query,
    String? breed,
    String? district,
    String? gender,
    double? minPriceLkr,
    bool clearMinPrice = false,
    double? maxPriceLkr,
    bool clearMaxPrice = false,
    int? minAgeMonths,
    bool clearMinAge = false,
    int? maxAgeMonths,
    bool clearMaxAge = false,
    double? minDailyYield,
    bool clearMinYield = false,
    bool? verifiedSellerOnly,
    CattleSortOption? sort,
  }) {
    return CattleFilter(
      query: query ?? this.query,
      breed: breed ?? this.breed,
      district: district ?? this.district,
      gender: gender ?? this.gender,
      minPriceLkr: clearMinPrice ? null : (minPriceLkr ?? this.minPriceLkr),
      maxPriceLkr: clearMaxPrice ? null : (maxPriceLkr ?? this.maxPriceLkr),
      minAgeMonths: clearMinAge ? null : (minAgeMonths ?? this.minAgeMonths),
      maxAgeMonths: clearMaxAge ? null : (maxAgeMonths ?? this.maxAgeMonths),
      minDailyYield: clearMinYield
          ? null
          : (minDailyYield ?? this.minDailyYield),
      verifiedSellerOnly: verifiedSellerOnly ?? this.verifiedSellerOnly,
      sort: sort ?? this.sort,
    );
  }

  CattleFilter clearFiltersOnly() {
    return CattleFilter(query: query);
  }

  /// Applies matching & sorting purely in Dart (useful for client refinement & unit tests).
  List<CattleListing> applyTo(List<CattleListing> items) {
    final normalizedQuery = query.trim().toLowerCase();
    final filtered = items.where((item) {
      if (hasBreedFilter && item.breed != breed) return false;
      if (hasDistrictFilter && item.district != district) return false;
      if (hasGenderFilter && item.gender != gender) return false;
      if (minPriceLkr != null && item.askingPriceLkr < minPriceLkr!) {
        return false;
      }
      if (maxPriceLkr != null && item.askingPriceLkr > maxPriceLkr!) {
        return false;
      }
      if (minAgeMonths != null &&
          (item.estimatedAgeMonths ?? 0) < minAgeMonths!) {
        return false;
      }
      if (maxAgeMonths != null &&
          (item.estimatedAgeMonths ?? 0) > maxAgeMonths!) {
        return false;
      }
      if (minDailyYield != null && item.dailyYieldLiters < minDailyYield!) {
        return false;
      }
      if (verifiedSellerOnly && !item.sellerVerified) return false;

      if (normalizedQuery.isNotEmpty) {
        final haystack =
            '${item.title} ${item.breed} ${item.district} ${item.city} '
                    '${item.sellerName} ${item.description}'
                .toLowerCase();
        if (!haystack.contains(normalizedQuery)) return false;
      }
      return true;
    }).toList();

    switch (sort) {
      case CattleSortOption.newest:
        filtered.sort((a, b) {
          final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          return bTime.compareTo(aTime);
        });
      case CattleSortOption.priceLowToHigh:
        filtered.sort((a, b) => a.askingPriceLkr.compareTo(b.askingPriceLkr));
      case CattleSortOption.priceHighToLow:
        filtered.sort((a, b) => b.askingPriceLkr.compareTo(a.askingPriceLkr));
      case CattleSortOption.highestYield:
        filtered.sort(
          (a, b) => b.dailyYieldLiters.compareTo(a.dailyYieldLiters),
        );
    }

    return filtered;
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is CattleFilter &&
            other.query == query &&
            other.breed == breed &&
            other.district == district &&
            other.gender == gender &&
            other.minPriceLkr == minPriceLkr &&
            other.maxPriceLkr == maxPriceLkr &&
            other.minAgeMonths == minAgeMonths &&
            other.maxAgeMonths == maxAgeMonths &&
            other.minDailyYield == minDailyYield &&
            other.verifiedSellerOnly == verifiedSellerOnly &&
            other.sort == sort);
  }

  @override
  int get hashCode => Object.hash(
    query,
    breed,
    district,
    gender,
    minPriceLkr,
    maxPriceLkr,
    minAgeMonths,
    maxAgeMonths,
    minDailyYield,
    verifiedSellerOnly,
    sort,
  );
}
