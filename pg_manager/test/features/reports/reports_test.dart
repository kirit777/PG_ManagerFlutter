import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive/hive.dart';
import 'package:pg_manager/core/constants/role_permissions.dart';
import 'package:pg_manager/core/constants/storage_keys.dart';
import 'package:pg_manager/core/services/hive_cache_service.dart';
import 'package:pg_manager/core/services/local_storage_service.dart';
import 'package:pg_manager/core/theme/app_theme.dart';
import 'package:pg_manager/core/utils/result.dart';
import 'package:pg_manager/data/datasources/dashboard_local_datasource.dart';
import 'package:pg_manager/data/datasources/report_local_datasource.dart';
import 'package:pg_manager/data/models/pg_property_model.dart';
import 'package:pg_manager/data/repositories/report_repository_impl.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/pg_expense.dart';
import 'package:pg_manager/domain/entities/pg_property.dart';
import 'package:pg_manager/domain/entities/report_analytics.dart';
import 'package:pg_manager/domain/repositories/report_repository.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/dashboard/providers/dashboard_provider.dart';
import 'package:pg_manager/features/reports/providers/report_provider.dart';
import 'package:pg_manager/features/reports/screens/reports_screen.dart';
import 'package:pg_manager/features/reports/services/report_export_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory tempDir;
  late HiveCacheService cacheService;

  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    tempDir = await Directory.systemTemp.createTemp('pg_manager_rep_test_');
    cacheService = HiveCacheService();
    await cacheService.initialize(testPath: tempDir.path);
  });

  tearDown(() async {
    await cacheService.clearAllCaches();
  });

  tearDownAll(() async {
    await Hive.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('ReportRepositoryImpl & ReportExportService', () {
    test('computes P&L, occupancy, and exports PDF + CSV statements',
        () async {
      final now = DateTime.now();
      final monthKey = '${now.year}-${now.month.toString().padLeft(2, '0')}';
      final owner = AppUser(
        uid: 'usr_owner',
        businessId: 'biz_1',
        fullName: 'Rahul Sharma',
        phone: '+919876543210',
        businessName: 'Green Valley Group',
        role: UserRole.owner,
        isPhoneVerified: true,
        createdAt: now,
        updatedAt: now,
      );

      final dashLocal = DashboardLocalDataSource(cacheService);
      final prop = PgPropertyModel(
        id: 'prop_1',
        businessId: 'biz_1',
        name: 'Green Valley PG',
        address: 'Whitefield',
        city: 'Bengaluru',
        state: 'Karnataka',
        postalCode: '560066',
        contactNumber: '+919876543210',
        totalFloors: 3,
        createdAt: now,
        updatedAt: now,
      );
      await dashLocal.cacheProperties(businessId: 'biz_1', properties: [prop]);

      final dashBox = cacheService.box(StorageKeys.dashboardBox);
      await dashBox.put(
        'beds_biz_1',
        jsonEncode([
          {'id': 'b1', 'propertyId': 'prop_1', 'status': 'occupied'},
          {'id': 'b2', 'propertyId': 'prop_1', 'status': 'available'},
        ]),
      );
      await dashBox.put(
        'rent_records_biz_1',
        jsonEncode([
          {
            'id': 'r1',
            'propertyId': 'prop_1',
            'billingMonth': monthKey,
            'paidAmount': 50000,
            'dueAmount': 10000,
          },
        ]),
      );
      await dashBox.put(
        'expenses_biz_1',
        jsonEncode([
          {
            'id': 'e1',
            'propertyId': 'prop_1',
            'monthKey': monthKey,
            'amount': 12000,
            'category': 'electricity',
            'isArchived': false,
          },
        ]),
      );
      await dashBox.put(
        'salaries_biz_1',
        jsonEncode([
          {
            'id': 's1',
            'propertyId': 'prop_1',
            'salaryMonth': monthKey,
            'paidAmount': 8000,
            'isPaid': true,
          },
        ]),
      );

      final repo = ReportRepositoryImpl(
        localDataSource: ReportLocalDataSource(cacheService),
      );

      final res = await repo.getAnalyticsSummary(
        user: owner,
        period: ReportPeriod.thisMonth,
      );
      final summary = res.valueOrNull!;
      expect(summary.totalRevenueCollected, 50000);
      expect(summary.totalOutflow, 20000);
      expect(summary.netOperatingProfit, 30000);
      expect(summary.occupiedBeds, 1);
      expect(summary.totalBeds, 2);

      final pdfBytes = await ReportExportService.buildPdfReportBytes(
        businessName: owner.businessName,
        locationLabel: 'All Locations',
        summary: summary,
      );
      expect(pdfBytes.isNotEmpty, isTrue);

      final csv = ReportExportService.buildCsvContent(
        businessName: owner.businessName,
        summary: summary,
      );
      expect(csv, contains('Green Valley PG'));
      expect(csv, contains('30000'));
    });
  });

  group('Phase 12 ReportsScreen UI', () {
    testWidgets('renders ReportsScreen charts, metrics, and export buttons',
        (tester) async {
      final now = DateTime.now();
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final owner = AppUser(
        uid: 'usr_1',
        businessId: 'biz_1',
        fullName: 'Rahul Sharma',
        phone: '+919876543210',
        businessName: 'Green Valley Group',
        role: UserRole.owner,
        isPhoneVerified: true,
        createdAt: now,
        updatedAt: now,
      );

      final prop = PgProperty(
        id: 'prop_1',
        businessId: 'biz_1',
        name: 'Green Valley PG',
        address: 'Whitefield',
        city: 'Bengaluru',
        state: 'Karnataka',
        postalCode: '560066',
        contactNumber: '+919876543210',
        totalFloors: 3,
        createdAt: now,
        updatedAt: now,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            localStorageServiceProvider.overrideWithValue(
              LocalStorageService(prefs),
            ),
            currentUserProvider.overrideWithValue(owner),
            accessiblePropertiesProvider.overrideWith(
              (ref) async => <PgProperty>[prop],
            ),
            reportRepositoryProvider.overrideWithValue(_FakeReportRepository()),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ReportsScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Reports & Analytics'), findsOneWidget);
      expect(find.text('Revenue Collected'), findsOneWidget);
      expect(find.text('Revenue vs Outflow'), findsOneWidget);
      expect(find.text('Bed Occupancy Distribution'), findsOneWidget);
    });
  });
}

class _FakeReportRepository implements ReportRepository {
  @override
  Future<Result<ReportAnalyticsSummary>> getAnalyticsSummary({
    required AppUser user,
    required ReportPeriod period,
    String? propertyId,
  }) async {
    return const Success<ReportAnalyticsSummary>(
      ReportAnalyticsSummary(
        period: ReportPeriod.lastThreeMonths,
        totalRevenueCollected: 120000,
        totalPendingDues: 15000,
        totalOperationalExpenses: 25000,
        totalPayrollCost: 20000,
        totalBeds: 32,
        occupiedBeds: 28,
        availableBeds: 4,
        maintenanceOrReservedBeds: 0,
        activeTenantsCount: 28,
        openComplaintsCount: 2,
        resolvedComplaintsCount: 14,
        monthlyTrend: [
          MonthlyFinancialPoint(
            monthKey: '2026-10',
            shortLabel: 'Oct',
            revenue: 38000,
            expenses: 8000,
            payroll: 6500,
          ),
          MonthlyFinancialPoint(
            monthKey: '2026-11',
            shortLabel: 'Nov',
            revenue: 40000,
            expenses: 8500,
            payroll: 6500,
          ),
          MonthlyFinancialPoint(
            monthKey: '2026-12',
            shortLabel: 'Dec',
            revenue: 42000,
            expenses: 8500,
            payroll: 7000,
          ),
        ],
        propertyBreakdown: [
          PropertyProfitLossRow(
            propertyId: 'prop_1',
            propertyName: 'Green Valley PG',
            totalBeds: 32,
            occupiedBeds: 28,
            revenueCollected: 120000,
            pendingDues: 15000,
            operationalExpenses: 25000,
            payrollCost: 20000,
            openComplaints: 2,
          ),
        ],
        expenseByCategory: {
          ExpenseCategory.electricity: 15000,
          ExpenseCategory.water: 10000,
        },
      ),
    );
  }
}
