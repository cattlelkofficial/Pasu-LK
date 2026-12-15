# Pasu Mobile — Development Progress

This document tracks phase-by-phase engineering progress for the official **Pasu** Android mobile application (`pasu_mobile`), built with Flutter.

## Environment Snapshot

| Component | Verified Value |
|---|---|
| Flutter SDK | `3.50.1` (`stable`, `D:\development\flutter`) |
| Dart SDK | `3.14.0` |
| Android SDK | `C:\Users\Nive\AppData\Local\Android\Sdk` (API 35 `android-35`, API 36 `android-36`, API 37 `android-37.0`, build-tools `36.0.0`, CMake `3.22.1`) |
| Android NDK | `28.2.13676358` (`r28c`, installed at `Sdk\ndk\28.2.13676358`) |
| Gradle / AGP / Kotlin | Gradle `9.5.0`, AGP `9.3.1`, Kotlin `2.4.20` (`kotlin.incremental=false` for Windows cross-drive pub cache compatibility) |
| Java (JBR) | OpenJDK `25.0.4.1` (`D:\Android Studio\jbr\bin\java`) |
| Physical Test Device | Samsung Galaxy S25 Ultra (`SM S938B`, serial `R5CY60LZV0D`, `android-arm64`, Android 17 / API 37) |
| Emulator Test Device | `Medium_Phone_API_37.0` (`emulator-5554`, `android-x64`, Android 17 / API 37) |

## Phase Roadmap

- [x] **Phase 1 — Environment and build stability**
- [x] **Phase 2 — Foundation**
- [x] **Phase 3 (Backend/Auth Foundation)** — Encrypted session storage, login, registration, recovery, profile & farming profile management implemented; UI redesign scheduled in Stage E.
- [x] **Stage A — Template inspection, backup & compatibility audit**
- [x] **Stage B — Design system, 5-tab navigation & reusable livestock components**
- [x] **Stage C — Home dashboard, Explore livestock, Search/Filters & Saved listings**
- [x] **Stage D — Cattle listing details, Create listing, Seller management & Enquiries**
- [x] **Stage E — Splash/Welcome onboarding, Login/Register polish, Messaging, Notifications & Profile redesign**
- [x] **Stage F — Integration testing, performance pass & release APK/AAB**

---

## Phase 1 — Environment and Build Stability (Completed)

- Audited project structure, Gradle/AGP/Kotlin configuration, and verified NDK `28.2.13676358` (`r28c`) installation.
- Verified `flutter doctor -v`, `flutter pub get`, `flutter analyze`, `flutter test` (`1/1`), and `flutter run -d R5CY60LZV0D` launching `com.example.pasu_mobile/.MainActivity` (`pid 9681`) on Samsung S25 Ultra.

---

## Phase 2 — Foundation (Completed)

### Architecture & Backend Alignment
- Inspected the existing Pasu platform under `D:\The Cattle\supabase\`, `D:\The Cattle\src\index.css`, `D:\The Cattle\src\data.ts`, `D:\The Cattle\src\auth.ts`, and `D:\The Cattle\src\services\`.
- Added stable dependencies (`flutter_riverpod: ^3.5.0`, `go_router: ^18.1.4`, `supabase_flutter: ^2.18.3`, `flutter_secure_storage: ^11.2.0`, `shared_preferences: ^2.5.6`, `intl: ^0.20.3`).
- Established modular folder separation under `lib/`:
  - `config/`: `AppConfig` (environment-based config via `--dart-define` / `--dart-define-from-file`, zero hardcoded secrets) and `SriLankaConstants` (25 districts, common breeds, LKR currency config).
  - `theme/`: `PasuColors`, `PasuSpacing`, `PasuTypography`, and Material 3 `PasuTheme.light()` / `PasuTheme.dark()` matching Pasu's brand palette (`#214535` forest green, `#C8DF71` meadow lime, `#F7F5EF` warm cream, `#17231D` ink, `#C86D4D` terracotta).
  - `models/`: `AppError`, `UserProfile` (aligned with `public.profiles` and `profile_is_complete`), `CattleListing` / `CattleImage` (aligned with `public.cow_listings` & `public.cow_images`), and `SupabaseHealthStatus`.
  - `services/`: `LocalStorageService` + `SecureSupabaseLocalStorage` (Android KeyStore-backed session storage), `SupabaseService` (safe initialization & PKCE auth config), and `FormattingService` (`LKR` formatting, cattle age & daily milk yield formatters).
  - `repositories/`: `HealthRepository` (live `cow_listings` count & `platform_setting` RPC probe), `CattleRepository`, and `ProfileRepository`.
  - `providers/`: Riverpod providers (`service_providers.dart`, `theme_provider.dart`, `connectivity_provider.dart`).
  - `routing/`: `AppRoutes` / `AppRouteNames` and `appRouterProvider` (`StatefulShellRoute.indexedStack` across `Home`, `Browse`, `Sell`, `Messages`, `Profile` plus top-level auth, listing detail, and notifications routes).
  - `widgets/`: `PasuAppBar`, `PasuScaffoldShell`, `PasuCard`, `PasuButton`, `PasuBadge`, `PasuTextField`, `PasuLoadingView`, `PasuEmptyView`, and `PasuErrorView`.
  - `screens/`: `FoundationHomeScreen` (live Supabase connectivity card, Sri Lankan formatting & component showcase, route links) and `PlaceholderDestinationScreen` (clean destination shells for Phases 3–6 without fake data).
