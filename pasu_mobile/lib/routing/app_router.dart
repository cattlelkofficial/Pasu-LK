import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../models/auth_session_state.dart';
import '../models/chat_models.dart';
import '../providers/auth_provider.dart';
import '../screens/auth/forgot_password_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/auth/reset_password_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/marketplace/explore_screen.dart';
import '../screens/marketplace/listing_detail_screen.dart';
import '../screens/marketplace/search_screen.dart';
import '../screens/messages/conversation_screen.dart';
import '../screens/messages/messages_screen.dart';
import '../screens/notifications/notifications_screen.dart';
import '../screens/onboarding/welcome_screen.dart';
import '../screens/profile/account_settings_screen.dart';
import '../screens/profile/edit_profile_screen.dart';
import '../screens/profile/farming_profile_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/saved/saved_screen.dart';
import '../screens/seller/create_edit_listing_screen.dart';
import '../screens/seller/seller_enquiries_screen.dart';
import '../screens/seller/seller_hub_screen.dart';
import '../theme/pasu_spacing.dart';
import '../widgets/pasu_app_bar.dart';
import '../widgets/pasu_overlays.dart';
import '../widgets/pasu_scaffold_shell.dart';
import '../widgets/pasu_state_views.dart';
import 'app_routes.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'pasuRootNavigator',
);

const Set<String> _protectedPaths = {
  AppRoutes.editProfile,
  AppRoutes.farmingProfile,
  AppRoutes.createListing,
  AppRoutes.sellerEnquiries,
};

bool _isProtectedLocation(String location) =>
    _protectedPaths.contains(location) ||
    location.startsWith('${AppRoutes.sellerDashboard}/edit/') ||
    location.startsWith('${AppRoutes.messages}/');

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshListenable = ref.watch(authRouterListenableProvider);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: AppRoutes.home,
    refreshListenable: refreshListenable,
    redirect: (context, state) {
      final authState = ref.read(authProvider);
      final location = state.uri.path;
      final isAuthCallback =
          location == AppRoutes.authCallback || state.uri.scheme == 'pasu';

      if (authState.status == AuthStatus.passwordRecovery &&
          location != AppRoutes.resetPassword) {
        return AppRoutes.resetPassword;
      }

      if (authState.status == AuthStatus.initializing) {
        if (isAuthCallback) {
          return location == AppRoutes.authCallback
              ? null
              : AppRoutes.authCallback;
        }
        if (_isProtectedLocation(location)) {
          return AppRoutes.home;
        }
        return null;
      }

      if (isAuthCallback) {
        return authState.isPasswordRecovery
            ? AppRoutes.resetPassword
            : (authState.isAuthenticated ? AppRoutes.profile : AppRoutes.login);
      }

      if (_isProtectedLocation(location) && !authState.isAuthenticated) {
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
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.explore,
                name: AppRouteNames.explore,
                builder: (context, state) => const ExploreScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.messages,
                name: AppRouteNames.messages,
                builder: (context, state) => const MessagesScreen(),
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
        path: AppRoutes.saved,
        name: AppRouteNames.saved,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => buildPasuTransitionPage(
          key: state.pageKey,
          child: const SavedScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.browse,
        redirect: (context, state) => AppRoutes.explore,
      ),
      GoRoute(
        path: AppRoutes.search,
        name: AppRouteNames.search,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => buildPasuTransitionPage(
          key: state.pageKey,
          fromBottom: true,
          child: const SearchScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.sellerDashboard,
        name: AppRouteNames.sellerDashboard,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => buildPasuTransitionPage(
          key: state.pageKey,
          child: const SellerHubScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.createListing,
        name: AppRouteNames.createListing,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => buildPasuTransitionPage(
          key: state.pageKey,
          fromBottom: true,
          child: const CreateEditListingScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.editListing,
        name: AppRouteNames.editListing,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => buildPasuTransitionPage(
          key: state.pageKey,
          fromBottom: true,
          child: CreateEditListingScreen(listingId: state.pathParameters['id']),
        ),
      ),
      GoRoute(
        path: AppRoutes.sellerEnquiries,
        name: AppRouteNames.sellerEnquiries,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => buildPasuTransitionPage(
          key: state.pageKey,
          child: const SellerEnquiriesScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.login,
        name: AppRouteNames.login,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => buildPasuTransitionPage(
          key: state.pageKey,
          fromBottom: true,
          child: LoginScreen(
            initialEmail: state.uri.queryParameters['email'],
            noticeMessage: state.uri.queryParameters['notice'],
            redirectTo: state.uri.queryParameters['from'],
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.register,
        name: AppRouteNames.register,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => buildPasuTransitionPage(
          key: state.pageKey,
          child: RegisterScreen(redirectTo: state.uri.queryParameters['from']),
        ),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        name: AppRouteNames.forgotPassword,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => buildPasuTransitionPage(
          key: state.pageKey,
          child: const ForgotPasswordScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.resetPassword,
        name: AppRouteNames.resetPassword,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => buildPasuTransitionPage(
          key: state.pageKey,
          child: const ResetPasswordScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.editProfile,
        name: AppRouteNames.editProfile,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => buildPasuTransitionPage(
          key: state.pageKey,
          child: const EditProfileScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.farmingProfile,
        name: AppRouteNames.farmingProfile,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => buildPasuTransitionPage(
          key: state.pageKey,
          child: const FarmingProfileScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.accountSettings,
        name: AppRouteNames.accountSettings,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => buildPasuTransitionPage(
          key: state.pageKey,
          child: const AccountSettingsScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.authCallback,
        name: AppRouteNames.authCallback,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => buildPasuTransitionPage(
          key: state.pageKey,
          child: const Scaffold(
            body: PasuLoadingView(message: 'Completing authentication...'),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.listingDetail,
        name: AppRouteNames.listingDetail,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => buildPasuTransitionPage(
          key: state.pageKey,
          child: CattleListingDetailScreen(
            listingId: state.pathParameters['id'] ?? '',
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.conversation,
        name: AppRouteNames.conversation,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => buildPasuTransitionPage(
          key: state.pageKey,
          child: ConversationScreen(
            conversationId: state.pathParameters['id'] ?? '',
            initialConversation: state.extra is ChatConversation
                ? state.extra as ChatConversation
                : null,
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.notifications,
        name: AppRouteNames.notifications,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => buildPasuTransitionPage(
          key: state.pageKey,
          child: const NotificationsScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.splash,
        name: AppRouteNames.splash,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => buildPasuTransitionPage(
          key: state.pageKey,
          child: const SplashScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.welcome,
        name: AppRouteNames.welcome,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => buildPasuTransitionPage(
          key: state.pageKey,
          child: const WelcomeScreen(),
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
