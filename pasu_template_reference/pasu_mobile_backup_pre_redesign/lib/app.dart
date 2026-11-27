import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/theme_provider.dart';
import '../routing/app_router.dart';
import '../theme/pasu_theme.dart';

/// Root widget for Pasu Mobile connecting Theme, Riverpod, and GoRouter.
class PasuApp extends ConsumerWidget {
  const PasuApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: 'Pasu',
      debugShowCheckedModeBanner: false,
      theme: PasuTheme.light(),
      darkTheme: PasuTheme.dark(),
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}
