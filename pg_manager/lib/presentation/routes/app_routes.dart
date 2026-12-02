abstract final class AppRoutes {
  // Bootstrap & Auth
  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String register = '/register';
  static const String verifyOtp = '/verify-otp';

  // Primary 5 Bottom Navigation Tabs
  static const String home = '/home';
  static const String rooms = '/rooms';
  static const String tenants = '/tenants';
  static const String finance = '/finance';
  static const String more = '/more';

  // Rooms & Beds Module
  static const String addRoom = '/rooms/add';
  static const String roomDetail = '/rooms/:id';
  static const String editRoom = '/rooms/:id/edit';

  static String roomDetailPath(String id) => '/rooms/$id';
  static String editRoomPath(String id) => '/rooms/$id/edit';

  // Tenants Module
  static const String addTenant = '/tenants/add';
  static const String tenantDetail = '/tenants/:id';
  static const String editTenant = '/tenants/:id/edit';

  static String tenantDetailPath(String id) => '/tenants/$id';
  static String editTenantPath(String id) => '/tenants/$id/edit';

  // PG Locations Module
  static const String locations = '/more/locations';
  static const String addLocation = '/more/locations/add';
  static const String locationDetail = '/more/locations/:id';
  static const String editLocation = '/more/locations/:id/edit';

  static String locationDetailPath(String id) => '/more/locations/$id';
  static String editLocationPath(String id) => '/more/locations/$id/edit';

  // Other Feature Modules under More & Deep Links
  static const String services = '/more/services';
  static const String employees = '/more/employees';
  static const String reports = '/more/reports';
  static const String notices = '/more/notices';
  static const String visitors = '/more/visitors';
  static const String settings = '/more/settings';
  static const String profile = '/more/profile';
}
