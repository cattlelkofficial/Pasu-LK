import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'config/app_config.dart';
import 'providers/service_providers.dart';
import 'services/local_storage_service.dart';
import 'services/supabase_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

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
