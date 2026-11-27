import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'service_providers.dart';

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

/// Controls and persists the user's light/dark/system theme preference.
class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    Future.microtask(_loadSavedThemeMode);
    return ThemeMode.system;
  }

  Future<void> _loadSavedThemeMode() async {
    try {
      final storage = ref.read(localStorageServiceProvider);
      final saved = await storage.getSavedThemeMode();
      if (saved == null) return;
      final parsed = switch (saved) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };
      if (parsed != state) {
        state = parsed;
      }
    } catch (_) {
      // Default to system theme if preferences are unavailable (e.g. unit tests).
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    try {
      final storage = ref.read(localStorageServiceProvider);
      await storage.setSavedThemeMode(mode.name);
    } catch (_) {
      // Ignore persistence failures when running without platform channels.
    }
  }

  Future<void> cycleThemeMode() {
    final next = switch (state) {
      ThemeMode.system => ThemeMode.light,
      ThemeMode.light => ThemeMode.dark,
      ThemeMode.dark => ThemeMode.system,
    };
    return setThemeMode(next);
  }
}
