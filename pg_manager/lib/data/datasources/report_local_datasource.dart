import 'dart:convert';
import 'package:intl/intl.dart';
import 'package:pg_manager/core/constants/storage_keys.dart';
import 'package:pg_manager/core/services/hive_cache_service.dart';
import 'package:pg_manager/data/models/pg_complaint_model.dart';
import 'package:pg_manager/data/models/pg_employee_model.dart';
import 'package:pg_manager/data/models/pg_expense_model.dart';
import 'package:pg_manager/data/models/pg_property_model.dart';
import 'package:pg_manager/data/models/pg_tenant_model.dart';
import 'package:pg_manager/data/models/rent_record_model.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/pg_expense.dart';
import 'package:pg_manager/domain/entities/pg_tenant.dart';
import 'package:pg_manager/domain/entities/report_analytics.dart';

typedef JsonMap = Map<String, dynamic>;

class ReportLocalDataSource {
  ReportLocalDataSource(this._cacheService);

  final HiveCacheService _cacheService;

  static String _propertiesKey(String businessId) => 'properties_$businessId';
  static String _bedsKey(String businessId) => 'beds_$businessId';
  static String _tenantsKey(String businessId) => 'tenants_$businessId';
  static String _rentKey(String businessId) => 'rent_records_$businessId';
  static String _expensesKey(String businessId) => 'expenses_$businessId';
  static String _salariesKey(String businessId) => 'salaries_$businessId';
  static String _complaintsKey(String businessId) => 'complaints_$businessId';

