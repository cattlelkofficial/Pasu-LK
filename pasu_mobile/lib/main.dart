import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'config/app_config.dart';
import 'providers/service_providers.dart';
import 'services/local_storage_service.dart';
import 'services/supabase_service.dart';
import 'theme/pasu_colors.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarColor: PasuColors.surface,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  if (kReleaseMode) {
    FlutterError.onError = (details) {
      // Suppress uncaught crash banners/traces from surfacing internal details.
    };
    PlatformDispatcher.instance.onError = (error, stack) => true;
    ErrorWidget.builder = (details) => const PasuCrashFallbackView();
  }

  final config = AppConfig.fromEnvironment();
  final localStorageService = LocalStorageService();
  await localStorageService.initialize();

  final supabaseService = SupabaseService(config: config);
  await supabaseService.initialize(
    authLocalStorage: localStorageService.createSupabaseLocalStorage(),
  );

  runApp(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(config),
        localStorageServiceProvider.overrideWithValue(localStorageService),
        supabaseServiceProvider.overrideWithValue(supabaseService),
      ],
      child: const PasuApp(),
    ),
  );
}

/// Safe user-facing fallback view rendered by [ErrorWidget.builder] on UI crashes.
class PasuCrashFallbackView extends StatelessWidget {
  const PasuCrashFallbackView({super.key});

  @override
  Widget build(BuildContext context) {
    return const Directionality(
      textDirection: TextDirection.ltr,
      child: Material(
        color: PasuColors.background,
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  size: 36,
                  color: PasuColors.primary,
                ),
                SizedBox(height: 12),
                Text(
                  'Something went wrong',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: PasuColors.textPrimary,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Unable to display this section right now. Pull down or reopen the screen.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: PasuColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
