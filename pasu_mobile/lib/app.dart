import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'providers/auth_provider.dart';
import 'providers/communication_provider.dart';
import 'providers/connectivity_provider.dart';
import 'providers/marketplace_provider.dart';
import 'providers/seller_provider.dart';
import 'providers/service_providers.dart';
import 'routing/app_router.dart';
import 'theme/pasu_theme.dart';

/// Root widget for Pasu Mobile connecting light-only Theme, Riverpod, GoRouter,
/// and foreground lifecycle/realtime feed invalidation.
class PasuApp extends ConsumerStatefulWidget {
  const PasuApp({super.key});

  @override
  ConsumerState<PasuApp> createState() => _PasuAppState();
}

class _PasuAppState extends ConsumerState<PasuApp> with WidgetsBindingObserver {
  RealtimeChannel? _listingsChannel;
  Timer? _syncDebounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _subscribeListingsSync();
  }

  void _subscribeListingsSync() {
    final client = ref.read(supabaseServiceProvider).clientOrNull;
    if (client == null) return;
    _listingsChannel = client
        .channel('pasu_mobile_listings_sync')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'cow_listings',
          callback: (_) => _scheduleFeedInvalidation(),
        )
        .subscribe();
  }

  void _scheduleFeedInvalidation() {
    _syncDebounce?.cancel();
    _syncDebounce = Timer(const Duration(milliseconds: 180), _invalidateFeeds);
  }

  void _invalidateFeeds() {
    if (!mounted) return;
    ref.invalidate(homeListingsProvider);
    ref.invalidate(exploreListingsProvider);
    ref.invalidate(searchListingsProvider);
    ref.invalidate(connectivityProvider);
    if (ref.read(authProvider).isAuthenticated) {
      ref.invalidate(myListingsProvider);
      ref.invalidate(savedIdsProvider);
      ref.invalidate(savedListingsProvider);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _invalidateFeeds();
      if (ref.read(authProvider).isAuthenticated) {
        ref.invalidate(conversationsProvider);
        ref.invalidate(notificationsProvider);
      }
    }
  }

  @override
  void dispose() {
    _syncDebounce?.cancel();
    if (_listingsChannel != null) {
      ref
          .read(supabaseServiceProvider)
          .clientOrNull
          ?.removeChannel(_listingsChannel!);
    }
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'Pasu',
      debugShowCheckedModeBanner: false,
      theme: PasuTheme.light(),
      themeMode: ThemeMode.light,
      routerConfig: router,
    );
  }
}