- Android build fixes & config:
  - Added `INTERNET` permission and updated `android:label="Pasu"` in `android/app/src/main/AndroidManifest.xml`.
  - Added `kotlin.incremental=false` in `android/gradle.properties` to resolve Kotlin `2.4.20` `RelocatableFileToPathConverter` cross-drive path failure (`C:\` Pub cache vs `D:\` project root) during Android plugin compilation.
  - Added `.env.example` and ignored `.env` / `.env.*` in `.gitignore`.

### Verification Results
- `flutter analyze`: Passed (`No issues found!`).
- `flutter test --reporter expanded`: Passed (`8/8` tests across `test/widget_test.dart` and `test/foundation_test.dart`).
- `flutter build apk --debug --dart-define-from-file=../.env.local`: Built `build\app\outputs\flutter-apk\app-debug.apk` cleanly.
- `flutter run -d emulator-5554 --dart-define-from-file=../.env.local`: Built (`47.8s`), installed (`1,566ms`), initialized Supabase (`Supabase init completed`), launched `com.example.pasu_mobile/.MainActivity` (`pid 7165`) on `Medium_Phone_API_37.0` (`Android 17`), and visually verified live connectivity (`Live connected`, `rbjzbvzgpolmdmdpjgki.supabase.co`, `Approved listings: 0`, `Support address: hello@pasu.lk`, `Max photos / listing: 6`).
- `flutter run -d R5CY60LZV0D --dart-define-from-file=../.env.local`: Built (`58.7s`), installed (`14.6s`), initialized Supabase (`Supabase init completed`), and launched `com.example.pasu_mobile/.MainActivity` (`pid 19560`, Impeller Vulkan) on Samsung S25 Ultra (`SM S938B`, Android 17).

### Next Development Step
- Proceed to **Stage C — Home Dashboard & Marketplace Browsing** (Splash/Welcome entry polish if sequenced with Stage C, live `cow_listings` Customer Home Dashboard, Explore Livestock grid, Search & 25-district Advanced Filters, and Saved Listings backed by `public.favourites`).

---

## Stage A — Template Inspection, Backup & Compatibility Audit (Completed)

- Preserved clean source backup in `D:\The Cattle\pasu_template_reference\pasu_mobile_backup_pre_redesign`.
- Cloned MarketKy (`https://github.com/mrezkys/marketky`) to `D:\The Cattle\pasu_template_reference\marketky` and secondary reference (`flutter_ecommerce_template`) separately for visual layout study.
- Audited `marketky`: identified Dart `>=2.7.0 <3.0.0` (0 nullable `?` types, 62 `@required` annotations, 69 `.withOpacity()` calls across 60 files), abandoned Dart-3-incompatible dependencies (`pecahan_rupiah`, `smooth_star_rating`), pre-v2 `flutter_svg`, and legacy Gradle `7.4` / AGP `7.1.2` / Kotlin `1.7.20`. Approved adopting MarketKy visual hierarchy natively inside `pasu_mobile` while keeping Pasu's architecture and Supabase backend intact.

---

## Stage B — Design System, Navigation & Reusable Components (Completed)

### Implemented Changes
- **Typography & Assets (`pubspec.yaml`, `assets/fonts/`):** Copied MIT-licensed `Poppins` and `Nunito` font weights into `assets/fonts/`, promoted `cupertino_ui: ^1.1.0` to a direct dependency in `pubspec.yaml`, and preserved zero abandoned template packages.
- **Brand Tokens & Material 3 Theme (`lib/theme/`):**
  - Updated `PasuColors` (`#173F32` primary, `#27634A` secondary, `#F6F7F2` background, `#FFFFFF` surface, `#202923` primary text, `#718078` secondary text, `#C9A66B` brass accent + coherent dark palette).
  - Updated `PasuTypography` (`Poppins` headings & tabular LKR price/metrics, `Nunito` body text) and `PasuTheme` (with `cupertino_ui`'s `CupertinoPageTransitionsBuilder` for iOS alongside `PredictiveBackPageTransitionsBuilder` for Android).
- **Navigation Shell (`lib/routing/`, `lib/widgets/pasu_scaffold_shell.dart`):**
  - Updated 5-item bottom navigation to **Home**, **Explore**, **Saved**, **Messages**, and **Profile**.
  - Added Stage C–E typed routes (`/explore`, `/saved`, `/search`, `/seller`, `/seller/create`, `/seller/enquiries`, `/cattle/:id`, `/notifications`) plus `/browse -> /explore` redirect and fixed `unnecessary_const` lint in `app_router.dart`.
- **Reusable Widgets & Livestock Components (`lib/widgets/`, `lib/components/`):**
  - Updated `PasuAppBar`, `PasuCard`, `PasuBadge` (with `accent` brass tone), `PasuButton` (with `secondary` and `accent` variants), and `PasuStateViews` (`PasuSkeletonBox`, `PasuSkeletonCard`).
  - Added `PasuSectionHeader`, `PasuSearchBarButton`, `PasuMenuTile`.
  - Added `CattleListingCard` (`grid` and `horizontal` livestock layouts), `CattleListingStatusBadge`, `CattleImageGallery` + `CattleFullscreenImageViewer`, `CattleHealthSpecsCard`, `CattleSellerCard`, `CattleBreedChipStrip`, and `SellerWorkspaceBanner`.
- **Compilation & Test Updates:**
  - Added `package:cupertino_ui/cupertino_ui.dart` import in `lib/theme/pasu_theme.dart` for `CupertinoPageTransitionsBuilder()`.
  - Removed invalid `const` from dynamic `PasuSectionHeader` subtitle in `lib/screens/foundation_home_screen.dart`.
  - Updated `test/widget_test.dart`, `test/foundation_test.dart`, and added `test/design_system_test.dart`.

### Verification Results
- `flutter pub get`: Resolved cleanly (`cupertino_ui 1.1.7` direct).
- `dart format lib test`: `Formatted 59 files (0 changed) in 0.23 seconds`.
- `flutter analyze`: `No issues found! (ran in 7.8s)`.
- `flutter test --reporter expanded`: **`12/12 All tests passed!`**.
- `flutter run -d R5CY60LZV0D --dart-define-from-file=../.env.local`: Built APK (`20.6s`), installed (`15.5s`), initialized live Supabase (`Supabase init completed`), and verified rendering cleanly via `adb` screenshot on Samsung Galaxy S25 Ultra (`SM S938B`, `pid 4602`, Impeller Vulkan).

### Next Development Step
- Begin **Stage D** (Listing Detail `/cattle/:id`, Seller Hub, Listing Creation, and Enquiries/Verification).

---

## Stage C — Marketplace Browsing & Light-Theme Refinement (Completed)

### Implemented Changes
- **Light-Only Palette & Off-White Focus (`lib/app.dart`, `lib/screens/profile/`):** Locked `PasuApp` to `ThemeMode.light` (`#F6F7F2` dominant canvas with `#173F32` / `#27634A` primary green and untouched fonts/typography).
- **Filtering, Persistence & Live Repositories (`lib/models/cattle_filter.dart`, `lib/services/local_storage_service.dart`, `lib/repositories/`):**
  - Added `CattleFilter` and `CattleSortOption` supporting breed, district, gender, price, age, yield, verified-seller, query, and server/client sorting.
  - Updated `CattleRepository` with server-side filters/sorting plus `fetchListingById`, and added `FavouritesRepository` (`public.favourites` bookmark CRUD).
  - Extended `LocalStorageService` with persistent recent-search history (`getRecentSearches`, `addRecentSearch`, `removeRecentSearch`, `clearRecentSearches`).
- **State & Marketplace Screens (`lib/providers/marketplace_provider.dart`, `lib/screens/home/`, `lib/screens/marketplace/`, `lib/screens/saved/`, `lib/routing/app_router.dart`):**
  - Replaced `foundation_home_screen.dart` with live `HomeScreen` featuring search entry, breed filter chips, district selector, featured horizontal cattle cards (`CattleListingCard` preserved unchanged), and curated Sri Lankan dairy district shortcuts.
  - Built `ExploreScreen` (sort/filter chips, responsive 2-column grid, `CattleAdvancedFilterSheet`, `CattleQuickPreviewSheet`), `SearchScreen` (live debounced query + recent searches), and `SavedScreen` (authenticated bookmarks sync).
- **Profiles RLS Recursion Fix (Applied & Verified Live on `rbjzbvzgpolmdmdpjgki`):**
  - Fixed `ERROR: 42P17: infinite recursion detected in policy for relation "profiles"` on `"users update own profile"` by replacing the inline `public.profiles` subquery with `private.is_active_admin()` and `private.can_update_own_profile(...)` (`SECURITY DEFINER`, `search_path = public, pg_catalog`, restricted to `authenticated`/`service_role`).
  - Added `"users insert own profile"` (`TO authenticated`), split `SELECT` into `"anon view approved seller public profile"` (column-restricted to `id, full_name, is_verified`) and `"authenticated view relevant profiles"`, hardened `set_updated_at()` (`search_path`) and `handle_new_user()` (null-safe `email`, `on conflict do nothing`), and verified live RLS CRUD, cross-user isolation, role-escalation blocks, PostgREST responses (`200` listing join / `401` anon `profiles.email`), and `get_advisors`.

### Verification Results
- `dart format lib test`: `Formatted 69 files (0 changed) in 0.27 seconds`.
- `flutter analyze`: `No issues found! (ran in 1.4s)`.
- `flutter test --reporter expanded`: **`16/16 All tests passed!`**.
- `flutter run -d R5CY60LZV0D --dart-define-from-file=../.env.local`: Built `app-debug.apk` (`20.3s`), installed (`13.6s`), initialized live Supabase (`Supabase init completed`), and verified `Home`, `Explore`, `Saved`, `Messages`, and `Profile` tabs live on Samsung Galaxy S25 Ultra (`SM S938B`).

---

## Stage D — Listing Details, Create/Edit Listing, Seller Hub & Enquiries (Completed)

### Implemented Changes
- **Models & Validation (`lib/models/`):**
  - Extended `CattleListing` (`isApproved`, `isRejected`, `canSellerEdit`) and added `CattleListingInput` (constraint validation + serialization) and `SellerContact` in `lib/models/cattle_listing.dart`.
  - Added `SellerEnquiry` (`lib/models/seller_enquiry.dart`) for `public.enquiries` and `SellerVerificationRequest` / `SellerVerificationState` (`lib/models/seller_verification.dart`) for `public.seller_verification_requests`.
- **Live Repositories & Image Upload (`lib/repositories/`, `pubspec.yaml`):**
  - Added `image_picker: ^1.2.4` and wired multi-photo selection + `cattle-images` Storage bucket upload (`uploadBinary`) with 10 MB/file validation and partial-upload cleanup in `CattleRepository` (`createListing`, `updateListing`, `updateOwnListingStatus`, `fetchMyListings`, `fetchEditableListing`, `fetchSellerContact`, `fetchMaxListingImages`).
  - Added `EnquiriesRepository` (`fetchMyEnquiries`, `createEnquiry`, `updateEnquiryStatus`) and `VerificationRepository` (`fetchMyVerificationState`, `requestVerification`), exposed via `service_providers.dart` and `seller_provider.dart`.
- **Stage D Screens & Routing (`lib/screens/`, `lib/components/`, `lib/routing/`):**
  - Added `CattleListingDetailScreen` (`/cattle/:id`) featuring `CattleImageGallery` with fullscreen zoom, `CattleHealthSpecsCard`, `CattleSellerCard`, bookmark sync, clipboard share, owner phone contact (`seller_contact` RPC), rejection feedback banner, and `showSendEnquirySheet`.
  - Added `SellerHubScreen` (`/seller`) with Live/Pending/Enquiries metrics, seller verification status & request modal sheet, status tabs, search filtering, and draft/review transitions.
  - Added `CreateEditListingScreen` (`/seller/create` & `/seller/edit/:id`) with Breed/Gender/Age/LKR/District/City fields, Daily/AM/PM yield, health/vaccination/pregnancy selectors, gallery & camera photo picker, and Draft / Submit Review actions.
  - Added `SellerEnquiriesScreen` (`/seller/enquiries`) with Received/Sent/Open filtering and reply/close actions, plus `Seller Hub` and `Enquiries` links inside `ProfileScreen`.

### Verification Results
- `flutter pub get`: Resolved cleanly with `image_picker: ^1.2.4` (`image_picker_android 0.8.13+25`).
- `dart format lib test`: `Formatted 80 files` cleanly.
- `flutter analyze`: `No issues found! (ran in 1.4s)`.
- `flutter test --reporter expanded`: **`23/23 All tests passed!`** (including `test/seller_stage_d_test.dart`).
- `flutter run -d R5CY60LZV0D --dart-define-from-file=../.env.local`: Built `app-debug.apk` (`18.7s`), installed (`14.3s`), initialized Supabase (`Supabase init completed`), and ran cleanly on Samsung Galaxy S25 Ultra (`SM S938B`, Vulkan Impeller).

### Next Development Step
- **Stage E Completed — Proceed to Stage F** (Integration testing, performance pass & release APK/AAB).

---

## Stage E — Real-Time Messaging, Notifications, Onboarding & Account Flow Polish (Completed)

### Implemented Changes
- **Messaging & Notifications Models/Repositories (`lib/models/chat_models.dart`, `lib/models/app_notification.dart`, `lib/repositories/`):**
  - Added `ChatParticipant`, `ChatConversation`, `ChatMessage`, `AiReplySettings`, and `AppNotification`.
  - Added `MessagingRepository` covering private conversation listing, `create_conversation` RPC, Realtime Postgres INSERT + typing broadcast (`subscribeToConversation`, `broadcastTyping`), 5 MB `message-attachments` uploads with 1-hour signed URLs, read receipts (`message_read_receipts`), `user_presence`, offline AI auto-reply settings (`profiles`), `block_conversation`, `handover_conversation`, and `user_reports`.
  - Added `NotificationsRepository` (`public.notifications` list, unread count, single & bulk mark-as-read) and Riverpod providers (`lib/providers/communication_provider.dart`).
  - Added onboarding completion persistence in `LocalStorageService` (`hasCompletedOnboarding`, `setOnboardingCompleted`).
- **Stage E Screens, Navigation & Entry Points (`lib/screens/`, `lib/components/`, `lib/routing/`):**
  - Added `MessagesScreen` (`lib/screens/messages/messages_screen.dart`) with inbox cards, unread/online/blocked states, and offline AI reply settings modal sheet.
  - Added `ConversationScreen` (`lib/screens/messages/conversation_screen.dart`) with listing context strip, human/AI/system bubbles, signed-URL attachment viewer, typing indicator, image attachment picker, block, handover, and moderation reporting.
  - Added `NotificationsScreen` (`lib/screens/notifications/notifications_screen.dart`) and live unread `NotificationBellButton` across `HomeScreen` and `ProfileScreen`.
  - Added `SplashScreen` & `WelcomeScreen` (`lib/screens/onboarding/welcome_screen.dart`), wired `/splash`, `/welcome`, `/messages`, protected `/messages/:id`, and `/notifications` in `lib/routing/app_router.dart`.
  - Wired `openCattleConversation` / `openCattleConversationWithContainer` (`lib/components/cattle_chat_helper.dart`) into `CattleListingDetailScreen` and `CattleQuickPreviewSheet`, and preserved `redirectTo` navigation in `RegisterScreen`.
- **Shared Supabase Live Seed Data (`rbjzbvzgpolmdmdpjgki`):**
  - Uploaded 9 cattle photographs to the `cattle-images` Storage bucket and published 6 approved, verified `cow_listings` under `niknive7@gmail.com` (`5988949f-fe05-4f00-a395-cf1c907f40d3`, `"Nive"`), shared automatically by both Pasu Mobile and the Pasu LK website.

### Verification Results
- `dart format lib test`: Formatted `92` files cleanly.
- `flutter analyze`: `No issues found! (ran in 3.7s)`.
- `flutter test --reporter expanded`: **`28/28 All tests passed!`** (including `test/stage_e_test.dart`).
- `flutter build apk --release --dart-define-from-file=../.env.local`: Built `build\app\outputs\flutter-apk\app-release.apk` (`56.6MB` in `404.3s`), installed onto Samsung Galaxy S25 Ultra (`SM S938B` / `R5CY60LZV0D`), cold-started standalone cleanly (`pid 20695`, Vulkan Impeller), and confirmed live seeded Supabase listings rendering directly on device without PC tethering.

---

## Bug Fix Pass — Post-Stage E Hardening & Device Launch (Completed)

### Implemented Fixes
- **Error Handling & Resilience (`lib/models/app_error.dart`, `lib/repositories/messaging_repository.dart`, `lib/repositories/cattle_repository.dart`, `lib/repositories/enquiries_repository.dart`):**
  - Wrapped chat attachment byte-reads and Supabase Storage uploads in structured `try/catch` (`AppError` / `StorageException`) with storage rollback if `messages` insert fails; guarded `_pickAttachment()`, `_sendMessage()`, and conversation menu actions in `ConversationScreen`.
  - Sanitized search query terms in `CattleRepository.fetchApprovedListings` (stripping `[%_\\,()"'*]` and collapsing whitespace) to prevent PostgREST `.or()` filter syntax failures.
  - Added `.select('id').maybeSingle()` row-affected verification on `updateListing`, `updateOwnListingStatus`, and `updateEnquiryStatus`, rolled back both `cow_images` rows and storage objects on partial photo-upload failures, checked profile fields before attributing `42501` errors to incomplete profiles, and introduced `ListingPhotoUploadError` (`CreateEditListingScreen` retries via update instead of inserting duplicate rows).
- **Presence, Unread Counts & Lifecycle Safety (`lib/screens/messages/`, `lib/providers/auth_provider.dart`, `lib/providers/seller_provider.dart`, `lib/components/`, `lib/screens/seller/`, `lib/screens/notifications/`):**
  - Added `WidgetsBindingObserver` + `dispose()` offline updates in `ConversationScreen` (`online`/`away`/`offline`) and marked presence `offline` in `AuthNotifier.signOut()`.
  - Awaited `markMessagesRead()` before invalidating `conversationsProvider`.
  - Fixed deactivated `BuildContext` / disposed `WidgetRef` / modal controller disposal hazards across `cattle_quick_preview_sheet.dart`, `cattle_enquiry_sheet.dart`, `seller_hub_screen.dart` (`_VerificationRequestSheet`), `seller_enquiries_screen.dart`, `create_edit_listing_screen.dart`, `notifications_screen.dart`, `messages_screen.dart`, and `explore_screen.dart`, using container-safe invalidation (`invalidateListingMutationProvidersFromContainer`).
- **Routing, Recovery, Profile Hydration & Layout (`lib/providers/auth_provider.dart`, `lib/routing/app_router.dart`, `lib/screens/profile/`, `lib/screens/auth/`, `lib/screens/marketplace/search_screen.dart`, `lib/components/cattle_advanced_filter_sheet.dart`):**
  - Fixed `_handleAuthEvent` ternary in `AuthNotifier` so `AuthStatus.passwordRecovery` is preserved across non-`userUpdated` auth events.
  - Ordered `AuthStatus.initializing` handling ahead of `/auth-callback` and protected-route guards in `AppRouter`, removed `AppRoutes.accountSettings` from `_protectedPaths`, redirected `AccountSettingsScreen` sign-out directly to `AppRoutes.home`, and replaced stack-wiping `.go()` calls with `canPop()`/`pop()` or `push()` in `CreateEditListingScreen`, `EditProfileScreen`, `FarmingProfileScreen`, `RegisterScreen`, and `ForgotPasswordScreen`.
  - Hydrated `EditProfileScreen` and `FarmingProfileScreen` via `ref.listen(authProvider, ...)` when profile sync completes asynchronously after mount, and wrapped long text rows in `Expanded`/`Flexible` in `ProfileScreen`, `FarmingProfileScreen`, `MessagesScreen`, and `CattleAdvancedFilterSheet`.

### Verification Results
- `dart format lib test`: Formatted `93` files cleanly.
- `flutter analyze`: `No issues found! (ran in 3.7s)`.
- `flutter test --reporter expanded`: **`34/34 All tests passed!`** (including `test/bug_fixes_test.dart`).
- `flutter build apk --release --dart-define-from-file=../.env.local`: Built `build\app\outputs\flutter-apk\app-release.apk` (`56.6MB` in `95.9s`), installed (`Success`), and launched on Samsung Galaxy S25 Ultra (`SM S938B` / `R5CY60LZV0D`).

---

## Supabase Recovery & UI Cleanup Pass (Completed)

### Implemented Changes
- **Supabase Live Connection & Timeout Guards (`lib/repositories/health_repository.dart`, `lib/repositories/cattle_repository.dart`):**
  - Diagnosed Supabase project `pasu.lk` (`rbjzbvzgpolmdmdpjgki`, `ap-south-1`) waking from paused state (`COMING_UP` -> `ACTIVE_HEALTHY`, restoring live DNS resolution and `HTTP 200` REST access for all 6 approved listings).
  - Added explicit `12s`/`15s` request timeouts and `TimeoutException` handling in `HealthRepository.checkConnectivity()` and `CattleRepository.fetchApprovedListings()`.
- **Verified Badge & Gold Accent Removal (`lib/widgets/pasu_card.dart`, `lib/widgets/pasu_app_bar.dart`, `lib/widgets/pasu_badge.dart`, `lib/theme/pasu_theme.dart`, `lib/components/`, `lib/screens/profile/`, `lib/screens/onboarding/`):**
  - Removed the `"Verified"` overlay badge on `CattleListingCard`, the verified icon/badge on `CattleSellerCard`, and the `'Verified seller'` badge on `ProfileScreen`.
  - Removed the 3px gold top accent bar from `PasuCard`, gold outline borders from `PasuAppBar`, `_PasuEmblem`, `SellerWorkspaceBanner`, and `PasuBadgeTone.accent`, switched `TabBarThemeData.indicatorColor` to `scheme.primary`, and updated dark-chip highlights in `CattleBreedChipStrip`.
- **Tests:** Added regression coverage in `test/bug_fixes_test.dart` verifying omitted verified badges and gold accent bars; **`35/35` tests pass** cleanly (`flutter analyze` clean).

---

## Application Standards Pass (Completed)

### Implemented Changes
- **User-Friendly Error Normalization & Crash Fallback (`lib/models/app_error.dart`, `lib/main.dart`, `lib/providers/auth_provider.dart`, `lib/repositories/health_repository.dart`, `lib/screens/`, `lib/components/cattle_chat_helper.dart`):**
  - Updated `AppError.toString()` to omit internal `[code]` prefixes and added `AppError.userMessage(...)` to map `AppError`, `TimeoutException`, and `SocketException`/`Failed host lookup`/`ClientException`/`HandshakeException` errors into clean user-facing messages across auth, profile, health check, and chat flows.
  - Added a release-mode `ErrorWidget.builder` fallback and `SystemChrome.setSystemUIOverlayStyle` in `lib/main.dart`, plus light-bar `systemOverlayStyle` on `AppBarTheme` in `lib/theme/pasu_theme.dart`.
- **Android Manifest, Light Launch Theme & Metadata (`android/app/src/main/AndroidManifest.xml`, `android/app/src/main/res/`, `pubspec.yaml`):**
  - Added `ACCESS_NETWORK_STATE` permission and `android:allowBackup="false"` in `AndroidManifest.xml`, and updated `pubspec.yaml` description to `"Pasu — Sri Lanka Dairy & Cattle Marketplace."`.
  - Added `values/colors.xml` (`#F6F7F2`) and aligned day/night `LaunchTheme` and `NormalTheme` (`values/styles.xml`, `values-night/styles.xml`, `drawable/launch_background.xml`, `drawable-v21/launch_background.xml`) to `Theme.Light.NoTitleBar` so OS dark mode does not flash black before Flutter's light frame.
- **Scroll, Keyboard, Image Memory & Accessibility Standards (`lib/screens/`, `lib/components/`):**
  - Added `AlwaysScrollableScrollPhysics()` on `RefreshIndicator` scrollables (`HomeScreen`, `ExploreScreen`, `SearchScreen`, `ListingDetailScreen`, `SavedScreen`, `ProfileScreen`, `NotificationsScreen`, `MessagesScreen`, `SellerHubScreen`, `SellerEnquiriesScreen`), wrapped `NotificationsScreen` error branch in `RefreshIndicator`, and added `ScrollViewKeyboardDismissBehavior.onDrag` on scrollable forms and search screens.
  - Added `gaplessPlayback: true` and `cacheWidth` (`800` on cards, `300` on seller thumbnails, `900` on chat attachment previews) on network images, and added `Semantics(button: true, toggled: isSaved, ...)` on `CattleListingCard` bookmark actions.
- **Tests:** Added unit coverage in `test/bug_fixes_test.dart` for `AppError.toString()` and `AppError.userMessage(...)`.

### Verification Results
- `dart format lib test`: Formatted `93` files (`1` changed) cleanly.
- `flutter analyze`: `No issues found! (ran in 4.1s)`.
- `flutter test --reporter expanded`: **`37/37` tests passed** (All tests passed!).
- `flutter build apk --release --dart-define-from-file=../.env.local`: Built `build\app\outputs\flutter-apk\app-release.apk` (`56.6MB` in `74.8s`), installed on `SM_S938B` (`R5CY60LZV0D`), and verified cold launch (`com.example.pasu_mobile/.MainActivity`, `LaunchState: COLD`, `pid 30768`, no `FATAL`/`AndroidRuntime`/`Exception` entries in `logcat`).

---

## Complete UI/UX Redesign Pass (Completed)

### Implemented Changes
- **Preserved Brand Colours & Backend Integrity:** Kept `lib/theme/pasu_colors.dart` hex palette, repositories, Supabase integrations, Riverpod state providers, GoRouter paths, and `pubspec.yaml` dependencies intact without additions or removals.
- **Unified Motion & Overlay System (`lib/widgets/pasu_motion.dart`, `lib/widgets/pasu_overlays.dart`, `lib/routing/app_router.dart`):**
  - Added `PasuMotion` curves/durations, `PasuPressable` tactile pointer-down scale feedback, `PasuFadeSlideIn` staggered reveals (with `MediaQuery.maybeDisableAnimationsOf` respect), `PasuExpandableSection` animated height/rotation panels, and `PasuShimmer` skeleton highlight sweeps.
  - Added `buildPasuTransitionPage` slide-and-fade route transitions across pushed GoRouter routes, `showPasuBottomSheet` (`24dp` rounded handle & backdrop scrim), and `showPasuDialog` scale-fade dialog animations.
- **Design System & Core Widget Upgrade (`lib/theme/pasu_spacing.dart`, `lib/theme/pasu_theme.dart`, `lib/widgets/`):**
  - Introduced `PasuShadows` ambient forest-tinted elevations and refined radii (`radiusSm: 10`, `radiusMd: 14`, `radiusLg: 18`, `radiusXl: 22`), input decorations, chip themes, navigation bar indicator styling, floating action buttons, cards (`PasuCard`), buttons (`PasuButton` with animated icon/spinner switching), app bars (`PasuAppBar`), badges (`PasuBadge`), search bar button (`PasuSearchBarButton`), section headers (`PasuSectionHeader`), menu tiles (`PasuMenuTile`), district picker (`PasuSearchablePickerField`), shimmer skeletons (`PasuSkeletonBox`, `PasuSkeletonCard`), and docked bottom navigation (`PasuScaffoldShell`).
- **Marketplace Components & All 19 Screens Redesigned (`lib/components/`, `lib/screens/`):**
  - Upgraded `CattleListingCard`, `CattleBreedChipStrip`, `CattleImageGallery` (shimmer placeholder + bottom contrast scrim + animated dot pills + fade viewer transition), `CattleHealthSpecsCard`, `CattleSellerCard`, `SellerWorkspaceBanner`, `NotificationBellButton`, and modal sheets (`cattle_advanced_filter_sheet.dart`, `cattle_enquiry_sheet.dart`, `cattle_quick_preview_sheet.dart`).
  - Redesigned Home, Explore, Search, Listing Detail (with expandable farm notes & elevated sticky CTA dock), Saved, Messages (conversation inbox + AI settings sheet + asymmetric chat bubbles + shimmer attachments), Notifications, Welcome/Splash, Profile (`PasuMenuTile` settings + animated Seller Readiness progress), Edit Profile, Farming Profile, Account Settings, Seller Hub, Create/Edit Listing, Seller Enquiries, Login, Register, Forgot Password, and Reset Password with unified `AppError.userMessage` normalization and keyboard/scroll polish.
- **Tests:** Removed duplicate unit test in `test/bug_fixes_test.dart`, updated `SavedScreen` header icon so card bookmark test targets unambiguously, and added `PasuFadeSlideIn` / `PasuExpandableSection` / `PasuPressable` widget tests in `test/design_system_test.dart`.

### Verification Results
- `dart format lib test`: Formatted `95` files cleanly.
- `flutter analyze`: `No issues found! (ran in 1.7s)`.
- `flutter test --reporter expanded`: **`37/37` tests passed** (All tests passed!).
- `flutter build apk --release --dart-define-from-file=../.env.local`: Built `build\app\outputs\flutter-apk\app-release.apk` (`56.8MB` in `51.1s`), installed on `R5CY60LZV0D`, and verified cold launch (`com.example.pasu_mobile/.MainActivity`, `LaunchState: COLD`, `pid 25076`, zero `flutter|FATAL|AndroidRuntime|Exception` entries in `logcat`).

### Next Development Step
- Begin **Stage F** (End-to-end integration tests, performance profiling, and Play Store release signing configuration).

---

## Seller Listing Removal Pass (Completed)

### Implemented Changes
- **Supabase Migration (`../supabase/migrations/202612140001_seller_listing_removal.sql`, `../supabase/APPLY_ALL.sql`):**
  - Updated `enquiries_cow_listing_id_fkey` to `ON DELETE CASCADE`, updated `"owners update listings"` (`TO authenticated`) to include `'approved'` and `'inactive'` in `USING` while keeping `WITH CHECK (listing_status <> 'approved')`, and added `"owners delete own listings"` (`TO authenticated`) enforcing ownership and blocking hard deletes when `transactions` or `user_reports` (listing or conversation) exist. *(Pending SQL Editor execution on live Supabase project `rbjzbvzgpolmdmdpjgki`.)*
- **Repository, Cache Invalidation & Badges (`lib/repositories/cattle_repository.dart`, `lib/providers/seller_provider.dart`, `lib/components/cattle_status_badge.dart`):**
  - Added `ListingRemovalOutcome` (`deleted`, `deactivated`), `CattleRepository.removeOwnListing(listingId)` (hard delete + `_deleteOwnedListingStorageFolder` with `'inactive'` fallback when `transactions` or reports prevent deletion), and `CattleRepository.extractOwnedListingStoragePath` restricting Storage cleanup strictly to `{userId}/{listingId}/...` so shared seed photos are untouched.
  - Expanded `_invalidateListingMutations` / `invalidateListingMutationProvidersFromContainer` to also invalidate `savedIdsProvider`, `savedListingsProvider`, `myEnquiriesProvider`, `conversationsProvider`, and `sellerContactProvider(listingId)`.
  - Added `'inactive'` -> `'Hidden'` badge mapping in `cattle_status_badge.dart`.
- **Confirmation Dialog & Seller UI (`lib/components/cattle_listing_removal_helper.dart`, `lib/screens/seller/seller_hub_screen.dart`, `lib/screens/marketplace/listing_detail_screen.dart`, `lib/screens/seller/create_edit_listing_screen.dart`):**
  - Added `confirmAndRemoveCattleListing` (`showPasuDialog`, live-listing badge warning, audit fallback notice, navigation pop, full cache invalidation, and outcome snackbar).
  - Added `'Hidden'` (`inactive`) filter tab, `Hide`, `Move to draft`, and `Remove` actions in `SellerHubScreen`, and owner `Remove listing` actions in `CattleListingDetailScreen` and `CreateEditListingScreen`.
- **Tests (`test/seller_stage_d_test.dart`):**
  - Added unit tests for `CattleRepository.extractOwnedListingStoragePath` and widget tests for `SellerHubScreen` hide/remove and `CattleListingDetailScreen` confirmation + audit-safe deactivation notice.

### Verification Results
- `dart format lib test`: Formatted `96` files cleanly.
- `flutter analyze`: `No issues found! (ran in 1.7s)`.
- `flutter test --reporter expanded`: **`40/40` tests passed** (All tests passed!).
- `flutter build apk --release --dart-define-from-file=../.env.local`: Built `build\app\outputs\flutter-apk\app-release.apk` (`56.8MB` in `49.6s`), installed on `R5CY60LZV0D` (`Success`), and verified cold launch (`com.example.pasu_mobile/.MainActivity`, `LaunchState: COLD`, `TotalTime: 332`, `PID=16500`, no Flutter/app errors in `logcat`).

---

## UI Alignment & Layout Polish Pass (Completed)

### Implemented Changes
- **Shell Dock, AppBar & Core Widgets (`lib/widgets/`):**
  - Updated `PasuScaffoldShell` (`pasu_scaffold_shell.dart`) with an `84px` dock stack over a `70px` surface bar, clamped label text scaling (`1.15x`), `48x48` elevated centered `List Cattle` action, and `StrutStyle` label boxes aligning all 5 bottom tab labels on the exact same horizontal baseline.
  - Fixed `PasuAppBar` (`pasu_app_bar.dart`) `preferredSize` (`+1px` for the fallback hairline `Divider`) and `titleSpacing` on pushed routes; added trailing gap, text truncation guards, and `MaterialTapTargetSize.shrinkWrap` in `PasuSectionHeader`; added `alignLabelWithHint` in `PasuTextField`; added single-line overflow guards in `PasuSearchablePickerField` and `PasuMenuTile`; added `compact` horizontal padding in `PasuButton` for split action pairs; and standardized max-width sizing across `PasuEmptyView` / `PasuErrorView`.
- **Marketplace Screens & Cards (`lib/screens/home/`, `lib/screens/marketplace/`, `lib/screens/saved/`, `lib/components/`):**
  - Matched Home search field and filter button heights via `IntrinsicHeight`, constrained the AppBar district `ActionChip`, added gap before `_CompactSellerCard` CTA button, and balanced `_CompactConnectivityStrip` icon button padding.
  - Replaced `40px` clipped chip strips with scrollable shrink-wrapped chip strips on `ExploreScreen` and `CattleBreedChipStrip`; added `contentPadding` overrides, keyboard-safe centered empty/error views, and non-truncating flex ratios (`2:3` + `compact`) across `SearchScreen`, `SavedScreen`, and `CattleListingDetailScreen`.
  - Updated `CattleListingCard` (`Wrap` price/yield row, `124px` horizontal badge thumbnail alignment, gap before yield pill, non-colliding photo header row), `CattleSellerCard` (`2:3` `compact` action row), `CattleHealthSpecsCard` (paired `IntrinsicHeight` rows + flexible vet badge), `CattleImageGallery` (non-overlapping centered dots and counter pill), `CattleAdvancedFilterSheet` (`runSpacing` + slider alignment), and `CattleEnquirySheet`.
- **Seller, Messaging, Notifications, Profile & Onboarding (`lib/screens/`):**
  - Removed duplicate `'Hide'` and `'Remove'` buttons on `_SellerListingRowCard` in `SellerHubScreen`, equalized 3-column `_MetricTile` heights via `IntrinsicHeight`, and wrapped verification request modal in `SingleChildScrollView`.
  - Aligned 2-column form rows (`CrossAxisAlignment.start`), full-width `SegmentedButton`, profile banner spacing, photo remove chip, and `2:3` `compact` draft/submit buttons in `CreateEditListingScreen`; fixed `SellerEnquiriesScreen` chip strip, wrapped header badges, and price gap.
  - Fixed `MessagesScreen` timestamp/badge gaps and scrollable AI settings sheet, `ConversationScreen` bottom-anchored `CrossAxisAlignment.end` multi-line composer and `'View'` button spacing, `NotificationsScreen` action padding, `ProfileScreen` / `FarmingProfileScreen` / `WelcomeScreen` / `PlaceholderDestinationScreen` responsive centering and flex alignment.
- **Tests (`test/foundation_test.dart`, `test/design_system_test.dart`):**
  - Added bottom dock label baseline & elevated center `+` icon assertions and a narrow `360x760` (`1.3x` text scale) widget test verifying `PasuAppBar` height, `CattleListingCard`, `CattleHealthSpecsCard`, and `CattleSellerCard`.

### Verification Results
- `dart format lib test`: Formatted `96` files (`14` changed) in `0.87s`.
- `flutter analyze`: `No issues found! (ran in 2.0s)`.
- `flutter test --reporter expanded`: **`41/41` tests passed** (All tests passed!).
- `flutter build apk --release --dart-define-from-file=../.env.local`: Built `build\app\outputs\flutter-apk\app-release.apk` (`56.9MB` in `51.3s`), installed on `R5CY60LZV0D` (`Success`), and cold-launched `com.example.pasu_mobile/.MainActivity` (`LaunchState: COLD`, `TotalTime: 269`, `PID=23139`).

---

## PGRST116 Mutation Fix & Delete Policy Hardening (Completed)

### Root Causes & Implemented Fixes
- **PostgREST `.maybeSingle()` on `DELETE`/`UPDATE` (`lib/repositories/cattle_repository.dart`, `lib/repositories/enquiries_repository.dart`):** In `postgrest-2.9.1`, `.maybeSingle()` still sends `Accept: application/vnd.pgrst.object+json` for non-`GET` requests, causing 0-row RLS-filtered mutations to throw `PostgrestException(code: 'PGRST116')` instead of returning empty/`null`. Replaced `.select('id').maybeSingle()` with `.select('id')` list checks (`isNotEmpty` / `isEmpty`) across `updateListing`, `updateOwnListingStatus`, `removeOwnListing`, and `updateEnquiryStatus`.
- **Clean PostgREST JSON Error Normalization (`lib/models/app_error.dart`):** Added `AppError.normalizePostgrestMessage(...)` so JSON-formatted PostgREST errors never surface verbatim in SnackBars/UI.
- **Verified Live Supabase Schema (`rbjzbvzgpolmdmdpjgki`):** Executed `202612140001_seller_listing_removal.sql` in Supabase SQL Editor (`npm run db:check` passed locally across all 12 migrations), and confirmed live via `execute_sql`: `enquiries_cow_listing_id_fkey` is `CASCADE`, `"owners delete own listings"` (`DELETE`, `TO authenticated`) is active, and `"owners update listings"` includes `'approved'`/`'inactive'` (`WITH CHECK` still guards `<> 'approved'`). Also verified all child cascade FKs (`conversation_participants`, `messages`, `message_read_receipts`, `ai_reply_logs`, `conversation_reports`) and triggers.
- **Tests (`test/bug_fixes_test.dart`):** Added unit test for `AppError.normalizePostgrestMessage` and an in-process HTTP server regression test verifying `CattleRepository.removeOwnListing` never sends `Accept: application/vnd.pgrst.object+json` on `DELETE`/`PATCH` and handles 0-row fallback and `'listing_delete_denied'` cleanly.

### Verification Results
- `dart format lib test`: Formatted `96` files (`1` changed) cleanly in `0.59s`.
- `flutter analyze`: `No issues found! (ran in 2.4s)`.
- `flutter test --reporter expanded`: **`42/42` tests passed** (All tests passed!).
- `flutter build apk --release --dart-define-from-file=../.env.local`: Built `build\app\outputs\flutter-apk\app-release.apk` (`56.9MB` in `52.3s`), installed on `R5CY60LZV0D` (`Success`), and cold-launched `com.example.pasu_mobile/.MainActivity` (`LaunchState: COLD`, `TotalTime: 363`, `PID=30931`).

---

## Backend Brand & Crash Hygiene Pass (Completed)

### Implemented Changes
- **Global Error Sanitization & Crash Isolation (`lib/models/app_error.dart`, `lib/main.dart`, `lib/services/`):**
  - Added `AppError.sanitizeUserFacingMessage` and `AppError.fromBackendMessage`, automatically redacting any error/exception mentioning Supabase, project hostnames (`.supabase.co`, `rbjzbvzgpolmdmdpjgki`), PostgREST/PostgreSQL/SQL/PGRST/migration jargon, env vars, or raw Dart subtype crash messages across `AppError.userMessage`, `AppError.normalizePostgrestMessage`, `AuthService._friendlyAuthMessage`, `SupabaseService`, and all repository catches.
  - Replaced `ErrorWidget.builder` fallback with `PasuCrashFallbackView` wrapped safely in `Directionality`/`Material`, and suppressed raw release-mode framework error banners/traces via `FlutterError.onError` and `PlatformDispatcher.instance.onError`.
- **Clean Pasu User-Facing Copy (`lib/screens/`, `lib/repositories/`):**
  - Updated `HomeScreen` (`'Connecting to Pasu...'` and `'0 cattle listings live'` / `'Marketplace online'` / `'Marketplace sync offline'` without exposing `status.host`), `ProfileScreen`, `PlaceholderDestinationScreen`, `HealthRepository`, and `CattleRepository` so zero internal backend branding appears anywhere inside the app.
- **Tests (`test/bug_fixes_test.dart`, `test/foundation_test.dart`):**
  - Added unit tests for `AppError` backend/crash sanitization and `PasuCrashFallbackView`, plus `HomeScreen` assertions verifying zero `Supabase` / `supabase.co` text.

### Verification Results
- `dart format lib test`: Formatted `96` files (`1` changed) cleanly in `0.68s`.
- `flutter analyze`: `No issues found! (ran in 3.4s)`.
- `flutter test --reporter expanded`: **All tests passed (`43/43` events, `0` failures)**.
- `flutter build apk --release --dart-define-from-file=../.env.local`: Built `build\app\outputs\flutter-apk\app-release.apk` (`56.9MB` in `94.3s`), installed on `R5CY60LZV0D` (`Success`), cold-launched `com.example.pasu_mobile/.MainActivity` (`LaunchState: COLD`, `TotalTime: 180`, `PID=13803`), and verified clean UI via device screenshot.

---

## Stage F — Integration Testing, Performance Pass, Web Sync & Release Builds (Completed)

### Implemented Changes
- **Dependency Updates (`package.json` / `package-lock.json`, `pasu_mobile/pubspec.yaml` / `pubspec.lock`):**
  - Ran `npm update` (`0` vulnerabilities) and `flutter pub upgrade` (`13` dependencies updated safely within constraints, including `supabase_flutter 2.18.5`, `postgrest 2.9.2`, `go_router 18.2.1`, `http 1.7.0`, `uuid 4.7.0`).
  - Bumped release version in `pubspec.yaml` to `1.0.1+2` (`versionCode: 2`, `versionName: 1.0.1`).
- **Image Memory & Performance Pass (`lib/components/cattle_image_gallery.dart`, `lib/screens/seller/create_edit_listing_screen.dart`, `lib/screens/messages/conversation_screen.dart`):**
  - Added bounded `cacheWidth` (`1200` on listing gallery pages, `360` on create/edit thumbnail previews, `200` on chat attachment composer previews) and `gaplessPlayback: true` while leaving `CattleListingCard` untouched (`cacheWidth: 800` already active).
- **Stage F End-to-End Integration Tests (`test/stage_f_integration_test.dart`):**
  - Added end-to-end GoRouter + Riverpod flow coverage exercising guest navigation (`Home` -> `Explore` -> `CattleListingDetailScreen` -> back -> `Profile` -> `Saved Cattle`), authenticated `SellerHubScreen` `Hide` (`'Hidden'` tab filtering) + `Remove` confirmation + full cache updates, and `MessagesScreen` -> `ConversationScreen` reply composer, plus zero-backend-leak assertions.
- **Pasu LK Web App Alignment (`D:\The Cattle\src\`):**
  - Added `removeOwnListing`, `extractOwnedListingStoragePath`, and `'inactive'` (`Hidden`) status support with audit-safe fallback and owner `Hide` / `To draft` / `Remove` actions across `src/services/marketplace.ts`, `src/components/dashboard/DashboardPrimitives.tsx`, and `src/components/dashboard/MarketplaceAndListingsViews.tsx`.
  - Added `formatUserError` in `src/lib/utils.ts` and removed remaining user-facing `'Supabase'` mentions across `src/components/dashboard/`, `src/auth.ts`, and `src/services/`.
- **Cattle Seed Resubmission (`rbjzbvzgpolmdmdpjgki`):**
  - Submitted 6 `pending` cattle listings (`Nanda`, `Sudu Menike`, `Kumari`, `Rani`, `Laali`, `Menike`) with 13 linked `cow_images` referencing verified `cattle-images` storage photos under `niknive7@gmail.com` (awaiting admin approval in `/admin/approvals`).

### Verification Results
- Web checks (`D:\The Cattle`): `npm run lint` (`0` errors, `12` pre-existing warnings), `npm run build` (`vite build` succeeded in `943ms`), and `npm run db:check` (`PASS — 0 failure(s)` across 12 migrations and setup idempotency).
- Mobile static & test checks (`D:\The Cattle\pasu_mobile`): `dart format lib test` (`97` files), `flutter analyze` (`No issues found!`), and `flutter test --reporter expanded` (**`45/45` events passed**, `0` failures).
- Release artifacts (`--dart-define-from-file=../.env.local`):
  - `flutter build apk --release`: Built `build\app\outputs\flutter-apk\app-release.apk` (`56.9MB` in `102.3s`).
  - `flutter build appbundle --release`: Built `build\app\outputs\bundle\release\app-release.aab` (`55.6MB` in `12.2s`). *(Note: `android/app/build.gradle.kts` remains configured with debug signing for local testing until a Play Store upload keystore is configured.)*
- Physical device deployment (`SM S938B` / `R5CY60LZV0D`): Installed `app-release.apk` (`Success`) and cold-launched `com.example.pasu_mobile/.MainActivity` (`LaunchState: COLD`, `TotalTime: 210`, `PID=7523`, zero app crashes in `logcat`).
