enum UserRole {
  owner('owner', 'Owner'),
  manager('manager', 'Manager'),
  accountant('accountant', 'Accountant'),
  staff('staff', 'Staff');

  const UserRole(this.value, this.label);

  final String value;
  final String label;

  static UserRole fromValue(String? raw) {
    return UserRole.values.firstWhere(
      (role) => role.value == raw?.toLowerCase().trim(),
      orElse: () => UserRole.staff,
    );
  }
}

enum AppPermission {
  manageBusinessSettings,
  manageStaffRoles,
  manageLocations,
  deleteRecords,
  manageRoomsAndBeds,
  manageTenants,
  viewSensitiveDocuments,
  collectRentAndPayments,
  manageExpenses,
  manageEmployeesAndSalaries,
  viewFinancialReports,
  exportReports,
  manageComplaints,
  manageNoticesAndVisitors,
}

abstract final class RolePermissions {
  static const Map<UserRole, Set<AppPermission>> _matrix = {
    UserRole.owner: {
      AppPermission.manageBusinessSettings,
      AppPermission.manageStaffRoles,
      AppPermission.manageLocations,
      AppPermission.deleteRecords,
      AppPermission.manageRoomsAndBeds,
      AppPermission.manageTenants,
      AppPermission.viewSensitiveDocuments,
      AppPermission.collectRentAndPayments,
      AppPermission.manageExpenses,
      AppPermission.manageEmployeesAndSalaries,
      AppPermission.viewFinancialReports,
      AppPermission.exportReports,
      AppPermission.manageComplaints,
      AppPermission.manageNoticesAndVisitors,
    },
    UserRole.manager: {
      AppPermission.manageRoomsAndBeds,
      AppPermission.manageTenants,
      AppPermission.viewSensitiveDocuments,
      AppPermission.collectRentAndPayments,
      AppPermission.manageExpenses,
      AppPermission.manageEmployeesAndSalaries,
      AppPermission.manageComplaints,
      AppPermission.manageNoticesAndVisitors,
    },
    UserRole.accountant: {
      AppPermission.collectRentAndPayments,
      AppPermission.manageExpenses,
      AppPermission.manageEmployeesAndSalaries,
      AppPermission.viewFinancialReports,
      AppPermission.exportReports,
    },
    UserRole.staff: {
      AppPermission.manageComplaints,
      AppPermission.manageNoticesAndVisitors,
    },
  };

  static bool hasPermission(UserRole role, AppPermission permission) {
    return _matrix[role]?.contains(permission) ?? false;
  }

  static Set<AppPermission> permissionsFor(UserRole role) {
    return Set.unmodifiable(_matrix[role] ?? const <AppPermission>{});
  }
}