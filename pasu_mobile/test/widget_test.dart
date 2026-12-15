import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pasu_mobile/app.dart';
import 'package:pasu_mobile/config/app_config.dart';
import 'package:pasu_mobile/models/cattle_filter.dart';
import 'package:pasu_mobile/models/cattle_listing.dart';
import 'package:pasu_mobile/models/supabase_health_status.dart';
import 'package:pasu_mobile/providers/connectivity_provider.dart';
import 'package:pasu_mobile/providers/service_providers.dart';
import 'package:pasu_mobile/repositories/cattle_repository.dart';
import 'package:pasu_mobile/services/supabase_service.dart';

class _TestConnectivityNotifier extends ConnectivityNotifier {
  @override
  Future<SupabaseHealthStatus> build() async => SupabaseHealthStatus(
    isConfigured: false,
    host: 'Not configured',
    isReachable: false,
    hasActiveSession: false,
    checkedAt: DateTime(2026, 11, 27),
  );
}

class _TestCattleRepository extends CattleRepository {
  _TestCattleRepository()
    : super(
        SupabaseService(
          config: const AppConfig(
            supabaseUrl: '',
            supabaseAnonKey: '',
            appName: 'Pasu',
          ),
        ),
      );

  @override
  Future<List<CattleListing>> fetchApprovedListings({
    CattleFilter filter = const CattleFilter(),
    int limit = 60,
  }) async => const [];
}

void main() {
  testWidgets('PasuApp boots into foundation shell', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(
            const AppConfig(
              supabaseUrl: '',
              supabaseAnonKey: '',
              appName: 'Pasu',
            ),
          ),
          connectivityProvider.overrideWith(_TestConnectivityNotifier.new),
          cattleRepositoryProvider.overrideWithValue(_TestCattleRepository()),
        ],
        child: const PasuApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Pasu'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Explore'), findsWidgets);
    expect(find.text('List Cattle'), findsOneWidget);
    expect(find.text('Messages'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
    expect(find.text('Saved'), findsNothing);
  });
}
