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
- [ ] **Stage C — Home dashboard, Explore livestock, Search/Filters & Saved listings**
- [ ] **Stage D — Cattle listing details, Create listing, Seller management & Enquiries**
- [ ] **Stage E — Splash/Welcome onboarding, Login/Register polish, Messaging, Notifications & Profile redesign**
- [ ] **Stage F — Integration testing, performance pass & release APK/AAB**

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
- Confirm readiness to begin **Stage C** (Splash/Welcome onboarding or live Home dashboard + Explore Livestock + Search/Filters + Saved Listings backed by Supabase).
