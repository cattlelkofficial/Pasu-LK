import 'farming_profile.dart';

/// Model matching `public.profiles` in the Pasu Supabase schema alongside
/// the farmer's extended [FarmingProfile] stored in Supabase user metadata.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.fullName,
    required this.phoneNumber,
    required this.email,
    required this.role,
    this.district,
    this.city,
    this.address,
    this.profileImageUrl,
    this.isVerified = false,
    this.isSuspended = false,
    this.suspensionReason,
    this.aiAssistantEnabled = false,
    this.aiAutoReplyEnabled = false,
    this.aiReplyTimeoutSeconds = 300,
    this.availabilityStatus = 'offline',
    this.farmingProfile = const FarmingProfile(),
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String fullName;
  final String phoneNumber;
  final String email;
  final String role;
  final String? district;
  final String? city;
  final String? address;
  final String? profileImageUrl;
  final bool isVerified;
  final bool isSuspended;
  final String? suspensionReason;
  final bool aiAssistantEnabled;
  final bool aiAutoReplyEnabled;
  final int aiReplyTimeoutSeconds;
  final String availabilityStatus;
  final FarmingProfile farmingProfile;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Mirrors `public.profile_is_complete(profile_id)` in PostgreSQL.
  bool get isProfileComplete =>
      fullName.trim().isNotEmpty &&
      email.trim().length > 3 &&
      phoneNumber.trim().isNotEmpty &&
      (district?.trim().isNotEmpty ?? false) &&
      (city?.trim().isNotEmpty ?? false);

  /// Full seller capabilities require both core profile completion (RLS) and
  /// a completed farming profile.
  bool get isSellerReady => isProfileComplete && farmingProfile.isComplete;

  bool get isAdmin => role == 'admin';

  String get displayName {
    final trimmed = fullName.trim();
    if (trimmed.isNotEmpty) return trimmed;
    final atIndex = email.indexOf('@');
    if (atIndex > 0) return email.substring(0, atIndex);
    return 'Pasu User';
  }

  String get initials {
    final parts = displayName
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'P';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  factory UserProfile.fromJson(
    Map<String, dynamic> json, {
    Map<String, dynamic>? userMetadata,
  }) {
    final rawFarming = userMetadata?['farming_profile'];
    return UserProfile(
      id: json['id'] as String? ?? '',
      fullName: json['full_name'] as String? ?? '',
      phoneNumber: json['phone_number'] as String? ?? '',
      email: json['email'] as String? ?? '',
      role: (json['role'] as String? ?? 'user') == 'admin' ? 'admin' : 'user',
      district: json['district'] as String?,
      city: json['city'] as String?,
      address: json['address'] as String?,
      profileImageUrl: json['profile_image_url'] as String?,
      isVerified: json['is_verified'] as bool? ?? false,
      isSuspended: json['is_suspended'] as bool? ?? false,
      suspensionReason: json['suspension_reason'] as String?,
      aiAssistantEnabled: json['ai_assistant_enabled'] as bool? ?? false,
      aiAutoReplyEnabled: json['ai_auto_reply_enabled'] as bool? ?? false,
      aiReplyTimeoutSeconds:
          (json['ai_reply_timeout_seconds'] as num?)?.toInt() ?? 300,
      availabilityStatus: json['availability_status'] as String? ?? 'offline',
      farmingProfile: rawFarming is Map<String, dynamic>
          ? FarmingProfile.fromJson(rawFarming)
          : const FarmingProfile(),
      createdAt: _parseDate(json['created_at']),
      updatedAt: _parseDate(json['updated_at']),
    );
  }

  Map<String, dynamic> toProfileUpdateJson() {
    return {
      'full_name': fullName.trim(),
      'phone_number': phoneNumber.trim(),
      'email': email.trim(),
      'district': district?.trim(),
      'city': city?.trim(),
      'address': (address == null || address!.trim().isEmpty)
          ? null
          : address!.trim(),
      if (profileImageUrl != null) 'profile_image_url': profileImageUrl,
    };
  }

  UserProfile copyWith({
    String? fullName,
    String? phoneNumber,
    String? email,
    String? role,
    String? district,
    String? city,
    String? address,
    String? profileImageUrl,
    bool? isVerified,
    bool? isSuspended,
    String? suspensionReason,
    bool? aiAssistantEnabled,
    bool? aiAutoReplyEnabled,
    int? aiReplyTimeoutSeconds,
    String? availabilityStatus,
    FarmingProfile? farmingProfile,
  }) {
    return UserProfile(
      id: id,
      fullName: fullName ?? this.fullName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      email: email ?? this.email,
      role: role ?? this.role,
      district: district ?? this.district,
      city: city ?? this.city,
      address: address ?? this.address,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      isVerified: isVerified ?? this.isVerified,
      isSuspended: isSuspended ?? this.isSuspended,
      suspensionReason: suspensionReason ?? this.suspensionReason,
      aiAssistantEnabled: aiAssistantEnabled ?? this.aiAssistantEnabled,
      aiAutoReplyEnabled: aiAutoReplyEnabled ?? this.aiAutoReplyEnabled,
      aiReplyTimeoutSeconds:
          aiReplyTimeoutSeconds ?? this.aiReplyTimeoutSeconds,
      availabilityStatus: availabilityStatus ?? this.availabilityStatus,
      farmingProfile: farmingProfile ?? this.farmingProfile,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  static DateTime? _parseDate(Object? value) {
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value);
    }
    return null;
  }
}
