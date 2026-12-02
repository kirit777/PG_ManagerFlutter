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
import 'package:pg_manager/features/locations/screens/location_detail_screen.dart';
import 'package:pg_manager/features/locations/screens/location_form_screen.dart';
import 'package:pg_manager/features/locations/screens/locations_list_screen.dart';
import 'package:pg_manager/features/more/screens/module_overview_screen.dart';
import 'package:pg_manager/features/more/screens/more_screen.dart';
import 'package:pg_manager/features/payments/screens/finance_screen.dart';
import 'package:pg_manager/features/rooms/screens/room_detail_screen.dart';
import 'package:pg_manager/features/rooms/screens/room_form_screen.dart';
import 'package:pg_manager/features/rooms/screens/rooms_screen.dart';
import 'package:pg_manager/features/tenants/screens/tenant_detail_screen.dart';
import 'package:pg_manager/features/tenants/screens/tenant_form_screen.dart';
import 'package:pg_manager/features/tenants/screens/tenants_list_screen.dart';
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

      // Remaining Sub-modules under More & Profile
      GoRoute(
        path: AppRoutes.services,
        name: 'services',
        builder: (context, state) => const ModuleOverviewScreen(
          title: 'Services & Complaints',
          phaseLabel: 'Phase 09 Module',
          description:
              'Track plumbing, electrical, AC, cleaning, and maintenance complaints by PG, room, and bed.',
          icon: Icons.build_circle_outlined,
        ),
      ),
      GoRoute(
        path: AppRoutes.employees,
        name: 'employees',
        builder: (context, state) => const ModuleOverviewScreen(
          title: 'Employees',
          phaseLabel: 'Phase 10 Module',
          description:
              'Manage watchmen, cleaners, cooks, managers, attendance, leaves, and monthly salaries.',
          icon: Icons.badge_outlined,
        ),
      ),
      GoRoute(
        path: AppRoutes.reports,
        name: 'reports',
        builder: (context, state) => const ModuleOverviewScreen(
          title: 'Reports & Analytics',
          phaseLabel: 'Phase 12 Module',
          description:
              'View property-wise revenue, expenses, occupancy charts, and export PDF/Excel statements.',
          icon: Icons.bar_chart_rounded,
        ),
      ),
      GoRoute(
        path: AppRoutes.notices,
        name: 'notices',
        builder: (context, state) => const ModuleOverviewScreen(
          title: 'Notices & Announcements',
          phaseLabel: 'Phase 13 Module',
          description:
              'Publish important announcements and rules to specific PG locations or all tenants.',
          icon: Icons.campaign_outlined,
        ),
      ),
      GoRoute(
        path: AppRoutes.visitors,
        name: 'visitors',
        builder: (context, state) => const ModuleOverviewScreen(
          title: 'Visitor Register',
          phaseLabel: 'Phase 13 Module',
          description:
              'Maintain digital visitor entry and exit logs across all PG locations.',
          icon: Icons.how_to_reg_outlined,
        ),
      ),
      GoRoute(
        path: AppRoutes.settings,
        name: 'settings',
        builder: (context, state) => const ModuleOverviewScreen(
          title: 'Settings',
          phaseLabel: 'Phase 13 Module',
          description:
              'Configure English/Hindi localization, billing dates, reminders, and data backup.',
          icon: Icons.settings_outlined,
          showPropertySelector: false,
        ),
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
