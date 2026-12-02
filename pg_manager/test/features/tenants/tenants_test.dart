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
import 'package:pg_manager/data/datasources/room_local_datasource.dart';
import 'package:pg_manager/data/datasources/tenant_local_datasource.dart';
import 'package:pg_manager/data/repositories/room_repository_impl.dart';
import 'package:pg_manager/data/repositories/tenant_repository_impl.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/pg_property.dart';
import 'package:pg_manager/domain/entities/pg_room.dart';
import 'package:pg_manager/domain/entities/pg_tenant.dart';
import 'package:pg_manager/domain/repositories/tenant_repository.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/dashboard/providers/dashboard_provider.dart';
import 'package:pg_manager/features/tenants/providers/tenant_provider.dart';
import 'package:pg_manager/features/tenants/screens/tenant_detail_screen.dart';
import 'package:pg_manager/features/tenants/screens/tenants_list_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory tempDir;
  late HiveCacheService cacheService;

  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    tempDir = await Directory.systemTemp.createTemp('pg_manager_tenants_test_');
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

  group('TenantRepositoryImpl (Check-In, KYC, Transfer & Check-Out)', () {
    test('checks in tenant, updates KYC, transfers room, and checks out',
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

      // Seed Room 101 with 2 beds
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

      final rooms = (await roomRepo.getRoomsWithBeds(
        user: owner,
        propertyId: 'prop_1',
      ))
          .valueOrNull!;
      final bed1 = rooms.first.beds[0];
      final bed2 = rooms.first.beds[1];

      // 1. Check-In Aarav Patel into Bed 1
      final saveRes = await tenantRepo.saveTenant(
        user: owner,
        localIdDocumentPath: '/private/docs/aarav_aadhaar.jpg',
        tenant: PgTenant(
          id: '',
          businessId: 'biz_1',
          propertyId: 'prop_1',
          propertyName: 'Green Valley PG',
          roomId: rooms.first.room.id,
          roomNumber: '101',
          bedId: bed1.id,
          bedNumber: bed1.bedNumber,
          fullName: 'Aarav Patel',
          phone: '9876543210',
          permanentAddress: 'Pune, Maharashtra',
          emergencyContactName: 'Rajesh Patel',
          emergencyContactPhone: '9876500000',
          identityDocType: IdentityDocType.aadhaar,
          identityDocNumber: '1234 5678 4321',
          joiningDate: now,
          monthlyRent: 6500,
          securityDeposit: 12000,
          status: TenantStatus.active,
          createdAt: now,
          updatedAt: now,
        ),
      );

      expect(saveRes.isSuccess, isTrue);
      final created = saveRes.valueOrNull!;
      expect(created.maskedIdNumber, 'XXXX-XXXX-4321');

      // Verify private document recorded
      final docs = (await tenantRepo.getTenantDocuments(
        user: owner,
        tenantId: created.id,
      ))
          .valueOrNull!;
      expect(docs.length, 1);

      // 2. Update Police Verification
      final policeRes = await tenantRepo.updatePoliceVerification(
        user: owner,
        tenantId: created.id,
        status: PoliceVerificationStatus.verified,
      );
      expect(
        policeRes.valueOrNull?.policeVerificationStatus,
        PoliceVerificationStatus.verified,
      );

      // 3. Transfer to Bed 2
      final transferRes = await tenantRepo.transferTenantRoom(
        user: owner,
        tenantId: created.id,
        targetPropertyId: 'prop_1',
        targetPropertyName: 'Green Valley PG',
        targetRoomId: rooms.first.room.id,
        targetRoomNumber: '101',
        targetBedId: bed2.id,
        targetBedNumber: bed2.bedNumber,
        newMonthlyRent: 6800,
      );
      expect(transferRes.isSuccess, isTrue);
      expect(transferRes.valueOrNull?.bedNumber, bed2.bedNumber);

      // 4. Check-Out tenant & confirm bed becomes available
      final checkoutRes = await tenantRepo.checkOutTenant(
        user: owner,
        tenantId: created.id,
        actualLeavingDate: now,
        depositRefunded: true,
        checkoutNotes: 'Room inspected and cleared',
      );
      expect(checkoutRes.isSuccess, isTrue);
      expect(checkoutRes.valueOrNull?.status, TenantStatus.checkedOut);

      final updatedRooms = (await roomRepo.getRoomsWithBeds(
        user: owner,
        propertyId: 'prop_1',
      ))
          .valueOrNull!;
      expect(updatedRooms.first.occupiedBeds, 0);
    });
  });

  group('Phase 07 Tenant UI Screens', () {
    testWidgets('renders TenantsListScreen and TenantDetailScreen tabs',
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

      final tenant = PgTenant(
        id: 'ten_1',
        businessId: 'biz_1',
        propertyId: 'prop_1',
        propertyName: 'Green Valley PG',
        roomId: 'r1',
        roomNumber: '101',
        bedId: 'b1',
        bedNumber: 'Bed 1',
        fullName: 'Aarav Patel',
        phone: '9876543210',
        permanentAddress: 'Pune, Maharashtra',
        emergencyContactName: 'Rajesh Patel',
        emergencyContactPhone: '9876500000',
        identityDocType: IdentityDocType.aadhaar,
        identityDocNumber: '123456784321',
        joiningDate: DateTime(2026, 1, 10),
        monthlyRent: 6500,
        securityDeposit: 13000,
        status: TenantStatus.active,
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
            tenantRepositoryProvider.overrideWithValue(
              _FakeTenantRepository(tenant),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const TenantsListScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Aarav Patel'), findsOneWidget);
      expect(find.textContaining('Room 101 • Bed 1'), findsOneWidget);
      expect(find.text('+ Add Tenant'), findsOneWidget);

      // Render TenantDetailScreen directly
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
            tenantRepositoryProvider.overrideWithValue(
              _FakeTenantRepository(tenant),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const TenantDetailScreen(tenantId: 'ten_1'),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Tenant Details'), findsOneWidget);
      expect(find.text('Call'), findsOneWidget);
      expect(find.text('WhatsApp'), findsOneWidget);
      expect(find.text('Pune, Maharashtra'), findsOneWidget);

      await tester.drag(find.byType(ListView), const Offset(0, -160));
      await tester.pumpAndSettle();
      expect(find.textContaining('6,500'), findsOneWidget);

      // Scroll back to top and switch to Documents tab
      await tester.drag(find.byType(ListView), const Offset(0, 160));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Documents'));
      await tester.pumpAndSettle();
      expect(find.text('KYC & Verification Checklist'), findsOneWidget);
    });
  });
}

class _FakeTenantRepository implements TenantRepository {
  _FakeTenantRepository(this._tenant);

  final PgTenant _tenant;

  @override
  Future<Result<TenantDocumentItem>> addTenantDocument({
    required AppUser user,
    required String tenantId,
    required TenantDocumentCategory category,
    required String title,
    required String localFilePath,
  }) =>
      throw UnimplementedError();

  @override
  Future<Result<PgTenant>> checkOutTenant({
    required AppUser user,
    required String tenantId,
    required DateTime actualLeavingDate,
    required bool depositRefunded,
    String? checkoutNotes,
  }) async =>
      Success<PgTenant>(_tenant);

  @override
  Future<Result<List<TenantDocumentItem>>> getTenantDocuments({
    required AppUser user,
    required String tenantId,
  }) async =>
      const Success<List<TenantDocumentItem>>(<TenantDocumentItem>[]);

  @override
  Future<Result<List<TenantActivityEntry>>> getTenantHistory({
    required AppUser user,
    required String tenantId,
  }) async =>
      const Success<List<TenantActivityEntry>>(<TenantActivityEntry>[]);

  @override
  Future<Result<List<TenantPaymentSummaryItem>>> getTenantPayments({
    required AppUser user,
    required String tenantId,
  }) async =>
      const Success<List<TenantPaymentSummaryItem>>(<TenantPaymentSummaryItem>[]);

  @override
  Future<Result<List<PgTenant>>> getTenants({
    required AppUser user,
    String? propertyId,
  }) async =>
      Success<List<PgTenant>>([_tenant]);

  @override
  Future<Result<PgTenant>> saveTenant({
    required AppUser user,
    required PgTenant tenant,
    String? localPhotoPath,
    String? localIdDocumentPath,
  }) async =>
      Success<PgTenant>(tenant);

  @override
  Future<Result<PgTenant>> transferTenantRoom({
    required AppUser user,
    required String tenantId,
    required String targetPropertyId,
    required String targetPropertyName,
    required String targetRoomId,
    required String targetRoomNumber,
    required String targetBedId,
    required String targetBedNumber,
    required double newMonthlyRent,
  }) async =>
      Success<PgTenant>(_tenant);

  @override
  Future<Result<PgTenant>> updatePoliceVerification({
    required AppUser user,
    required String tenantId,
    required PoliceVerificationStatus status,
  }) async =>
      Success<PgTenant>(_tenant);
}
