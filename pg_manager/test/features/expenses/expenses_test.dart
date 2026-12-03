import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive/hive.dart';
import 'package:pg_manager/core/constants/role_permissions.dart';
import 'package:pg_manager/core/services/firebase_bootstrap_service.dart';
import 'package:pg_manager/core/services/hive_cache_service.dart';
import 'package:pg_manager/core/services/local_storage_service.dart';
import 'package:pg_manager/core/theme/app_theme.dart';
import 'package:pg_manager/core/utils/result.dart';
import 'package:pg_manager/data/datasources/dashboard_local_datasource.dart';
import 'package:pg_manager/data/datasources/expense_local_datasource.dart';
import 'package:pg_manager/data/models/pg_property_model.dart';
import 'package:pg_manager/data/repositories/dashboard_repository_impl.dart';
import 'package:pg_manager/data/repositories/expense_repository_impl.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/pg_expense.dart';
import 'package:pg_manager/domain/entities/pg_property.dart';
import 'package:pg_manager/domain/entities/rent_record.dart';
import 'package:pg_manager/domain/repositories/expense_repository.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/dashboard/providers/dashboard_provider.dart';
import 'package:pg_manager/features/expenses/providers/expense_provider.dart';
import 'package:pg_manager/features/payments/providers/rent_provider.dart';
import 'package:pg_manager/features/payments/screens/finance_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory tempDir;
  late HiveCacheService cacheService;

  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    tempDir = await Directory.systemTemp.createTemp('pg_manager_exp_test_');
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

  group('ExpenseRepositoryImpl & Live Dashboard Expense Sync', () {
    test('records expense, syncs with dashboard monthlyExpenses, and archives',
        () async {
      final now = DateTime.now();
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

      final expenseRepo = ExpenseRepositoryImpl(
        localDataSource: ExpenseLocalDataSource(cacheService),
      );
      final dashRepo = DashboardRepositoryImpl(
        firebaseBootstrap: FirebaseBootstrapService(),
        localDataSource: dashLocal,
      );

      final saveRes = await expenseRepo.saveExpense(
        user: owner,
        expense: PgExpense(
          id: '',
          businessId: 'biz_1',
          propertyId: 'prop_1',
          propertyName: 'Green Valley PG',
          category: ExpenseCategory.electricity,
          title: 'BESCOM Electricity Bill',
          amount: 14500,
          expenseDate: now,
          monthKey: PgExpense.monthKeyFromDate(now),
          paymentMethod: PaymentMethod.upi,
          recordedBy: owner.fullName,
          createdAt: now,
          updatedAt: now,
        ),
      );
      expect(saveRes.isSuccess, isTrue);

      final summaryRes = await dashRepo.getDashboardSummary(
        user: owner,
        accessibleProperties: [prop],
      );
      expect(summaryRes.valueOrNull?.monthlyExpenses, 14500);

      await expenseRepo.deleteOrArchiveExpense(
        user: owner,
        expenseId: saveRes.valueOrNull!.id,
        permanentDelete: false,
      );

      final remaining = (await expenseRepo.getExpenses(user: owner)).valueOrNull!;
      expect(remaining, isEmpty);
    });
  });

  group('Phase 11 FinanceScreen Expenses Tab UI', () {
    testWidgets('switches to Expenses tab inside FinanceScreen and displays expense',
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
            rentRecordsProvider.overrideWith(
              (ref) async => const <RentRecord>[],
            ),
            paymentTransactionsProvider.overrideWith(
              (ref) async => const <PaymentTransaction>[],
            ),
            expenseRepositoryProvider.overrideWithValue(
              _FakeExpenseRepository(now),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const FinanceScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      await tester.tap(find.text('Expenses'));
      await tester.pumpAndSettle();

      expect(find.text('BESCOM Electricity Bill'), findsOneWidget);
      expect(find.text('+ Expense'), findsOneWidget);
    });
  });
}

class _FakeExpenseRepository implements ExpenseRepository {
  _FakeExpenseRepository(this._now);

  final DateTime _now;

  @override
  Future<Result<void>> deleteOrArchiveExpense({
    required AppUser user,
    required String expenseId,
    required bool permanentDelete,
  }) async =>
      const Success<void>(null);

  @override
  Future<Result<List<PgExpense>>> getExpenses({
    required AppUser user,
    String? propertyId,
    String? monthKey,
  }) async {
    return Success<List<PgExpense>>([
      PgExpense(
        id: 'exp_1',
        businessId: user.businessId,
        propertyId: 'prop_1',
        propertyName: 'Green Valley PG',
        category: ExpenseCategory.electricity,
        title: 'BESCOM Electricity Bill',
        amount: 14500,
        expenseDate: _now,
        monthKey: PgExpense.monthKeyFromDate(_now),
        paymentMethod: PaymentMethod.upi,
        recordedBy: user.fullName,
        createdAt: _now,
        updatedAt: _now,
      ),
    ]);
  }

  @override
  Future<Result<PgExpense>> saveExpense({
    required AppUser user,
    required PgExpense expense,
  }) async =>
      Success<PgExpense>(expense);
}
