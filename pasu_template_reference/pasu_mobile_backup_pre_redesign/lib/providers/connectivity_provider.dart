import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/supabase_health_status.dart';
import 'service_providers.dart';

final connectivityProvider =
    AsyncNotifierProvider<ConnectivityNotifier, SupabaseHealthStatus>(
      ConnectivityNotifier.new,
    );

/// Probes live Supabase connectivity for the Foundation diagnostic view.
class ConnectivityNotifier extends AsyncNotifier<SupabaseHealthStatus> {
  @override
  FutureOr<SupabaseHealthStatus> build() {
    return ref.watch(healthRepositoryProvider).checkConnectivity();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(healthRepositoryProvider).checkConnectivity(),
    );
  }
}
