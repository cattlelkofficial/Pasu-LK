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

const Set<String> _protectedProfilePaths = {
  AppRoutes.editProfile,
  AppRoutes.farmingProfile,
  AppRoutes.accountSettings,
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

      if (_protectedProfilePaths.contains(location) &&
          !authState.isAuthenticated) {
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
                path: AppRoutes.browse,
                name: AppRouteNames.browse,
                builder: (context, state) => const PlaceholderDestinationScreen(
                  title: 'Browse Cattle',
                  subtitle: 'Verified dairy & livestock listings',
                  phaseLabel: 'Phase 4',
                  icon: Icons.storefront_outlined,
                  plannedCapabilities: [
                    'Search approved listings across all 25 Sri Lankan districts',
                    'Filter by breed, price (LKR), age, gender, and daily milk yield',
                    'View full cattle health, vaccination, and seller verification details',
                    'Bookmark favourite listings synced to public.favourites',
                  ],
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.sell,
                name: AppRouteNames.sell,
                builder: (context, state) =>
                    Consumer(
                      builder: (context, ref, _) {
                        final authState = ref.watch(authProvider);
                        final profile = authState.profile;
                        final needsAuth = !authState.isAuthenticated;
                        final needsFarmingSetup =
                            authState.isAuthenticated &&
                            !(profile?.isSellerReady ?? false);

                        return PlaceholderDestinationScreen(
                          title: 'Seller Workspace',
                          subtitle: 'Create & manage cattle listings',
                          phaseLabel: 'Phase 5',
                          icon: Icons.add_business_outlined,
                          primaryActionLabel: needsAuth
                              ? 'Sign in to prepare seller profile'
                              : needsFarmingSetup
                              ? 'Complete farming profile now'
                              : null,
                          primaryActionRoute: needsAuth
                              ? AppRoutes.login
                              : needsFarmingSetup
                              ? AppRoutes.farmingProfile
                              : null,
                          plannedCapabilities: const [
                            'Verify farming profile completion before listing creation',
                            'Create, edit, and manage draft or pending cattle listings',
                            'Upload cattle photographs to Supabase cattle-images storage',
                            'Track buyer enquiries, offers, and transaction statuses',
                          ],
                        );
                      },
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
                  phaseLabel: 'Phase 6',
                  icon: Icons.chat_bubble_outline_rounded,
                  plannedCapabilities: [
                    'Real-time private buyer-seller conversations via Supabase Realtime',
                    'Read receipts, online presence, and image attachments',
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
        builder: (context, state) => RegisterScreen(
          redirectTo: state.uri.queryParameters['from'],
        ),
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
            title: 'Listing Details',
            subtitle: 'ID: $id',
            phaseLabel: 'Phase 4',
            icon: Icons.pets_outlined,
            showBrandMark: false,
            plannedCapabilities: const [
              'Photo carousel from Supabase cow_images',
              'Breed, age, daily/morning/evening yield, health & vaccination records',
              'Verified seller profile badge, bookmark toggle, enquiry & chat entry',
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
          phaseLabel: 'Phase 6',
          icon: Icons.notifications_none_rounded,
          showBrandMark: false,
          plannedCapabilities: const [
            'Listing approval updates, buyer enquiries, and new messages',
            'AI offline reply summaries awaiting seller review',
            'Mark individual or all notifications as read',
          ],
        ),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      appBar: const PasuAppBar(
        title: 'Page not found',
        showBrandMark: false,
      ),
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
