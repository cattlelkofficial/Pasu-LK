/// Strongly-typed route paths and route names for Pasu Mobile.
class AppRoutes {
  const AppRoutes._();

  // Primary 5-item bottom shell branches
  static const String home = '/home';
  static const String explore = '/explore';
  static const String saved = '/saved';
  static const String messages = '/messages';
  static const String profile = '/profile';

  // Legacy alias retained for deep links to the marketplace explore tab
  static const String browse = '/browse';

  // Entry & discovery routes
  static const String splash = '/splash';
  static const String welcome = '/welcome';
  static const String search = '/search';

  // Seller dashboard & management flows
  static const String sellerDashboard = '/seller';
  static const String createListing = '/seller/create';
  static const String editListing = '/seller/edit/:id';
  static const String sellerEnquiries = '/seller/enquiries';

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

  // Detail & communication flows
  static const String listingDetail = '/cattle/:id';
  static const String conversation = '/messages/:id';
  static const String notifications = '/notifications';

  static String listingDetailPath(String id) => '/cattle/$id';
  static String editListingPath(String id) => '/seller/edit/$id';
  static String conversationPath(String id) => '/messages/$id';
}

class AppRouteNames {
  const AppRouteNames._();

  static const String splash = 'splash';
  static const String welcome = 'welcome';

  static const String home = 'home';
  static const String explore = 'explore';
  static const String saved = 'saved';
  static const String messages = 'messages';
  static const String profile = 'profile';

  static const String search = 'search';
  static const String sellerDashboard = 'sellerDashboard';
  static const String createListing = 'createListing';
  static const String editListing = 'editListing';
  static const String sellerEnquiries = 'sellerEnquiries';

  static const String login = 'login';
  static const String register = 'register';
  static const String forgotPassword = 'forgotPassword';
  static const String resetPassword = 'resetPassword';
  static const String authCallback = 'authCallback';

  static const String editProfile = 'editProfile';
  static const String farmingProfile = 'farmingProfile';
  static const String accountSettings = 'accountSettings';

  static const String listingDetail = 'listingDetail';
  static const String conversation = 'conversation';
  static const String notifications = 'notifications';
}
