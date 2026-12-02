import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive/hive.dart';
import 'package:pg_manager/core/constants/role_permissions.dart';
import 'package:pg_manager/core/services/hive_cache_service.dart';
import 'package:pg_manager/core/services/local_storage_service.dart';
import 'package:pg_manager/core/theme/app_theme.dart';
import 'package:pg_manager/core/utils/result.dart';
import 'package:pg_manager/data/datasources/rent_local_datasource.dart';
import 'package:pg_manager/data/datasources/room_local_datasource.dart';
import 'package:pg_manager/data/datasources/tenant_local_datasource.dart';
import 'package:pg_manager/data/repositories/rent_repository_impl.dart';
import 'package:pg_manager/data/repositories/room_repository_impl.dart';
import 'package:pg_manager/data/repositories/tenant_repository_impl.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/pg_property.dart';
import 'package:pg_manager/domain/entities/pg_room.dart';
import 'package:pg_manager/domain/entities/pg_tenant.dart';
import 'package:pg_manager/domain/entities/rent_record.dart';
import 'package:pg_manager/domain/repositories/rent_repository.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/dashboard/providers/dashboard_provider.dart';
import 'package:pg_manager/features/payments/providers/rent_provider.dart';
import 'package:pg_manager/features/payments/screens/finance_screen.dart';
import 'package:pg_manager/features/payments/services/receipt_pdf_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory tempDir;
  late HiveCacheService cacheService;

  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    tempDir = await Directory.systemTemp.createTemp('pg_manager_rent_test_');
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

  group('RentRepositoryImpl & ReceiptPdfService', () {
    test(
        'generates monthly rent without duplicates, applies discount/fee, collects partial/full payment, and builds PDF',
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

      final roomRepo = RoomRepositoryImpl(
        localDataSource: RoomLocalDataSource(cacheService),
      );
      final tenantRepo = TenantRepositoryImpl(
        localDataSource: TenantLocalDataSource(cacheService),
      );
      final rentRepo = RentRepositoryImpl(
        localDataSource: RentLocalDataSource(cacheService),
      );

      // Seed Room & Active Tenant
      await roomRepo.saveRoom(
        user: owner,
        propertyName: 'Green Valley PG',
        room: PgRoom(
          id: '',
          businessId: 'biz_1',
          propertyId: 'prop_1',
          roomNumber: '101',
          floor: 1,
          sharingType: RoomSharingType.double,
          isAc: true,
          category: RoomCategory.normal,
          monthlyRent: 6500,
          bedCapacity: 2,
          createdAt: now,
          updatedAt: now,
        ),
      );
      final rooms = (await roomRepo.getRoomsWithBeds(user: owner)).valueOrNull!;
      await tenantRepo.saveTenant(
        user: owner,
        tenant: PgTenant(
          id: '',
          businessId: 'biz_1',
          propertyId: 'prop_1',
          propertyName: 'Green Valley PG',
          roomId: rooms.first.room.id,
          roomNumber: '101',
          bedId: rooms.first.beds.first.id,
          bedNumber: 'Bed 1',
          fullName: 'Aarav Patel',
          phone: '9876543210',
          permanentAddress: 'Pune',
          emergencyContactName: 'Rajesh Patel',
          emergencyContactPhone: '9876500000',
          identityDocType: IdentityDocType.aadhaar,
          identityDocNumber: '123456784321',
          joiningDate: now,
          monthlyRent: 6500,
          securityDeposit: 12000,
          status: TenantStatus.active,
          createdAt: now,
          updatedAt: now,
        ),
      );

      // 1. Generate monthly rent & verify duplicate prevention
      final gen1 = await rentRepo.generateMonthlyRent(
        user: owner,
        billingMonth: '2026-12',
      );
      expect(gen1.valueOrNull, 1);

      final gen2 = await rentRepo.generateMonthlyRent(
        user: owner,
        billingMonth: '2026-12',
      );
      expect(gen2.valueOrNull, 0);

      final records = (await rentRepo.getRentRecords(
        user: owner,
        billingMonth: '2026-12',
      ))
          .valueOrNull!;
      expect(records.length, 1);
      final invoice = records.first;

      // 2. Apply discount (500) and late fee (200) -> Net payable = 6200
      final adjRes = await rentRepo.applyAdjustments(
        user: owner,
        rentRecordId: invoice.id,
        discountAmount: 500,
        lateFeeAmount: 200,
      );
      expect(adjRes.valueOrNull?.dueAmount, 6200);

      // 3. Collect partial payment (3000) -> Partially Paid, due = 3200
      final partialRes = await rentRepo.collectPayment(
        user: owner,
        rentRecordId: invoice.id,
        amount: 3000,
        method: PaymentMethod.upi,
        paymentDate: now,
        referenceNumber: 'UPI123456',
      );
      expect(partialRes.valueOrNull?.status, RentStatus.partiallyPaid);
      expect(partialRes.valueOrNull?.dueAmount, 3200);

      // 4. Collect remaining balance (3200) -> Paid, due = 0
      final finalRes = await rentRepo.collectPayment(
        user: owner,
        rentRecordId: invoice.id,
        amount: 3200,
        method: PaymentMethod.cash,
        paymentDate: now,
      );
      final paidRecord = finalRes.valueOrNull!;
      expect(paidRecord.status, RentStatus.paid);
      expect(paidRecord.dueAmount, 0);

      // 5. Generate PDF receipt bytes
      final pdfBytes = await ReceiptPdfService.buildRentReceiptBytes(
        businessName: owner.businessName,
        record: paidRecord,
      );
      expect(pdfBytes.isNotEmpty, isTrue);
    });
  });

  group('Phase 08 FinanceScreen UI', () {
    testWidgets('renders FinanceScreen rent records, summary, and actions',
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
            rentRepositoryProvider.overrideWithValue(_FakeRentRepository(now)),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const FinanceScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Rent & Finance'), findsOneWidget);
      expect(find.text('Aarav Patel'), findsOneWidget);
      expect(find.text('Collect Rent'), findsOneWidget);
      expect(find.text('Remind'), findsOneWidget);
    });
  });
}

