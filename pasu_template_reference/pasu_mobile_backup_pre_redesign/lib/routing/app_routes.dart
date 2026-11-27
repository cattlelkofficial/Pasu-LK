/// Strongly-typed route paths and route names for Pasu Mobile.
class AppRoutes {
  const AppRoutes._();

  // Primary shell tab branches
  static const String home = '/home';
  static const String browse = '/browse';
  static const String sell = '/sell';
  static const String messages = '/messages';
  static const String profile = '/profile';

  // Authentication flows
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String forgotPassword = '/auth/forgot-password';
  static const String resetPassword = '/auth/reset-password';
  static const String authCallback = '/auth-callback';

  // Profile management flows
  static const String editProfile = '/profile/edit';
  static const String farmingProfile = '/profile/farming';
  static const String accountSettings = '/profile/settings';

  // Marketplace & communication flows
  static const String listingDetail = '/cattle/:id';
  static const String notifications = '/notifications';

  static String listingDetailPath(String id) => '/cattle/$id';
}

class AppRouteNames {
  const AppRouteNames._();

  static const String home = 'home';
  static const String browse = 'browse';
  static const String sell = 'sell';
  static const String messages = 'messages';
  static const String profile = 'profile';

  static const String login = 'login';
  static const String register = 'register';
  static const String forgotPassword = 'forgotPassword';
  static const String resetPassword = 'resetPassword';
  static const String authCallback = 'authCallback';

  static const String editProfile = 'editProfile';
  static const String farmingProfile = 'farmingProfile';
  static const String accountSettings = 'accountSettings';

  static const String listingDetail = 'listingDetail';
  static const String notifications = 'notifications';
}
