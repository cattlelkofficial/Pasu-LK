import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pasu_mobile/app.dart';
import 'package:pasu_mobile/config/app_config.dart';
import 'package:pasu_mobile/config/sri_lanka_constants.dart';
import 'package:pasu_mobile/models/cattle_listing.dart';
import 'package:pasu_mobile/models/supabase_health_status.dart';
import 'package:pasu_mobile/models/user_profile.dart';
import 'package:pasu_mobile/providers/connectivity_provider.dart';
import 'package:pasu_mobile/providers/service_providers.dart';
import 'package:pasu_mobile/services/formatting_service.dart';
import 'package:pasu_mobile/widgets/pasu_badge.dart';
import 'package:pasu_mobile/widgets/pasu_button.dart';
import 'package:pasu_mobile/widgets/pasu_state_views.dart';

class _FakeConnectivityNotifier extends ConnectivityNotifier {
  _FakeConnectivityNotifier(this.status);

  final SupabaseHealthStatus status;

  @override
  Future<SupabaseHealthStatus> build() async => status;
}

void main() {
  group('AppConfig', () {
    test('detects placeholder vs valid HTTPS Supabase config', () {
      const empty = AppConfig(
        supabaseUrl: '',
        supabaseAnonKey: '',
        appName: 'Pasu',
      );
      expect(empty.isSupabaseConfigured, isFalse);
      expect(empty.maskedHost, 'Not configured');

      const placeholder = AppConfig(
        supabaseUrl: 'https://your-project.supabase.co',
        supabaseAnonKey: 'your-publishable-anon-key',
        appName: 'Pasu',
      );
      expect(placeholder.isSupabaseConfigured, isFalse);

      const valid = AppConfig(
        supabaseUrl: 'https://example-pasu.supabase.co',
        supabaseAnonKey: 'sb_publishable_test_key',
        appName: 'Pasu',
      );
      expect(valid.isSupabaseConfigured, isTrue);
      expect(valid.maskedHost, 'example-pasu.supabase.co');
    });
  });

  group('SriLankaConstants & FormattingService', () {
    test('includes all 25 Sri Lankan districts', () {
      expect(SriLankaConstants.districts.length, 25);
      expect(SriLankaConstants.districts, contains('Kandy'));
      expect(SriLankaConstants.districts, contains('Nuwara Eliya'));
    });

    test('formats LKR currency, age, and milk yield consistently', () {
      expect(FormattingService.formatLkr(385000), 'LKR 385,000');
      expect(FormattingService.formatAge(ageMonths: 8), '8 mo');
      expect(FormattingService.formatAge(ageMonths: 12), '1 yr');
      expect(FormattingService.formatAge(ageMonths: 18), '1.5 yrs');
      expect(FormattingService.formatAge(ageMonths: 48), '4 yrs');
      expect(FormattingService.formatMilkYield(15), '15 L/day');
      expect(FormattingService.formatMilkYield(12.5), '12.5 L/day');
    });
  });

  group('Domain models', () {
    test('UserProfile checks profile completeness against schema rules', () {
      final incomplete = UserProfile.fromJson({
        'id': 'u1',
        'full_name': 'Nimal Perera',
        'phone_number': '+94771234567',
        'email': 'nimal@example.com',
        'role': 'user',
        'district': 'Kandy',
        'city': '',
      });
      expect(incomplete.isProfileComplete, isFalse);

      final complete = UserProfile.fromJson({
        'id': 'u1',
        'full_name': 'Nimal Perera',
        'phone_number': '+94771234567',
        'email': 'nimal@example.com',
        'role': 'user',
        'district': 'Kandy',
        'city': 'Gampola',
        'is_verified': true,
      });
      expect(complete.isProfileComplete, isTrue);
      expect(complete.isVerified, isTrue);
      expect(complete.isAdmin, isFalse);
    });

    test('CattleListing sorts primary image first and reads seller embed', () {
      final listing = CattleListing.fromJson({
        'id': 'c1',
        'seller_id': 'u1',
        'title': 'Nanda',
        'breed': 'Jersey Cross',
        'gender': 'Female',
        'estimated_age_months': 48,
        'asking_price_lkr': 385000,
        'daily_yield_liters': 15,
        'district': 'Kandy',
        'city': 'Gampola',
        'cow_images': [
          {
            'image_url': 'https://example.com/2.jpg',
            'is_primary': false,
            'display_order': 1,
          },
          {
            'image_url': 'https://example.com/1.jpg',
            'is_primary': true,
            'display_order': 2,
          },
        ],
        'seller': {'full_name': 'Nimal Perera', 'is_verified': true},
      });

      expect(listing.primaryImageUrl, 'https://example.com/1.jpg');
      expect(listing.sellerName, 'Nimal Perera');
      expect(listing.sellerVerified, isTrue);
      expect(listing.askingPriceLkr, 385000);
    });
  });

  group('Reusable UI widgets & PasuApp navigation', () {
    testWidgets('PasuApp renders foundation shell and switches tabs', (
      tester,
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
            connectivityProvider.overrideWith(
              () => _FakeConnectivityNotifier(
                SupabaseHealthStatus(
                  isConfigured: false,
                  host: 'Not configured',
                  isReachable: false,
                  hasActiveSession: false,
                  checkedAt: DateTime(2026, 11, 27),
                ),
              ),
            ),
          ],
          child: const PasuApp(),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Pasu'), findsOneWidget);
      expect(find.text('Not configured'), findsWidgets);

      await tester.scrollUntilVisible(
        find.text('LKR 385,000').first,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('LKR 385,000'), findsWidgets);

      final navBar = find.byType(NavigationBar);

      await tester.tap(
        find.descendant(of: navBar, matching: find.text('Explore')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Explore Livestock'), findsOneWidget);

      await tester.tap(
        find.descendant(of: navBar, matching: find.text('Saved')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Saved Cattle'), findsOneWidget);

      await tester.tap(
        find.descendant(of: navBar, matching: find.text('Messages')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Messages'), findsWidgets);

      await tester.tap(
        find.descendant(of: navBar, matching: find.text('Profile')),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('One Pasu account for buying & selling.'),
        findsOneWidget,
      );

      await tester.tap(
        find.descendant(of: navBar, matching: find.text('Home')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Switch theme (system)'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Switch theme (light)'), findsOneWidget);
    });

    testWidgets('Pasu state widgets and buttons render cleanly', (
      tester,
    ) async {
      var retried = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListView(
              children: [
                const PasuBadge(label: 'Verified', tone: PasuBadgeTone.success),
                PasuButton(
                  label: 'Continue',
                  onPressed: () {},
                  isLoading: true,
                ),
                const PasuEmptyView(
                  icon: Icons.pets_outlined,
                  title: 'No cattle yet',
                  description: 'Adjust filters to see more listings.',
                ),
                PasuErrorView(
                  title: 'Failed to load',
                  message: 'Network timeout',
                  onRetry: () => retried = true,
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Verified'), findsOneWidget);
      expect(find.text('No cattle yet'), findsOneWidget);
      expect(find.text('Network timeout'), findsOneWidget);

      await tester.tap(find.text('Try again'));
      expect(retried, isTrue);
    });
  });
}
