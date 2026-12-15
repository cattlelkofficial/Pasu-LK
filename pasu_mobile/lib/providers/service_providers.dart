import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import '../repositories/auth_repository.dart';
import '../repositories/cattle_repository.dart';
import '../repositories/enquiries_repository.dart';
import '../repositories/favourites_repository.dart';
import '../repositories/health_repository.dart';
import '../repositories/messaging_repository.dart';
import '../repositories/notifications_repository.dart';
import '../repositories/profile_repository.dart';
import '../repositories/verification_repository.dart';
import '../services/auth_service.dart';
import '../services/local_storage_service.dart';
import '../services/supabase_service.dart';

final appConfigProvider = Provider<AppConfig>(
  (ref) => AppConfig.fromEnvironment(),
);

final localStorageServiceProvider = Provider<LocalStorageService>(
  (ref) => LocalStorageService(),
);

final supabaseServiceProvider = Provider<SupabaseService>(
  (ref) => SupabaseService(config: ref.watch(appConfigProvider)),
);

final authServiceProvider = Provider<AuthService>(
  (ref) => AuthService(ref.watch(supabaseServiceProvider)),
);

final healthRepositoryProvider = Provider<HealthRepository>(
  (ref) => HealthRepository(ref.watch(supabaseServiceProvider)),
);

final cattleRepositoryProvider = Provider<CattleRepository>(
  (ref) => CattleRepository(ref.watch(supabaseServiceProvider)),
);

final favouritesRepositoryProvider = Provider<FavouritesRepository>(
  (ref) => FavouritesRepository(ref.watch(supabaseServiceProvider)),
);

final enquiriesRepositoryProvider = Provider<EnquiriesRepository>(
  (ref) => EnquiriesRepository(ref.watch(supabaseServiceProvider)),
);

final verificationRepositoryProvider = Provider<VerificationRepository>(
  (ref) => VerificationRepository(ref.watch(supabaseServiceProvider)),
);

final messagingRepositoryProvider = Provider<MessagingRepository>(
  (ref) => MessagingRepository(ref.watch(supabaseServiceProvider)),
);

final notificationsRepositoryProvider = Provider<NotificationsRepository>(
  (ref) => NotificationsRepository(ref.watch(supabaseServiceProvider)),
);

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ProfileRepository(
    ref.watch(supabaseServiceProvider),
    ref.watch(authServiceProvider),
  ),
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(
    ref.watch(authServiceProvider),
    ref.watch(profileRepositoryProvider),
  ),
);
