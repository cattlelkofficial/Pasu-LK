import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pasu_mobile/components/cattle_filter_chip_strip.dart';
import 'package:pasu_mobile/components/cattle_health_specs_card.dart';
import 'package:pasu_mobile/components/cattle_image_gallery.dart';
import 'package:pasu_mobile/components/cattle_listing_card.dart';
import 'package:pasu_mobile/components/cattle_seller_card.dart';
import 'package:pasu_mobile/components/seller_workspace_banner.dart';
import 'package:pasu_mobile/models/cattle_listing.dart';
import 'package:pasu_mobile/models/farming_profile.dart';
import 'package:pasu_mobile/models/user_profile.dart';
import 'package:pasu_mobile/theme/pasu_colors.dart';
import 'package:pasu_mobile/theme/pasu_theme.dart';
import 'package:pasu_mobile/widgets/pasu_app_bar.dart';
import 'package:pasu_mobile/widgets/pasu_menu_tile.dart';
import 'package:pasu_mobile/widgets/pasu_motion.dart';
import 'package:pasu_mobile/widgets/pasu_search_bar_button.dart';
import 'package:pasu_mobile/widgets/pasu_section_header.dart';

void main() {
  const sampleListing = CattleListing(
    id: 'test-cattle-1',
    sellerId: 'seller-1',
    title: 'Healthy Jersey Milker',
    breed: 'Jersey Cross',
    gender: 'Female',
    estimatedAgeMonths: 42,
    askingPriceLkr: 365000,
    dailyYieldLiters: 14,
    morningYieldLiters: 8,
    eveningYieldLiters: 6,
    district: 'Kandy',
    city: 'Peradeniya',
    healthCondition: 'Excellent',
    vaccinationStatus: 'FMD Vaccinated',
    pregnancyStatus: 'Not pregnant',
    veterinaryInspectionStatus: 'Approved',
    listingStatus: 'approved',
    sellerName: 'Saman Wijesinghe',
    sellerVerified: true,
  );

  group('Stage B Design Tokens & Theme', () {
    test('defines exact Pasu brand hex palette and Material 3 themes', () {
      expect(PasuColors.primary, const Color(0xFF173F32));
      expect(PasuColors.secondary, const Color(0xFF27634A));
      expect(PasuColors.background, const Color(0xFFF6F7F2));
      expect(PasuColors.surface, const Color(0xFFFFFFFF));
      expect(PasuColors.textPrimary, const Color(0xFF202923));
      expect(PasuColors.textSecondary, const Color(0xFF718078));
      expect(PasuColors.accent, const Color(0xFFC9A66B));

      final light = PasuTheme.light();
      expect(light.colorScheme.primary, PasuColors.primary);
      expect(light.colorScheme.secondary, PasuColors.secondary);
      expect(light.colorScheme.tertiary, PasuColors.accent);
      expect(light.scaffoldBackgroundColor, PasuColors.background);

      final dark = PasuTheme.dark();
      expect(dark.brightness, Brightness.dark);
      expect(dark.scaffoldBackgroundColor, PasuColors.darkBackground);
    });
  });

  group('Stage B Reusable Livestock & UI Components', () {
    testWidgets('CattleListingCard renders grid & horizontal cattle metrics', (
      tester,
    ) async {
      var savedTapped = 0;
      var cardTapped = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: PasuTheme.light(),
          home: Scaffold(
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Center(
                  child: SizedBox(
                    width: 210,
                    child: CattleListingCard(
                      listing: sampleListing,
                      layout: CattleCardLayout.grid,
                      isSaved: false,
                      onToggleSave: () => savedTapped++,
                      onTap: () => cardTapped++,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                CattleListingCard(
                  listing: sampleListing,
                  layout: CattleCardLayout.horizontal,
                  showStatusBadge: true,
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Healthy Jersey Milker'), findsNWidgets(2));
      expect(find.text('LKR 365,000'), findsNWidgets(2));
      expect(find.text('Peradeniya, Kandy'), findsNWidgets(2));
      expect(find.text('14 L/day'), findsNWidgets(2));
      expect(find.text('Approved'), findsOneWidget);
      expect(find.text('Add To Cart'), findsNothing);

      await tester.tap(find.byIcon(Icons.bookmark_border_rounded).first);
      expect(savedTapped, 1);

      await tester.tap(find.text('Healthy Jersey Milker').first);
      expect(cardTapped, 1);
    });

    testWidgets(
      'CattleHealthSpecsCard, SellerCard & ImageGallery render cleanly',
      (tester) async {
        var enquireTapped = false;
        var messageTapped = false;

        await tester.pumpWidget(
          MaterialApp(
            theme: PasuTheme.light(),
            home: Scaffold(
              body: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const CattleImageGallery(
                    images: [],
                    fallbackBreed: 'Jersey Cross',
                  ),
                  const SizedBox(height: 12),
                  const CattleHealthSpecsCard(listing: sampleListing),
                  const SizedBox(height: 12),
                  CattleSellerCard(
                    sellerName: 'Saman Wijesinghe',
                    locationLabel: 'Peradeniya, Kandy',
                    isVerified: true,
                    farmSummary: 'Hill Country Dairy Unit',
                    onSendEnquiry: () => enquireTapped = true,
                    onMessageSeller: () => messageTapped = true,
                  ),
                ],
              ),
            ),
          ),
        );

        expect(find.text('Jersey Cross livestock photo'), findsOneWidget);
        expect(find.text('Livestock & Health Profile'), findsOneWidget);
        expect(find.text('Vet: Approved'), findsOneWidget);
        expect(find.text('FMD Vaccinated'), findsOneWidget);
        expect(find.text('8.0 L / 6.0 L'), findsOneWidget);

        await tester.scrollUntilVisible(find.text('Message Seller'), 150);
        await tester.ensureVisible(find.text('Message Seller'));
        await tester.pumpAndSettle();
        expect(find.text('SW'), findsOneWidget);
        await tester.tap(find.text('Enquire'));
        await tester.tap(find.text('Message Seller'));
        expect(enquireTapped, isTrue);
        expect(messageTapped, isTrue);
      },
    );

    testWidgets(
      'Navigation tiles, search bar, breed chips & seller banner adapt to state',
      (tester) async {
        String? pickedBreed;
        var searched = false;
        var filtered = false;

        final sellerReadyProfile = UserProfile(
          id: 'u1',
          fullName: 'Bandara Perera',
          phoneNumber: '+94771234567',
          email: 'bandara@example.com',
          role: 'user',
          district: 'Matale',
          city: 'Dambulla',
          farmingProfile: const FarmingProfile(
            farmName: 'Dambulla Dairy',
            farmingType: 'Commercial Dairy',
            herdSize: 18,
            primaryBreeds: ['Jersey Cross'],
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: PasuTheme.light(),
            home: Scaffold(
              body: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  PasuSearchBarButton(
                    onTap: () => searched = true,
                    onFilterTap: () => filtered = true,
                  ),
                  const SizedBox(height: 12),
                  CattleBreedChipStrip(
                    items: const [
                      CattleCategoryChipData(
                        label: 'All',
                        icon: Icons.apps_rounded,
                      ),
                      CattleCategoryChipData(
                        label: 'Sahiwal',
                        icon: Icons.pets_outlined,
                      ),
                    ],
                    selectedLabel: 'All',
                    onSelected: (value) => pickedBreed = value,
                  ),
                  const SizedBox(height: 12),
                  PasuSectionHeader(
                    title: 'Featured Livestock',
                    actionLabel: 'See all',
                    onAction: () {},
                  ),
                  PasuMenuTile(
                    icon: Icons.storefront_outlined,
                    title: 'Seller Hub',
                    subtitle: 'Manage listings',
                    badgeLabel: 'Ready',
                    onTap: () {},
                    showDivider: false,
                  ),
                  const SizedBox(height: 12),
                  SellerWorkspaceBanner(
                    isAuthenticated: true,
                    profile: sellerReadyProfile,
                    onPrimaryAction: () {},
                  ),
                ],
              ),
            ),
          ),
        );

        await tester.tap(find.text('Search breed, district, or listing...'));
        await tester.tap(find.byTooltip('Filters'));
        await tester.tap(find.text('Sahiwal'));

        expect(searched, isTrue);
        expect(filtered, isTrue);
        expect(pickedBreed, 'Sahiwal');
        expect(find.text('Seller Ready'), findsOneWidget);
        expect(find.text('List cattle from Matale'), findsOneWidget);
      },
    );

    testWidgets(
      'Motion primitives animate stagger entrance, press feedback, and expand/collapse',
      (tester) async {
        var expanded = true;

        await tester.pumpWidget(
          MaterialApp(
            theme: PasuTheme.light(),
            home: StatefulBuilder(
              builder: (context, setState) => Scaffold(
                body: PasuFadeSlideIn(
                  index: 1,
                  child: PasuExpandableSection(
                    expanded: expanded,
                    onToggle: () => setState(() => expanded = !expanded),
                    header: const Text('Farm Care Details'),
                    child: const PasuPressable(
                      child: Text('Rotational grazing and mineral mix'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.text('Rotational grazing and mineral mix'), findsOneWidget);

        await tester.tap(find.text('Farm Care Details'));
        await tester.pumpAndSettle();
        expect(find.text('Rotational grazing and mineral mix'), findsNothing);
      },
    );

    testWidgets(
      'AppBar, cards, and split buttons align cleanly on narrow 360dp viewports at 1.3x text scale',
      (tester) async {
        tester.view.physicalSize = const Size(360, 760);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        const wrappedListing = CattleListing(
          id: 'narrow-cattle-1',
          sellerId: 'seller-1',
          title: 'High Yield Hatton Friesian Dairy Cow',
          breed: 'Friesian',
          gender: 'Female',
          estimatedAgeMonths: 48,
          askingPriceLkr: 485000,
          dailyYieldLiters: 18,
          morningYieldLiters: 10,
          eveningYieldLiters: 8,
          district: 'Nuwara Eliya',
          city: 'Hatton Upper Division',
          healthCondition: 'Excellent veterinary clearance',
          vaccinationStatus: 'FMD + Brucellosis Vaccinated',
          pregnancyStatus: 'Second Trimester Confirmed',
          veterinaryInspectionStatus: 'Completed',
          listingStatus: 'approved',
          sellerName: 'Rajapaksa Highland Farm',
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: PasuTheme.light(),
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(360, 760),
                textScaler: TextScaler.linear(1.3),
              ),
              child: Scaffold(
                appBar: const PasuAppBar(
                  title: 'Marketplace Alignment',
                  subtitle: 'Cattle Details',
                ),
                body: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: CattleListingCard(
                            listing: wrappedListing,
                            layout: CattleCardLayout.grid,
                            showStatusBadge: true,
                            onToggleSave: () {},
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: CattleListingCard(
                            listing: sampleListing,
                            layout: CattleCardLayout.grid,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    CattleListingCard(
                      listing: wrappedListing,
                      layout: CattleCardLayout.horizontal,
                      showStatusBadge: true,
                      onToggleSave: () {},
                    ),
                    const SizedBox(height: 12),
                    const CattleHealthSpecsCard(listing: wrappedListing),
                    const SizedBox(height: 12),
                    CattleSellerCard(
                      sellerName: 'Rajapaksa Highland Farm',
                      locationLabel: 'Hatton, Nuwara Eliya',
                      onSendEnquiry: () {},
                      onMessageSeller: () {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        final appBarBox = tester.renderObject<RenderBox>(
          find.byType(PasuAppBar),
        );
        expect(
          appBarBox.size.height,
          const PasuAppBar(title: 'Marketplace Alignment').preferredSize.height,
        );

        await tester.scrollUntilVisible(find.text('Message Seller'), 150);
        await tester.pumpAndSettle();
        final enquireRect = tester.getRect(find.text('Enquire'));
        final messageRect = tester.getRect(find.text('Message Seller'));
        expect(
          (enquireRect.center.dy - messageRect.center.dy).abs(),
          lessThanOrEqualTo(1.0),
        );
      },
    );
  });
}
