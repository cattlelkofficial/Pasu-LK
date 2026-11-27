import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pasu_mobile/app.dart';
import 'package:pasu_mobile/config/app_config.dart';
import 'package:pasu_mobile/models/supabase_health_status.dart';
import 'package:pasu_mobile/providers/connectivity_provider.dart';
import 'package:pasu_mobile/providers/service_providers.dart';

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
        ],
        child: const PasuApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Pasu'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Browse'), findsOneWidget);
    expect(find.text('Sell'), findsOneWidget);
    expect(find.text('Messages'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
  });
}