  Future<ReportAnalyticsSummary> buildAnalyticsSummary({
    required AppUser user,
    required ReportPeriod period,
    String? propertyId,
  }) async {
    await _cacheService.initialize();
    final propBox = _cacheService.box(StorageKeys.propertiesBox);
    final dashBox = _cacheService.box(StorageKeys.dashboardBox);

    final allProperties =
        _readMapList(propBox.get(_propertiesKey(user.businessId)))
            .map((m) => PgPropertyModel.fromMap(m))
            .where((p) => !p.isArchived && user.canAccessProperty(p.id))
            .toList()
          ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    final targetProperties = (propertyId != null && propertyId.isNotEmpty)
        ? allProperties.where((p) => p.id == propertyId).toList()
        : allProperties;

    if (targetProperties.isEmpty) {
      return ReportAnalyticsSummary.empty(period: period);
    }

    final targetIds = targetProperties.map((p) => p.id).toSet();
    final now = DateTime.now();

    final allowedMonthKeys = _buildMonthKeysWindow(now, period);
    final chartMonthKeys = _buildChartMonths(now, period);

    final beds = _readMapList(dashBox.get(_bedsKey(user.businessId)))
        .where((b) => targetIds.contains(b['propertyId']?.toString()))
        .toList();

    final tenants = _readMapList(dashBox.get(_tenantsKey(user.businessId)))
        .map((m) => PgTenantModel.fromMap(m))
        .where((t) => targetIds.contains(t.propertyId))
        .toList();

    final rents = _readMapList(dashBox.get(_rentKey(user.businessId)))
        .map((m) => RentRecordModel.fromMap(m))
        .where((r) => targetIds.contains(r.propertyId))
        .toList();

    final expenses = _readMapList(dashBox.get(_expensesKey(user.businessId)))
        .map((m) => PgExpenseModel.fromMap(m))
        .where((e) => !e.isArchived && targetIds.contains(e.propertyId))
        .toList();

    final salaries = _readMapList(dashBox.get(_salariesKey(user.businessId)))
        .map((m) => SalaryRecordModel.fromMap(m))
        .where((s) => s.isPaid && targetIds.contains(s.propertyId))
        .toList();

    final complaints =
        _readMapList(dashBox.get(_complaintsKey(user.businessId)))
            .map((m) => PgComplaintModel.fromMap(m))
            .where((c) => targetIds.contains(c.propertyId))
            .toList();

    bool inPeriod(String monthKey) {
      if (period == ReportPeriod.allTime) return true;
      return allowedMonthKeys.contains(monthKey);
    }

    final periodRents = rents.where((r) => inPeriod(r.billingMonth)).toList();
    final periodExpenses =
        expenses.where((e) => inPeriod(e.monthKey)).toList();
    final periodSalaries =
        salaries.where((s) => inPeriod(s.salaryMonth)).toList();

    final totalRevenue =
        periodRents.fold<double>(0, (sum, r) => sum + r.paidAmount);
    final totalPending =
        periodRents.fold<double>(0, (sum, r) => sum + r.dueAmount);
    final totalExpenses =
        periodExpenses.fold<double>(0, (sum, e) => sum + e.amount);
    final totalPayroll =
        periodSalaries.fold<double>(0, (sum, s) => sum + s.paidAmount);

    final expenseByCategory = <ExpenseCategory, double>{};
    for (final exp in periodExpenses) {
      expenseByCategory[exp.category] =
          (expenseByCategory[exp.category] ?? 0) + exp.amount;
    }

    final totalBeds = beds.length;
    final occupiedBeds =
        beds.where((b) => b['status']?.toString() == 'occupied').length;
    final availableBeds =
        beds.where((b) => b['status']?.toString() == 'available').length;
    final otherBeds =
        (totalBeds - occupiedBeds - availableBeds).clamp(0, totalBeds);

    final activeTenants =
        tenants.where((t) => t.status == TenantStatus.active).length;
    final openComplaints =
        complaints.where((c) => c.status.isActiveTicket).length;
    final resolvedComplaints =
        complaints.where((c) => !c.status.isActiveTicket).length;

    final shortFormatter = DateFormat('MMM');
    final monthlyTrend = chartMonthKeys.map((mKey) {
      final parts = mKey.split('-');
      final y = int.tryParse(parts.first) ?? now.year;
      final m = parts.length > 1 ? (int.tryParse(parts[1]) ?? now.month) : now.month;
      final rev = rents
          .where((r) => r.billingMonth == mKey)
          .fold<double>(0, (s, r) => s + r.paidAmount);
      final exp = expenses
          .where((e) => e.monthKey == mKey)
          .fold<double>(0, (s, e) => s + e.amount);
      final pay = salaries
          .where((s) => s.salaryMonth == mKey)
          .fold<double>(0, (s, rec) => s + rec.paidAmount);

      return MonthlyFinancialPoint(
        monthKey: mKey,
        shortLabel: shortFormatter.format(DateTime(y, m, 1)),
        revenue: rev,
        expenses: exp,
        payroll: pay,
      );
    }).toList();

    final propertyBreakdown = targetProperties.map((prop) {
      final pBeds =
          beds.where((b) => b['propertyId']?.toString() == prop.id).toList();
      final pOcc =
          pBeds.where((b) => b['status']?.toString() == 'occupied').length;
      final pRents = periodRents.where((r) => r.propertyId == prop.id);
      final pExps = periodExpenses.where((e) => e.propertyId == prop.id);
      final pSals = periodSalaries.where((s) => s.propertyId == prop.id);
      final pComplaints = complaints
          .where((c) => c.propertyId == prop.id && c.status.isActiveTicket)
          .length;

      return PropertyProfitLossRow(
        propertyId: prop.id,
        propertyName: prop.name,
        totalBeds: pBeds.length,
        occupiedBeds: pOcc,
        revenueCollected: pRents.fold<double>(0, (s, r) => s + r.paidAmount),
        pendingDues: pRents.fold<double>(0, (s, r) => s + r.dueAmount),
        operationalExpenses: pExps.fold<double>(0, (s, e) => s + e.amount),
        payrollCost: pSals.fold<double>(0, (s, rec) => s + rec.paidAmount),
        openComplaints: pComplaints,
      );
    }).toList();

    return ReportAnalyticsSummary(
      period: period,
      totalRevenueCollected: totalRevenue,
      totalPendingDues: totalPending,
      totalOperationalExpenses: totalExpenses,
      totalPayrollCost: totalPayroll,
      totalBeds: totalBeds,
      occupiedBeds: occupiedBeds,
      availableBeds: availableBeds,
      maintenanceOrReservedBeds: otherBeds,
      activeTenantsCount: activeTenants,
      openComplaintsCount: openComplaints,
      resolvedComplaintsCount: resolvedComplaints,
      monthlyTrend: monthlyTrend,
      propertyBreakdown: propertyBreakdown,
      expenseByCategory: expenseByCategory,
    );
  }

  Set<String> _buildMonthKeysWindow(DateTime now, ReportPeriod period) {
    final keys = <String>{};
    for (var i = 0; i < period.monthsSpan; i++) {
      final dt = DateTime(now.year, now.month - i, 1);
      keys.add('${dt.year}-${dt.month.toString().padLeft(2, '0')}');
    }
    return keys;
  }

  List<String> _buildChartMonths(DateTime now, ReportPeriod period) {
    final count = period == ReportPeriod.thisMonth ? 4 : period.monthsSpan.clamp(3, 6);
    final keys = <String>[];
    for (var i = count - 1; i >= 0; i--) {
      final dt = DateTime(now.year, now.month - i, 1);
      keys.add('${dt.year}-${dt.month.toString().padLeft(2, '0')}');
    }
    return keys;
  }

  List<JsonMap> _readMapList(dynamic raw) {
    if (raw is String && raw.isNotEmpty) {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.whereType<JsonMap>().toList();
      }
    }
    return <JsonMap>[];
  }
}
