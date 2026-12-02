import 'package:flutter_test/flutter_test.dart';
import 'package:pg_manager/core/constants/role_permissions.dart';
import 'package:pg_manager/core/errors/failure.dart';
import 'package:pg_manager/core/utils/result.dart';

void main() {
  group('RolePermissions RBAC Matrix', () {
    test('Owner has full administrative and financial permissions', () {
      for (final permission in AppPermission.values) {
        expect(
          RolePermissions.hasPermission(UserRole.owner, permission),
          isTrue,
        );
      }
    });

    test('Manager cannot manage business settings, staff roles, or delete records', () {
      expect(
        RolePermissions.hasPermission(
          UserRole.manager,
          AppPermission.manageBusinessSettings,
        ),
        isFalse,
      );
      expect(
        RolePermissions.hasPermission(
          UserRole.manager,
          AppPermission.manageStaffRoles,
        ),
        isFalse,
      );
      expect(
        RolePermissions.hasPermission(
          UserRole.manager,
          AppPermission.deleteRecords,
        ),
        isFalse,
      );
      expect(
        RolePermissions.hasPermission(
          UserRole.manager,
          AppPermission.manageTenants,
        ),
        isTrue,
      );
    });

    test('Accountant has financial access without tenant or room mutation access', () {
      expect(
        RolePermissions.hasPermission(
          UserRole.accountant,
          AppPermission.viewFinancialReports,
        ),
        isTrue,
      );
      expect(
        RolePermissions.hasPermission(
          UserRole.accountant,
          AppPermission.manageRoomsAndBeds,
        ),
        isFalse,
      );
    });

    test('Staff only has operational complaint and visitor/notice permissions', () {
      expect(
        RolePermissions.hasPermission(
          UserRole.staff,
          AppPermission.manageComplaints,
        ),
        isTrue,
      );
      expect(
        RolePermissions.hasPermission(
          UserRole.staff,
          AppPermission.viewSensitiveDocuments,
        ),
        isFalse,
      );
      expect(
        RolePermissions.hasPermission(
          UserRole.staff,
          AppPermission.collectRentAndPayments,
        ),
        isFalse,
      );
    });
  });

  group('Result<T> Monad', () {
    test('Success holds data and evaluates success branch', () {
      const Result<int> result = Success(42);
      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull, 42);
      expect(
        result.when(success: (v) => v * 2, failure: (_) => -1),
        84,
      );
    });

    test('Err holds failure and evaluates failure branch', () {
      const Result<int> result = Err(PermissionFailure());
      expect(result.isFailure, isTrue);
      expect(result.failureOrNull, isA<PermissionFailure>());
      expect(
        result.when(success: (_) => 'ok', failure: (f) => f.code),
        'permission-denied',
      );
    });
  });
}