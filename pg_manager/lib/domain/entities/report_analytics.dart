import 'package:equatable/equatable.dart';
import 'package:pg_manager/domain/entities/pg_expense.dart';

enum ReportPeriod {
  thisMonth('this_month', 'This Month', 1),
  lastThreeMonths('last_3_months', '3 Months', 3),
  lastSixMonths('last_6_months', '6 Months', 6),
  allTime('all_time', 'All Time', 12);

  const ReportPeriod(this.value, this.label, this.monthsSpan);

  final String value;
  final String label;
  final int monthsSpan;
}

class MonthlyFinancialPoint extends Equatable {
  const MonthlyFinancialPoint({
    required this.monthKey,
    required this.shortLabel,
    required this.revenue,
    required this.expenses,
    required this.payroll,
  });

  final String monthKey;
  final String shortLabel;
  final double revenue;
  final double expenses;
  final double payroll;

  double get totalOutflow => expenses + payroll;
  double get netProfit => revenue - totalOutflow;

  @override
  List<Object?> get props => [monthKey, shortLabel, revenue, expenses, payroll];
}

class PropertyProfitLossRow extends Equatable {
  const PropertyProfitLossRow({
    required this.propertyId,
    required this.propertyName,
    required this.totalBeds,
    required this.occupiedBeds,
    required this.revenueCollected,
    required this.pendingDues,
    required this.operationalExpenses,
    required this.payrollCost,
    required this.openComplaints,
  });

  final String propertyId;
  final String propertyName;
  final int totalBeds;
  final int occupiedBeds;
  final double revenueCollected;
  final double pendingDues;
  final double operationalExpenses;
  final double payrollCost;
  final int openComplaints;

  double get totalOutflow => operationalExpenses + payrollCost;
  double get netProfit => revenueCollected - totalOutflow;
  double get occupancyRatio => totalBeds <= 0 ? 0.0 : occupiedBeds / totalBeds;

  @override
  List<Object?> get props => [
        propertyId,
        propertyName,
        totalBeds,
        occupiedBeds,
        revenueCollected,
        pendingDues,
        operationalExpenses,
        payrollCost,
        openComplaints,
      ];
}

class ReportAnalyticsSummary extends Equatable {
  const ReportAnalyticsSummary({
    required this.period,
    required this.totalRevenueCollected,
    required this.totalPendingDues,
    required this.totalOperationalExpenses,
    required this.totalPayrollCost,
    required this.totalBeds,
    required this.occupiedBeds,
    required this.availableBeds,
    required this.maintenanceOrReservedBeds,
    required this.activeTenantsCount,
    required this.openComplaintsCount,
    required this.resolvedComplaintsCount,
    required this.monthlyTrend,
    required this.propertyBreakdown,
    required this.expenseByCategory,
  });

  const ReportAnalyticsSummary.empty({this.period = ReportPeriod.thisMonth})
      : totalRevenueCollected = 0,
        totalPendingDues = 0,
        totalOperationalExpenses = 0,
        totalPayrollCost = 0,
        totalBeds = 0,
        occupiedBeds = 0,
        availableBeds = 0,
        maintenanceOrReservedBeds = 0,
        activeTenantsCount = 0,
        openComplaintsCount = 0,
        resolvedComplaintsCount = 0,
        monthlyTrend = const <MonthlyFinancialPoint>[],
        propertyBreakdown = const <PropertyProfitLossRow>[],
        expenseByCategory = const <ExpenseCategory, double>{};

  final ReportPeriod period;
  final double totalRevenueCollected;
  final double totalPendingDues;
  final double totalOperationalExpenses;
  final double totalPayrollCost;
  final int totalBeds;
  final int occupiedBeds;
  final int availableBeds;
  final int maintenanceOrReservedBeds;
  final int activeTenantsCount;
  final int openComplaintsCount;
  final int resolvedComplaintsCount;
  final List<MonthlyFinancialPoint> monthlyTrend;
  final List<PropertyProfitLossRow> propertyBreakdown;
  final Map<ExpenseCategory, double> expenseByCategory;

  double get totalOutflow => totalOperationalExpenses + totalPayrollCost;
  double get netOperatingProfit => totalRevenueCollected - totalOutflow;
  double get occupancyRatio => totalBeds <= 0 ? 0.0 : occupiedBeds / totalBeds;

  @override
  List<Object?> get props => [
        period,
        totalRevenueCollected,
        totalPendingDues,
        totalOperationalExpenses,
        totalPayrollCost,
        totalBeds,
        occupiedBeds,
        availableBeds,
        maintenanceOrReservedBeds,
        activeTenantsCount,
        openComplaintsCount,
        resolvedComplaintsCount,
        monthlyTrend,
        propertyBreakdown,
        expenseByCategory,
      ];
}
