import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_error.dart';
import '../models/farming_profile.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../services/formatting_service.dart';
import '../services/supabase_service.dart';

/// Repository for reading and updating `public.profiles` and synced user metadata.
class ProfileRepository {
  const ProfileRepository(this._supabaseService, this._authService);

  final SupabaseService _supabaseService;
  final AuthService _authService;

  static const String _profileColumns =
      'id,full_name,phone_number,email,role,district,city,address,'
      'profile_image_url,is_verified,is_suspended,suspension_reason,'
      'ai_assistant_enabled,ai_auto_reply_enabled,ai_reply_timeout_seconds,'
      'availability_status,created_at,updated_at';

  Future<UserProfile?> fetchCurrentProfile({User? authUser}) async {
    final client = _supabaseService.clientOrNull;
    final user = authUser ?? client?.auth.currentUser;
    if (client == null || user == null) {
      return null;
    }

    try {
      final data = await client
          .from('profiles')
          .select(_profileColumns)
          .eq('id', user.id)
          .maybeSingle();

      if (data == null) {
        return _fallbackProfileFromUser(user);
      }

      return UserProfile.fromJson(data, userMetadata: user.userMetadata);
    } on PostgrestException catch (error) {
      throw AppError.fromBackendMessage(
        error.message,
        code: error.code,
        cause: error,
        fallback: 'Unable to fetch user profile.',
      );
    } catch (error) {
      throw AppError('Unable to fetch user profile.', cause: error);
    }
  }

  Future<UserProfile> updatePersonalAndLocation({
    required UserProfile current,
    required String fullName,
    required String email,
    required String phoneNumber,
    required String district,
    required String city,
    String? address,
  }) async {
    final client = _supabaseService.requireClient;
    final user = client.auth.currentUser;
    if (user == null) {
      throw const AppError('You must be signed in to update your profile.');
    }

    final normalizedPhone = FormattingService.normalizeSriLankanPhone(
      phoneNumber,
    );
    final trimmedName = fullName.trim();
    final trimmedEmail = email.trim();
    final trimmedDistrict = district.trim();
    final trimmedCity = city.trim();
    final trimmedAddress = address?.trim();

    if (trimmedName.isEmpty ||
        trimmedEmail.length < 4 ||
        normalizedPhone.isEmpty ||
        trimmedDistrict.isEmpty ||
        trimmedCity.isEmpty) {
      throw const AppError(
        'Full name, email, phone number, district, and city are required.',
      );
    }

    final payload = {
      'full_name': trimmedName,
      'email': trimmedEmail,
      'phone_number': normalizedPhone,
      'district': trimmedDistrict,
      'city': trimmedCity,
      'address': (trimmedAddress == null || trimmedAddress.isEmpty)
          ? null
          : trimmedAddress,
    };

    try {
      await client.from('profiles').update(payload).eq('id', user.id);

      final userResponse = await _authService.updateUserMetadata({
        'full_name': trimmedName,
        'phone_number': normalizedPhone,
        'district': trimmedDistrict,
        'city': trimmedCity,
      });

      final updated = await fetchCurrentProfile(
        authUser: userResponse.user ?? user,
      );
      return updated ??
          current.copyWith(
            fullName: trimmedName,
            email: trimmedEmail,
            phoneNumber: normalizedPhone,
            district: trimmedDistrict,
            city: trimmedCity,
            address: trimmedAddress,
          );
    } on PostgrestException catch (error) {
      throw AppError.fromBackendMessage(
        error.message,
        code: error.code,
        cause: error,
        fallback: 'Unable to update your profile right now.',
      );
    }
  }

  Future<UserProfile> updateFarmingProfile({
    required UserProfile current,
    required FarmingProfile farmingProfile,
  }) async {
    final userResponse = await _authService.updateUserMetadata({
      'farming_profile': farmingProfile.toJson(),
    });

    final updated = await fetchCurrentProfile(authUser: userResponse.user);
    return updated ?? current.copyWith(farmingProfile: farmingProfile);
  }

  UserProfile _fallbackProfileFromUser(User user) {
    final meta = user.userMetadata ?? const <String, dynamic>{};
    final rawFarming = meta['farming_profile'];
    return UserProfile(
      id: user.id,
      fullName: (meta['full_name'] as String?)?.trim() ?? '',
      phoneNumber:
          (meta['phone_number'] as String?)?.trim() ?? user.phone ?? '',
      email: user.email ?? '',
      role: 'user',
      district: (meta['district'] as String?)?.trim(),
      city: (meta['city'] as String?)?.trim(),
      farmingProfile: rawFarming is Map<String, dynamic>
          ? FarmingProfile.fromJson(rawFarming)
          : const FarmingProfile(),
    );
  }
}
