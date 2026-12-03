import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive/hive.dart';
import 'package:pg_manager/core/constants/role_permissions.dart';
import 'package:pg_manager/core/constants/storage_keys.dart';
import 'package:pg_manager/core/services/firebase_bootstrap_service.dart';
import 'package:pg_manager/core/services/hive_cache_service.dart';
import 'package:pg_manager/core/services/local_storage_service.dart';
import 'package:pg_manager/core/utils/result.dart';
import 'package:pg_manager/data/datasources/dashboard_local_datasource.dart';
import 'package:pg_manager/data/models/app_user_model.dart';
import 'package:pg_manager/data/models/pg_property_model.dart';
import 'package:pg_manager/data/repositories/dashboard_repository_impl.dart';
import 'package:pg_manager/domain/entities/activity_log.dart';
import 'package:pg_manager/domain/entities/app_notification.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/dashboard_summary.dart';
import 'package:pg_manager/domain/entities/otp_session.dart';
import 'package:pg_manager/domain/entities/pg_bed.dart';
import 'package:pg_manager/domain/entities/pg_property.dart';
import 'package:pg_manager/domain/entities/pg_room.dart';
import 'package:pg_manager/domain/entities/pg_tenant.dart';
import 'package:pg_manager/domain/entities/rent_record.dart';
import 'package:pg_manager/domain/entities/room_bed_history.dart';
import 'package:pg_manager/domain/repositories/auth_repository.dart';
import 'package:pg_manager/domain/repositories/dashboard_repository.dart';
import 'package:pg_manager/domain/repositories/rent_repository.dart';
import 'package:pg_manager/domain/repositories/room_repository.dart';
import 'package:pg_manager/domain/repositories/tenant_repository.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/dashboard/providers/dashboard_provider.dart';
import 'package:pg_manager/features/notifications/providers/notification_provider.dart';
import 'package:pg_manager/features/payments/providers/rent_provider.dart';
import 'package:pg_manager/features/rooms/providers/room_provider.dart';
import 'package:pg_manager/features/tenants/providers/tenant_provider.dart';
import 'package:pg_manager/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory tempDir;
  late HiveCacheService cacheService;

  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    tempDir = await Directory.systemTemp.createTemp('pg_manager_dash_test_');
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

  group('DashboardRepositoryImpl (Combined vs Property-Filtered Metrics)', () {
    test('computes combined metrics and filters accurately by propertyId',
        () async {
      final now = DateTime.now();
      final monthKey = '${now.year}-${now.month.toString().padLeft(2, '0')}';
      final user = AppUserModel(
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

      final localDs = DashboardLocalDataSource(cacheService);
      final prop1 = PgPropertyModel(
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
      final prop2 = PgPropertyModel(
        id: 'prop_2',
        businessId: 'biz_1',
        name: 'Sunrise Hostel',
        address: 'Marathahalli',
        city: 'Bengaluru',
        state: 'Karnataka',
        postalCode: '560037',
        contactNumber: '+919876543210',
        totalFloors: 2,
        createdAt: now,
        updatedAt: now,
      );

      await localDs.cacheProperties(
        businessId: 'biz_1',
        properties: [prop1, prop2],
      );

      final dashBox = cacheService.box(StorageKeys.dashboardBox);
      await dashBox.put(
        'rooms_biz_1',
        jsonEncode([
          {'id': 'r1', 'propertyId': 'prop_1', 'isArchived': false},
          {'id': 'r2', 'propertyId': 'prop_2', 'isArchived': false},
        ]),
      );
      await dashBox.put(
        'beds_biz_1',
        jsonEncode([
          {'id': 'b1', 'propertyId': 'prop_1', 'status': 'occupied'},
          {'id': 'b2', 'propertyId': 'prop_1', 'status': 'available'},
          {'id': 'b3', 'propertyId': 'prop_2', 'status': 'occupied'},
        ]),
      );
      await dashBox.put(
        'rent_records_biz_1',
        jsonEncode([
          {
            'id': 'rent1',
            'propertyId': 'prop_1',
            'billingMonth': monthKey,
            'paidAmount': 12000,
            'dueAmount': 3000,
          },
          {
            'id': 'rent2',
            'propertyId': 'prop_2',
            'billingMonth': monthKey,
            'paidAmount': 8000,
            'dueAmount': 1500,
          },
        ]),
      );

      final repo = DashboardRepositoryImpl(
        firebaseBootstrap: FirebaseBootstrapService(),
        localDataSource: localDs,
      );

      final propsResult = await repo.getAccessibleProperties(user: user);
      final props = propsResult.valueOrNull!;
      expect(props.length, 2);

      // Combined ("All Locations")
      final combinedResult = await repo.getDashboardSummary(
        user: user,
        accessibleProperties: props,
        selectedPropertyId: null,
      );
      final combined = combinedResult.valueOrNull!;
      expect(combined.totalLocations, 2);
      expect(combined.totalBeds, 3);
      expect(combined.occupiedBeds, 2);
      expect(combined.monthlyCollection, 20000);
      expect(combined.pendingDues, 4500);

      // Filtered to prop_1 only
      final filteredResult = await repo.getDashboardSummary(
        user: user,
        accessibleProperties: props,
        selectedPropertyId: 'prop_1',
      );
      final filtered = filteredResult.valueOrNull!;
      expect(filtered.totalLocations, 1);
      expect(filtered.totalBeds, 2);
      expect(filtered.occupiedBeds, 1);
      expect(filtered.monthlyCollection, 12000);
      expect(filtered.pendingDues, 3000);
    });
  });

  group('Phase 04 Main Shell & 5-Tab Navigation', () {
    testWidgets('renders Home Dashboard and switches across all 5 bottom tabs',
        (tester) async {
      final now = DateTime.now();
      SharedPreferences.setMockInitialValues({
        StorageKeys.onboardingCompleted: true,
      });
      final prefs = await SharedPreferences.getInstance();

      final user = AppUser(
        uid: 'usr_1',
        businessId: 'biz_1',
        fullName: 'Rahul Sharma',
        phone: '+919876543210',
        businessName: 'Green Valley PG',
        role: UserRole.owner,
        isPhoneVerified: true,
        createdAt: now,
        updatedAt: now,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            localStorageServiceProvider.overrideWithValue(
              LocalStorageService(prefs),
            ),
            firebaseBootstrapServiceProvider.overrideWithValue(
              FirebaseBootstrapService(),
            ),
            authRepositoryProvider.overrideWithValue(_FakeAuthRepository(user)),
            dashboardRepositoryProvider.overrideWithValue(
              _FakeDashboardRepository(now),
            ),
            roomRepositoryProvider.overrideWithValue(_FakeRoomRepository()),
            tenantRepositoryProvider.overrideWithValue(_FakeTenantRepository()),
            rentRepositoryProvider.overrideWithValue(_FakeRentRepository()),
            operationalNotificationsProvider.overrideWith(
              (ref) async => const <AppNotificationItem>[],
            ),
          ],
          child: const PgManagerApp(),
        ),
      );

      await tester.pumpAndSettle();

      // Home Dashboard visible with live metrics
      expect(find.text('All Locations'), findsOneWidget);
      expect(find.text('86%'), findsOneWidget);
      expect(find.text('₹1,24,500'), findsOneWidget);
      expect(find.text('₹18,500'), findsOneWidget);

      final navBar = find.byType(NavigationBar);

      // Switch to Rooms tab
      await tester.tap(
        find.descendant(of: navBar, matching: find.text('Rooms')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Rooms & Beds'), findsOneWidget);

      // Switch to Tenants tab
      await tester.tap(
        find.descendant(of: navBar, matching: find.text('Tenants')),
      );
      await tester.pumpAndSettle();
      expect(find.text('No Tenants Registered Yet'), findsOneWidget);

      // Switch to Finance tab
      await tester.tap(
        find.descendant(of: navBar, matching: find.text('Finance')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Rent & Finance'), findsOneWidget);

      // Switch to More tab
      await tester.tap(
        find.descendant(of: navBar, matching: find.text('More')),
      );
      await tester.pumpAndSettle();
      expect(find.text('PG Locations'), findsOneWidget);
      expect(find.text('Services & Complaints'), findsOneWidget);
      expect(find.text('Employees'), findsOneWidget);
    });
  });
}

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository(this._user);

  final AppUser _user;

  @override
  Future<Result<AppUser?>> getCurrentUser() async => Success<AppUser?>(_user);

  @override
  Future<Result<void>> logout() async => const Success<void>(null);

  @override
  Future<Result<OtpSession>> resendOtp(OtpSession session) async =>
      Success<OtpSession>(session);

  @override
  Future<Result<OtpSession>> sendLoginOtp({required String phone}) async =>
      Success<OtpSession>(
        OtpSession(
          phone: phone,
          verificationId: 'v1',
          isRegistration: false,
        ),
      );

  @override
  Future<Result<OtpSession>> sendRegistrationOtp({
    required String fullName,
    required String businessName,
    required String phone,
    String? email,
  }) async =>
      Success<OtpSession>(
        OtpSession(
          phone: phone,
          verificationId: 'v1',
          isRegistration: true,
        ),
      );

  @override
  Future<Result<AppUser>> updateProfile({
    required String fullName,
    required String businessName,
    String? email,
  }) async =>
      Success<AppUser>(_user);

  @override
  Future<Result<AppUser>> verifyOtp({
    required OtpSession session,
    required String otpCode,
  }) async =>
      Success<AppUser>(_user);
}

class _FakeDashboardRepository implements DashboardRepository {
  _FakeDashboardRepository(this._now);

  final DateTime _now;

  @override
  Future<Result<List<PgProperty>>> getAccessibleProperties({
    required AppUser user,
  }) async {
    return Success<List<PgProperty>>([
      PgProperty(
        id: 'prop_1',
        businessId: user.businessId,
        name: 'Green Valley PG',
        address: 'Whitefield',
        city: 'Bengaluru',
        state: 'Karnataka',
        postalCode: '560066',
        contactNumber: '+919876543210',
        totalFloors: 3,
        createdAt: _now,
        updatedAt: _now,
      ),
    ]);
  }

  @override
  Future<Result<DashboardSummary>> getDashboardSummary({
    required AppUser user,
    required List<PgProperty> accessibleProperties,
    String? selectedPropertyId,
  }) async {
    return Success<DashboardSummary>(
      DashboardSummary(
        totalLocations: 1,
        totalRooms: 12,
        totalBeds: 37,
        occupiedBeds: 32,
        availableBeds: 5,
        monthlyCollection: 124500,
        pendingDues: 18500,
        monthlyExpenses: 24000,
        openComplaints: 2,
        unreadNotifications: 1,
        recentActivities: [
          ActivityLog(
            id: 'act_1',
            businessId: user.businessId,
            propertyId: 'prop_1',
            propertyName: 'Green Valley PG',
            type: ActivityType.rentCollected,
            title: 'Rent received from Aarav Patel',
            subtitle: 'Room 101',
            amount: 6500,
            actorName: user.fullName,
            createdAt: _now,
          ),
        ],
      ),
    );
  }
}

class _FakeRoomRepository implements RoomRepository {
  @override
  Future<Result<PgBed>> addBedToRoom({
    required AppUser user,
    required String roomId,
    required String propertyName,
    String? customBedNumber,
    double? customMonthlyRent,
  }) =>
      throw UnimplementedError();

  @override
  Future<Result<void>> archiveOrDeleteRoom({
    required AppUser user,
    required String roomId,
    required String propertyName,
    required bool permanentDelete,
  }) async =>
      const Success<void>(null);

  @override
  Future<Result<void>> assignTenantToBed({
    required AppUser user,
    required String bedId,
    required String tenantId,
    required String tenantName,
    required String propertyName,
    String? tenantPhone,
    double? agreedMonthlyRent,
  }) async =>
      const Success<void>(null);

  @override
  Future<Result<List<RoomBedHistory>>> getRoomHistory({
    required AppUser user,
    required String roomId,
  }) async =>
      const Success<List<RoomBedHistory>>(<RoomBedHistory>[]);

  @override
  Future<Result<List<RoomWithBeds>>> getRoomsWithBeds({
    required AppUser user,
    String? propertyId,
  }) async =>
      const Success<List<RoomWithBeds>>(<RoomWithBeds>[]);

  @override
  Future<Result<void>> removeBedSafely({
    required AppUser user,
    required String bedId,
    required String propertyName,
  }) async =>
      const Success<void>(null);

  @override
  Future<Result<PgRoom>> saveRoom({
    required AppUser user,
    required PgRoom room,
    required String propertyName,
    String? localImagePath,
  }) async =>
      Success<PgRoom>(room);

  @override
  Future<Result<void>> transferTenantBetweenBeds({
    required AppUser user,
    required String sourceBedId,
    required String targetBedId,
    required String propertyName,
  }) async =>
      const Success<void>(null);

  @override
  Future<Result<PgBed>> updateBedDetails({
    required AppUser user,
    required String bedId,
    required double monthlyRent,
    required BedStatus status,
    required String propertyName,
    String? notes,
  }) =>
      throw UnimplementedError();

  @override
  Future<Result<void>> vacateBed({
    required AppUser user,
    required String bedId,
    required String propertyName,
  }) async =>
      const Success<void>(null);
}

class _FakeTenantRepository implements TenantRepository {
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
  }) =>
      throw UnimplementedError();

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
      const Success<List<PgTenant>>(<PgTenant>[]);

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
  }) =>
      throw UnimplementedError();

  @override
  Future<Result<PgTenant>> updatePoliceVerification({
    required AppUser user,
    required String tenantId,
    required PoliceVerificationStatus status,
  }) =>
      throw UnimplementedError();
}

class _FakeRentRepository implements RentRepository {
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
      const Success<int>(0);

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
  }) async =>
      const Success<List<RentRecord>>(<RentRecord>[]);
}
