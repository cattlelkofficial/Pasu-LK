import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../models/auth_session_state.dart';
import '../providers/auth_provider.dart';
import '../screens/auth/forgot_password_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/auth/reset_password_screen.dart';
import '../screens/foundation_home_screen.dart';
import '../screens/placeholder_destination_screen.dart';
import '../screens/profile/account_settings_screen.dart';
import '../screens/profile/edit_profile_screen.dart';
import '../screens/profile/farming_profile_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../theme/pasu_spacing.dart';
import '../widgets/pasu_app_bar.dart';
import '../widgets/pasu_scaffold_shell.dart';
import '../widgets/pasu_state_views.dart';
import 'app_routes.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'pasuRootNavigator',
);

const Set<String> _protectedPaths = {
  AppRoutes.editProfile,
  AppRoutes.farmingProfile,
  AppRoutes.accountSettings,
  AppRoutes.createListing,
  AppRoutes.sellerEnquiries,
};

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshListenable = ref.watch(authRouterListenableProvider);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: AppRoutes.home,
    refreshListenable: refreshListenable,
    redirect: (context, state) {
      final authState = ref.read(authProvider);
      final location = state.uri.path;

      if (authState.status == AuthStatus.passwordRecovery &&
          location != AppRoutes.resetPassword) {
        return AppRoutes.resetPassword;
      }

      if (location == AppRoutes.authCallback || state.uri.scheme == 'pasu') {
        return authState.isPasswordRecovery
            ? AppRoutes.resetPassword
            : (authState.isAuthenticated ? AppRoutes.profile : AppRoutes.login);
      }

      if (authState.status == AuthStatus.initializing) {
        return null;
      }

      if (_protectedPaths.contains(location) && !authState.isAuthenticated) {
        return Uri(
          path: AppRoutes.login,
          queryParameters: {'from': location},
        ).toString();
      }

      if ((location == AppRoutes.login || location == AppRoutes.register) &&
          authState.status == AuthStatus.authenticated) {
        final from = state.uri.queryParameters['from'];
        if (from != null && from.startsWith('/') && !from.startsWith('/auth')) {
          return from;
        }
        return AppRoutes.profile;
      }

      return null;
    },
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return PasuScaffoldShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                name: AppRouteNames.home,
                builder: (context, state) => const FoundationHomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.explore,
                name: AppRouteNames.explore,
                builder: (context, state) => const PlaceholderDestinationScreen(
                  title: 'Explore Livestock',
                  subtitle: 'Verified dairy & breeding cattle',
                  phaseLabel: 'Stage C',
                  icon: Icons.explore_outlined,
                  plannedCapabilities: [
                    'Browse approved listings from all 25 Sri Lankan districts',
                    'Filter by breed, price (LKR), age, gender, and daily milk yield',
                    'Sort by newest arrivals, yield potential, and price range',
                    'Inspect health, vaccination, and vet verification records',
                  ],
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.saved,
                name: AppRouteNames.saved,
                builder: (context, state) => const PlaceholderDestinationScreen(
                  title: 'Saved Cattle',
                  subtitle: 'Shortlisted livestock listings',
                  phaseLabel: 'Stage C',
                  icon: Icons.bookmark_border_rounded,
                  plannedCapabilities: [
                    'Bookmark dairy and breeding cattle synced to public.favourites',
                    'Compare milk yield, location, and asking LKR across saved herd picks',
                    'Jump straight to listing details or seller chat',
                  ],
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.messages,
                name: AppRouteNames.messages,
                builder: (context, state) => const PlaceholderDestinationScreen(
                  title: 'Messages',
                  subtitle: 'Buyer & seller conversations',
                  phaseLabel: 'Stage E',
                  icon: Icons.chat_bubble_outline_rounded,
                  plannedCapabilities: [
                    'Real-time private buyer-seller conversations via Supabase Realtime',
                    'Read receipts, online presence, and attachment sharing',
                    'In-app message notifications and conversation moderation',
                    'Configurable AI-assisted automatic replies when offline',
                  ],
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                name: AppRouteNames.profile,
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.browse,
        redirect: (context, state) => AppRoutes.explore,
      ),
      GoRoute(
        path: AppRoutes.search,
        name: AppRouteNames.search,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const PlaceholderDestinationScreen(
          title: 'Search & Filters',
          subtitle: 'Find cattle across Sri Lanka',
          phaseLabel: 'Stage C',
          icon: Icons.search_rounded,
          showBrandMark: false,
          plannedCapabilities: [
            'Keyword search and recent local search history',
            '25-district picker, cattle breed chips, gender, and age range',
            'LKR budget ceiling and minimum daily milk yield filtering',
          ],
        ),
      ),
      GoRoute(
        path: AppRoutes.sellerDashboard,
        name: AppRouteNames.sellerDashboard,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => Consumer(
          builder: (context, ref, _) {
            final authState = ref.watch(authProvider);
            final profile = authState.profile;
            final needsAuth = !authState.isAuthenticated;
            final needsFarmingSetup =
                authState.isAuthenticated && !(profile?.isSellerReady ?? false);

            return PlaceholderDestinationScreen(
              title: 'Seller Hub',
              subtitle: 'Manage listings, enquiries & sales',
              phaseLabel: 'Stage D',
              icon: Icons.storefront_outlined,
              showBrandMark: false,
              primaryActionLabel: needsAuth
                  ? 'Sign in to continue'
                  : needsFarmingSetup
                  ? 'Complete farming profile'
                  : null,
              primaryActionRoute: needsAuth
                  ? AppRoutes.login
                  : needsFarmingSetup
                  ? AppRoutes.farmingProfile
                  : null,
              plannedCapabilities: const [
                'Review active, pending approval, draft, and rejected listings',
                'Create new cattle listings with Supabase cattle-images uploads',
                'Respond to buyer enquiries and track transaction offers',
              ],
            );
          },
        ),
      ),
      GoRoute(
        path: AppRoutes.createListing,
        name: AppRouteNames.createListing,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const PlaceholderDestinationScreen(
          title: 'Create Cattle Listing',
          subtitle: 'Publish livestock for buyers',
          phaseLabel: 'Stage D',
          icon: Icons.add_a_photo_outlined,
          showBrandMark: false,
          plannedCapabilities: [
            'Upload multi-angle cattle photographs to Supabase cattle-images',
            'Record breed, gender, age, daily milk yield, and LKR asking price',
            'Specify vaccination, health condition, and veterinary inspection info',
          ],
        ),
      ),
      GoRoute(
        path: AppRoutes.sellerEnquiries,
        name: AppRouteNames.sellerEnquiries,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const PlaceholderDestinationScreen(
          title: 'Enquiries',
          subtitle: 'Buyer questions & farm visit requests',
          phaseLabel: 'Stage D',
          icon: Icons.question_answer_outlined,
          showBrandMark: false,
          plannedCapabilities: [
            'View open, replied, and closed enquiries from public.enquiries',
            'Open linked conversation threads or mark enquiries resolved',
          ],
        ),
      ),
      GoRoute(
        path: AppRoutes.login,
        name: AppRouteNames.login,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => LoginScreen(
          initialEmail: state.uri.queryParameters['email'],
          noticeMessage: state.uri.queryParameters['notice'],
          redirectTo: state.uri.queryParameters['from'],
        ),
      ),
      GoRoute(
        path: AppRoutes.register,
        name: AppRouteNames.register,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) =>
            RegisterScreen(redirectTo: state.uri.queryParameters['from']),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        name: AppRouteNames.forgotPassword,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.resetPassword,
        name: AppRouteNames.resetPassword,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const ResetPasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.editProfile,
        name: AppRouteNames.editProfile,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const EditProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.farmingProfile,
        name: AppRouteNames.farmingProfile,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const FarmingProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.accountSettings,
        name: AppRouteNames.accountSettings,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const AccountSettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.authCallback,
        name: AppRouteNames.authCallback,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const Scaffold(
          body: PasuLoadingView(message: 'Completing authentication...'),
        ),
      ),
      GoRoute(
        path: AppRoutes.listingDetail,
        name: AppRouteNames.listingDetail,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? 'unknown';
          return PlaceholderDestinationScreen(
            title: 'Cattle Listing',
            subtitle: 'ID: $id',
            phaseLabel: 'Stage D',
            icon: Icons.pets_outlined,
            showBrandMark: false,
            plannedCapabilities: const [
              'Photo carousel with fullscreen inspection from cow_images',
              'Breed, age, AM/PM & daily yield, health & vaccination records',
              'Verified seller profile, bookmark sync, enquiry & direct chat CTA',
            ],
          );
        },
      ),
      GoRoute(
        path: AppRoutes.notifications,
        name: AppRouteNames.notifications,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const PlaceholderDestinationScreen(
          title: 'Notifications',
          subtitle: 'Marketplace alerts & messages',
          phaseLabel: 'Stage E',
          icon: Icons.notifications_none_rounded,
          showBrandMark: false,
          plannedCapabilities: [
            'Listing approval updates, buyer enquiries, and new messages',
            'AI offline reply summaries awaiting seller review',
            'Mark individual or all notifications as read',
          ],
        ),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      appBar: const PasuAppBar(title: 'Page not found', showBrandMark: false),
      body: Padding(
        padding: PasuSpacing.screenPadding,
        child: PasuErrorView(
          title: 'Route unavailable',
          message:
              'Could not find route "${state.uri}". Return to the Pasu home screen.',
          retryLabel: 'Go to Home',
          onRetry: () => context.go(AppRoutes.home),
        ),
      ),
    ),
  );
});
