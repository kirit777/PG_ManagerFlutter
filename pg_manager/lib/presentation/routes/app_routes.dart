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

  // Notifications
  static const String notifications = '/notifications';

  // Finance / Expenses Module
  static const String addExpense = '/finance/expenses/add';
  static const String editExpense = '/finance/expenses/:id/edit';

  static String editExpensePath(String id) => '/finance/expenses/$id/edit';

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

  // Services & Complaints Module
  static const String services = '/more/services';
  static const String addService = '/more/services/add';
  static const String serviceDetail = '/more/services/:id';
  static const String editService = '/more/services/:id/edit';

  static String serviceDetailPath(String id) => '/more/services/$id';
  static String editServicePath(String id) => '/more/services/$id/edit';

  // Employees Module
  static const String employees = '/more/employees';
  static const String addEmployee = '/more/employees/add';
  static const String employeeDetail = '/more/employees/:id';
  static const String editEmployee = '/more/employees/:id/edit';

  static String employeeDetailPath(String id) => '/more/employees/$id';
  static String editEmployeePath(String id) => '/more/employees/$id/edit';

  // Other Feature Modules under More & Deep Links
  static const String reports = '/more/reports';
  static const String notices = '/more/notices';
  static const String visitors = '/more/visitors';
  static const String settings = '/more/settings';
  static const String profile = '/more/profile';
}
