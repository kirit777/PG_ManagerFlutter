import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/auth/screens/login_screen.dart';
import 'package:pg_manager/features/auth/screens/onboarding_screen.dart';
import 'package:pg_manager/features/auth/screens/otp_verification_screen.dart';
import 'package:pg_manager/features/auth/screens/profile_screen.dart';
import 'package:pg_manager/features/auth/screens/register_screen.dart';
import 'package:pg_manager/features/auth/screens/splash_screen.dart';
import 'package:pg_manager/features/dashboard/screens/home_dashboard_screen.dart';
import 'package:pg_manager/features/employees/screens/employee_detail_screen.dart';
import 'package:pg_manager/features/employees/screens/employee_form_screen.dart';
import 'package:pg_manager/features/employees/screens/employees_list_screen.dart';
import 'package:pg_manager/features/expenses/screens/expense_form_screen.dart';
import 'package:pg_manager/features/locations/screens/location_detail_screen.dart';
import 'package:pg_manager/features/locations/screens/location_form_screen.dart';
import 'package:pg_manager/features/locations/screens/locations_list_screen.dart';
import 'package:pg_manager/features/more/screens/more_screen.dart';
import 'package:pg_manager/features/notices/screens/notices_screen.dart';
import 'package:pg_manager/features/notifications/screens/notifications_screen.dart';
import 'package:pg_manager/features/payments/screens/finance_screen.dart';
import 'package:pg_manager/features/reports/screens/reports_screen.dart';
import 'package:pg_manager/features/rooms/screens/room_detail_screen.dart';
import 'package:pg_manager/features/rooms/screens/room_form_screen.dart';
import 'package:pg_manager/features/rooms/screens/rooms_screen.dart';
import 'package:pg_manager/features/services/screens/service_detail_screen.dart';
import 'package:pg_manager/features/services/screens/service_form_screen.dart';
import 'package:pg_manager/features/services/screens/services_list_screen.dart';
import 'package:pg_manager/features/settings/screens/settings_screen.dart';
import 'package:pg_manager/features/tenants/screens/tenant_detail_screen.dart';
import 'package:pg_manager/features/tenants/screens/tenant_form_screen.dart';
import 'package:pg_manager/features/tenants/screens/tenants_list_screen.dart';
import 'package:pg_manager/features/visitors/screens/visitors_screen.dart';
import 'package:pg_manager/presentation/routes/app_routes.dart';
import 'package:pg_manager/presentation/widgets/main_shell_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier(ref);
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    debugLogDiagnostics: false,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final location = state.matchedLocation;
      if (location == AppRoutes.splash) return null;

      final authAsync = ref.read(authControllerProvider);
      if (authAsync.isLoading) return null;

      final onboardingCompleted = ref.read(onboardingCompletedProvider);
      final user = authAsync.valueOrNull;
      final pendingOtp = ref.read(pendingOtpSessionProvider);

      final isPublicAuthRoute = location == AppRoutes.login ||
          location == AppRoutes.register ||
          location == AppRoutes.verifyOtp;

      if (!onboardingCompleted && location != AppRoutes.onboarding) {
        return AppRoutes.onboarding;
      }

      if (onboardingCompleted && location == AppRoutes.onboarding) {
        return user == null ? AppRoutes.login : AppRoutes.home;
      }

      if (user == null) {
        if (location == AppRoutes.verifyOtp && pendingOtp == null) {
          return AppRoutes.login;
        }
        if (isPublicAuthRoute || location == AppRoutes.onboarding) {
          return null;
        }
        return AppRoutes.login;
      }

      if (isPublicAuthRoute) {
        return AppRoutes.home;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        name: 'splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        name: 'onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        name: 'register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutes.verifyOtp,
        name: 'verify-otp',
        builder: (context, state) => const OtpVerificationScreen(),
      ),

      // 5 Primary Bottom Navigation Tabs
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainShellScreen(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                name: 'home',
                builder: (context, state) => const HomeDashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.rooms,
                name: 'rooms',
                builder: (context, state) => const RoomsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.tenants,
                name: 'tenants',
                builder: (context, state) => const TenantsListScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.finance,
                name: 'finance',
                builder: (context, state) => const FinanceScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.more,
                name: 'more',
                builder: (context, state) => const MoreScreen(),
              ),
            ],
          ),
        ],
      ),

      // Notifications Route (Phase 14)
      GoRoute(
        path: AppRoutes.notifications,
        name: 'notifications',
        builder: (context, state) => const NotificationsScreen(),
      ),

      // Expenses Routes (Phase 11)
      GoRoute(
        path: AppRoutes.addExpense,
        name: 'add-expense',
        builder: (context, state) => const ExpenseFormScreen(),
      ),
      GoRoute(
        path: AppRoutes.editExpense,
        name: 'edit-expense',
        builder: (context, state) => ExpenseFormScreen(
          expenseId: state.pathParameters['id'],
        ),
      ),

      // Rooms & Beds Routes (Phase 06)
      GoRoute(
        path: AppRoutes.addRoom,
        name: 'add-room',
        builder: (context, state) => const RoomFormScreen(),
      ),
      GoRoute(
        path: AppRoutes.roomDetail,
        name: 'room-detail',
        builder: (context, state) => RoomDetailScreen(
          roomId: state.pathParameters['id'] ?? '',
        ),
      ),
      GoRoute(
        path: AppRoutes.editRoom,
        name: 'edit-room',
        builder: (context, state) => RoomFormScreen(
          roomId: state.pathParameters['id'],
        ),
      ),

      // Tenants Routes (Phase 07)
      GoRoute(
        path: AppRoutes.addTenant,
        name: 'add-tenant',
        builder: (context, state) => const TenantFormScreen(),
      ),
      GoRoute(
        path: AppRoutes.tenantDetail,
        name: 'tenant-detail',
        builder: (context, state) => TenantDetailScreen(
          tenantId: state.pathParameters['id'] ?? '',
        ),
      ),
      GoRoute(
        path: AppRoutes.editTenant,
        name: 'edit-tenant',
        builder: (context, state) => TenantFormScreen(
          tenantId: state.pathParameters['id'],
        ),
      ),

      // PG Locations Routes (Phase 05)
      GoRoute(
        path: AppRoutes.locations,
        name: 'locations',
        builder: (context, state) => const LocationsListScreen(),
      ),
      GoRoute(
        path: AppRoutes.addLocation,
        name: 'add-location',
        builder: (context, state) => const LocationFormScreen(),
      ),
      GoRoute(
        path: AppRoutes.locationDetail,
        name: 'location-detail',
        builder: (context, state) => LocationDetailScreen(
          propertyId: state.pathParameters['id'] ?? '',
        ),
      ),
      GoRoute(
        path: AppRoutes.editLocation,
        name: 'edit-location',
        builder: (context, state) => LocationFormScreen(
          propertyId: state.pathParameters['id'],
        ),
      ),

      // Services & Complaints Routes (Phase 09)
      GoRoute(
        path: AppRoutes.services,
        name: 'services',
        builder: (context, state) => const ServicesListScreen(),
      ),
      GoRoute(
        path: AppRoutes.addService,
        name: 'add-service',
        builder: (context, state) => const ServiceFormScreen(),
      ),
      GoRoute(
        path: AppRoutes.serviceDetail,
        name: 'service-detail',
        builder: (context, state) => ServiceDetailScreen(
          complaintId: state.pathParameters['id'] ?? '',
        ),
      ),
      GoRoute(
        path: AppRoutes.editService,
        name: 'edit-service',
        builder: (context, state) => ServiceFormScreen(
          complaintId: state.pathParameters['id'],
        ),
      ),

      // Employees Routes (Phase 10)
      GoRoute(
        path: AppRoutes.employees,
        name: 'employees',
        builder: (context, state) => const EmployeesListScreen(),
      ),
      GoRoute(
        path: AppRoutes.addEmployee,
        name: 'add-employee',
        builder: (context, state) => const EmployeeFormScreen(),
      ),
      GoRoute(
        path: AppRoutes.employeeDetail,
        name: 'employee-detail',
        builder: (context, state) => EmployeeDetailScreen(
          employeeId: state.pathParameters['id'] ?? '',
        ),
      ),
      GoRoute(
        path: AppRoutes.editEmployee,
        name: 'edit-employee',
        builder: (context, state) => EmployeeFormScreen(
          employeeId: state.pathParameters['id'],
        ),
      ),

      // Reports, Notices, Visitors, Settings & Profile (Phases 12-13)
      GoRoute(
        path: AppRoutes.reports,
        name: 'reports',
        builder: (context, state) => const ReportsScreen(),
      ),
      GoRoute(
        path: AppRoutes.notices,
        name: 'notices',
        builder: (context, state) => const NoticesScreen(),
      ),
      GoRoute(
        path: AppRoutes.visitors,
        name: 'visitors',
        builder: (context, state) => const VisitorsScreen(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        name: 'settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.profile,
        name: 'profile',
        builder: (context, state) => const ProfileScreen(),
      ),
    ],
  );
});

class _RouterRefreshNotifier extends ChangeNotifier {
  _RouterRefreshNotifier(Ref ref) {
    ref.listen(authControllerProvider, (_, __) => notifyListeners());
    ref.listen(onboardingCompletedProvider, (_, __) => notifyListeners());
    ref.listen(pendingOtpSessionProvider, (_, __) => notifyListeners());
  }
}
