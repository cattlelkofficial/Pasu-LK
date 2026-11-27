/// Seller & farmer operational details stored in Supabase user metadata
/// without altering the shared web database schema.
class FarmingProfile {
  const FarmingProfile({
    this.farmName = '',
    this.farmingType = '',
    this.herdSize = 0,
    this.yearsExperience = 0,
    this.primaryBreeds = const [],
    this.bio = '',
  });

  final String farmName;
  final String farmingType;
  final int herdSize;
  final int yearsExperience;
  final List<String> primaryBreeds;
  final String bio;

  static const List<String> farmingTypes = [
    'Smallholder Dairy',
    'Commercial Dairy',
    'Mixed Livestock',
    'Breeding & Calf Rearing',
  ];

  bool get isComplete =>
      farmName.trim().length >= 2 &&
      farmingType.trim().isNotEmpty &&
      herdSize > 0 &&
      primaryBreeds.isNotEmpty;

  factory FarmingProfile.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const FarmingProfile();
    final breedsRaw = json['primary_breeds'];
    final breeds = breedsRaw is List
        ? breedsRaw
              .whereType<String>()
              .map((b) => b.trim())
              .where((b) => b.isNotEmpty)
              .toList()
        : const <String>[];

    return FarmingProfile(
      farmName: json['farm_name'] as String? ?? '',
      farmingType: json['farming_type'] as String? ?? '',
      herdSize: (json['herd_size'] as num?)?.toInt() ?? 0,
      yearsExperience: (json['years_experience'] as num?)?.toInt() ?? 0,
      primaryBreeds: breeds,
      bio: json['bio'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'farm_name': farmName.trim(),
      'farming_type': farmingType.trim(),
      'herd_size': herdSize,
      'years_experience': yearsExperience,
      'primary_breeds': primaryBreeds,
      'bio': bio.trim(),
    };
  }

  FarmingProfile copyWith({
    String? farmName,
    String? farmingType,
    int? herdSize,
    int? yearsExperience,
    List<String>? primaryBreeds,
    String? bio,
  }) {
    return FarmingProfile(
      farmName: farmName ?? this.farmName,
      farmingType: farmingType ?? this.farmingType,
      herdSize: herdSize ?? this.herdSize,
      yearsExperience: yearsExperience ?? this.yearsExperience,
      primaryBreeds: primaryBreeds ?? this.primaryBreeds,
      bio: bio ?? this.bio,
    );
  }
}
