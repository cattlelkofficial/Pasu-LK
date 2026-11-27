/// Photograph attached to a cattle listing (`public.cow_images`).
class CattleImage {
  const CattleImage({
    this.id,
    required this.imageUrl,
    this.isPrimary = false,
    this.displayOrder = 0,
  });

  final String? id;
  final String imageUrl;
  final bool isPrimary;
  final int displayOrder;

  factory CattleImage.fromJson(Map<String, dynamic> json) {
    return CattleImage(
      id: json['id'] as String?,
      imageUrl: json['image_url'] as String? ?? '',
      isPrimary: json['is_primary'] as bool? ?? false,
      displayOrder: (json['display_order'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Marketplace listing matching `public.cow_listings` + `cow_images` + seller profile join.
class CattleListing {
  const CattleListing({
    required this.id,
    required this.sellerId,
    required this.title,
    required this.breed,
    required this.gender,
    this.dateOfBirth,
    this.estimatedAgeMonths,
    required this.askingPriceLkr,
    this.dailyYieldLiters = 0,
    this.morningYieldLiters = 0,
    this.eveningYieldLiters = 0,
    required this.district,
    required this.city,
    this.description = '',
    this.healthCondition = 'Not provided',
    this.vaccinationStatus = 'Not provided',
    this.pregnancyStatus,
    this.veterinaryInspectionStatus = 'Pending',
    this.listingStatus = 'approved',
    this.verificationStatus = 'pending',
    this.rejectionReason,
    this.sellerName = 'Pasu seller',
    this.sellerVerified = false,
    this.images = const [],
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String sellerId;
  final String title;
  final String breed;
  final String gender;
  final DateTime? dateOfBirth;
  final int? estimatedAgeMonths;
  final double askingPriceLkr;
  final double dailyYieldLiters;
  final double morningYieldLiters;
  final double eveningYieldLiters;
  final String district;
  final String city;
  final String description;
  final String healthCondition;
  final String vaccinationStatus;
  final String? pregnancyStatus;
  final String veterinaryInspectionStatus;
  final String listingStatus;
  final String verificationStatus;
  final String? rejectionReason;
  final String sellerName;
  final bool sellerVerified;
  final List<CattleImage> images;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  String? get primaryImageUrl =>
      images.isNotEmpty ? images.first.imageUrl : null;

  factory CattleListing.fromJson(Map<String, dynamic> json) {
    final rawImages =
        (json['cow_images'] as List<dynamic>? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(CattleImage.fromJson)
            .where((img) => img.imageUrl.isNotEmpty)
            .toList()
          ..sort((a, b) {
            final primaryCmp = (b.isPrimary ? 1 : 0).compareTo(
              a.isPrimary ? 1 : 0,
            );
            if (primaryCmp != 0) return primaryCmp;
            return a.displayOrder.compareTo(b.displayOrder);
          });

    final rawSeller = json['seller'];
    Map<String, dynamic>? sellerMap;
    if (rawSeller is Map<String, dynamic>) {
      sellerMap = rawSeller;
    } else if (rawSeller is List &&
        rawSeller.isNotEmpty &&
        rawSeller.first is Map<String, dynamic>) {
      sellerMap = rawSeller.first as Map<String, dynamic>;
    }

    final sellerDisplay = (sellerMap?['full_name'] as String?)?.trim();

    return CattleListing(
      id: json['id'] as String? ?? '',
      sellerId: json['seller_id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      breed: json['breed'] as String? ?? '',
      gender: json['gender'] as String? ?? '',
      dateOfBirth: _parseDate(json['date_of_birth']),
      estimatedAgeMonths: (json['estimated_age_months'] as num?)?.toInt(),
      askingPriceLkr: (json['asking_price_lkr'] as num?)?.toDouble() ?? 0,
      dailyYieldLiters: (json['daily_yield_liters'] as num?)?.toDouble() ?? 0,
      morningYieldLiters:
          (json['morning_yield_liters'] as num?)?.toDouble() ?? 0,
      eveningYieldLiters:
          (json['evening_yield_liters'] as num?)?.toDouble() ?? 0,
      district: json['district'] as String? ?? '',
      city: json['city'] as String? ?? '',
      description: json['description'] as String? ?? '',
      healthCondition: json['health_condition'] as String? ?? 'Not provided',
      vaccinationStatus:
          json['vaccination_status'] as String? ?? 'Not provided',
      pregnancyStatus: json['pregnancy_status'] as String?,
      veterinaryInspectionStatus:
          json['veterinary_inspection_status'] as String? ?? 'Pending',
      listingStatus: json['listing_status'] as String? ?? 'approved',
      verificationStatus: json['verification_status'] as String? ?? 'pending',
      rejectionReason: json['rejection_reason'] as String?,
      sellerName: (sellerDisplay != null && sellerDisplay.isNotEmpty)
          ? sellerDisplay
          : 'Pasu seller',
      sellerVerified: sellerMap?['is_verified'] as bool? ?? false,
      images: rawImages,
      createdAt: _parseDate(json['created_at']),
      updatedAt: _parseDate(json['updated_at']),
    );
  }

  static DateTime? _parseDate(Object? value) {
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value);
    }
    return null;
  }
}