class _FakeRentRepository implements RentRepository {
  _FakeRentRepository(this._now);

  final DateTime _now;

  @override
  Future<Result<RentRecord>> applyAdjustments({
    required AppUser user,
    required String rentRecordId,
    required double discountAmount,
    required double lateFeeAmount,
    String? notes,
  }) =>
      throw UnimplementedError();

  @override
  Future<Result<RentRecord>> collectPayment({
    required AppUser user,
    required String rentRecordId,
    required double amount,
    required PaymentMethod method,
    required DateTime paymentDate,
    bool isAdvancePayment = false,
    String? referenceNumber,
    String? notes,
  }) =>
      throw UnimplementedError();

  @override
  Future<Result<int>> generateMonthlyRent({
    required AppUser user,
    required String billingMonth,
    String? propertyId,
  }) async =>
      const Success<int>(1);

  @override
  Future<Result<List<PaymentTransaction>>> getPaymentTransactions({
    required AppUser user,
    String? propertyId,
    String? tenantId,
  }) async =>
      const Success<List<PaymentTransaction>>(<PaymentTransaction>[]);

  @override
  Future<Result<List<RentRecord>>> getRentRecords({
    required AppUser user,
    String? propertyId,
    String? billingMonth,
  }) async {
    return Success<List<RentRecord>>([
      RentRecord(
        id: 'rent_1',
        businessId: user.businessId,
        propertyId: 'prop_1',
        propertyName: 'Green Valley PG',
        tenantId: 'ten_1',
        tenantName: 'Aarav Patel',
        tenantPhone: '9876543210',
        roomNumber: '101',
        bedNumber: 'Bed 1',
        billingMonth: '2026-12',
        baseRent: 6500,
        paidAmount: 0,
        dueAmount: 6500,
        dueDate: _now.add(const Duration(days: 5)),
        status: RentStatus.pending,
        createdAt: _now,
        updatedAt: _now,
      ),
    ]);
  }
}
