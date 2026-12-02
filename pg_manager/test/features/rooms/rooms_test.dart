import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive/hive.dart';
import 'package:pg_manager/core/constants/role_permissions.dart';
import 'package:pg_manager/core/errors/failure.dart';
import 'package:pg_manager/core/services/hive_cache_service.dart';
import 'package:pg_manager/core/services/local_storage_service.dart';
import 'package:pg_manager/core/theme/app_theme.dart';
import 'package:pg_manager/core/utils/result.dart';
import 'package:pg_manager/data/datasources/room_local_datasource.dart';
import 'package:pg_manager/data/repositories/room_repository_impl.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/pg_bed.dart';
import 'package:pg_manager/domain/entities/pg_property.dart';
import 'package:pg_manager/domain/entities/pg_room.dart';
import 'package:pg_manager/domain/entities/room_bed_history.dart';
import 'package:pg_manager/domain/repositories/room_repository.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/dashboard/providers/dashboard_provider.dart';
import 'package:pg_manager/features/rooms/providers/room_provider.dart';
import 'package:pg_manager/features/rooms/screens/rooms_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory tempDir;
  late HiveCacheService cacheService;

  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    tempDir = await Directory.systemTemp.createTemp('pg_manager_rooms_test_');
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

  group('RoomRepositoryImpl (Beds, Transfers, Safety Guards & History)', () {
    test('creates room with beds, transfers tenant, and blocks unsafe deletion',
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

      final repository = RoomRepositoryImpl(
        localDataSource: RoomLocalDataSource(cacheService),
      );

      // 1. Create Room 101 (Double Sharing -> 2 beds) and Room 102 (Single -> 1 bed)
      final r101Res = await repository.saveRoom(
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
          category: RoomCategory.premium,
          monthlyRent: 7000,
          bedCapacity: 2,
          createdAt: now,
          updatedAt: now,
        ),
      );
      expect(r101Res.isSuccess, isTrue);

      final r102Res = await repository.saveRoom(
        user: owner,
        propertyName: 'Green Valley PG',
        room: PgRoom(
          id: '',
          businessId: 'biz_1',
          propertyId: 'prop_1',
          roomNumber: '102',
          floor: 1,
          sharingType: RoomSharingType.single,
          isAc: false,
          category: RoomCategory.normal,
          monthlyRent: 8500,
          bedCapacity: 1,
          createdAt: now,
          updatedAt: now,
        ),
      );
      expect(r102Res.isSuccess, isTrue);

      var allRooms = (await repository.getRoomsWithBeds(
        user: owner,
        propertyId: 'prop_1',
      ))
          .valueOrNull!;
      expect(allRooms.length, 2);
      expect(allRooms[0].beds.length, 2);
      expect(allRooms[1].beds.length, 1);

      final room101 = allRooms[0];
      final room102 = allRooms[1];
      final bed101A = room101.beds.first;
      final bed102A = room102.beds.first;

      // 2. Assign tenant to Bed 1 in Room 101
      final assignRes = await repository.assignTenantToBed(
        user: owner,
        bedId: bed101A.id,
        tenantId: 'ten_1',
        tenantName: 'Aarav Patel',
        propertyName: 'Green Valley PG',
        tenantPhone: '9876543210',
      );
      expect(assignRes.isSuccess, isTrue);

      // 3. Verify unsafe bed removal & unsafe room deletion are blocked
      final removeOccupiedBedRes = await repository.removeBedSafely(
        user: owner,
        bedId: bed101A.id,
        propertyName: 'Green Valley PG',
      );
      expect(removeOccupiedBedRes.isFailure, isTrue);
      expect(removeOccupiedBedRes.failureOrNull, isA<ValidationFailure>());

      final deleteOccupiedRoomRes = await repository.archiveOrDeleteRoom(
        user: owner,
        roomId: room101.room.id,
        propertyName: 'Green Valley PG',
        permanentDelete: true,
      );
      expect(deleteOccupiedRoomRes.isFailure, isTrue);
      expect(deleteOccupiedRoomRes.failureOrNull, isA<ValidationFailure>());

      // 4. Transfer Aarav Patel from Room 101 Bed 1 -> Room 102 Bed 1
      final transferRes = await repository.transferTenantBetweenBeds(
        user: owner,
        sourceBedId: bed101A.id,
        targetBedId: bed102A.id,
        propertyName: 'Green Valley PG',
      );
      expect(transferRes.isSuccess, isTrue);

      allRooms = (await repository.getRoomsWithBeds(
        user: owner,
        propertyId: 'prop_1',
      ))
          .valueOrNull!;
      expect(allRooms[0].occupiedBeds, 0);
      expect(allRooms[1].occupiedBeds, 1);
      expect(allRooms[1].beds.first.tenantName, 'Aarav Patel');

      // 5. Verify history entries were recorded for Room 101
      final history = (await repository.getRoomHistory(
        user: owner,
        roomId: room101.room.id,
      ))
          .valueOrNull!;
      expect(history.length, greaterThanOrEqualTo(3));
    });
  });

  group('Phase 06 Rooms & Beds UI', () {
    testWidgets('renders Rooms list, filter chips, and view tabs',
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
            roomRepositoryProvider.overrideWithValue(
              _FakeRoomRepository(now),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const RoomsScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Room 101'), findsOneWidget);
      expect(find.text('Room 102'), findsOneWidget);
      expect(find.text('Full'), findsOneWidget);
      expect(find.text('Available'), findsWidgets);
      expect(find.text('+ Add Room'), findsOneWidget);

      // Switch to Beds tab
      await tester.tap(find.text('Beds'));
      await tester.pumpAndSettle();
      expect(find.text('Room 101 • Bed 1'), findsOneWidget);
    });
  });
}

class _FakeRoomRepository implements RoomRepository {
  _FakeRoomRepository(this._now);

  final DateTime _now;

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
  }) async {
    final r1 = PgRoom(
      id: 'r1',
      businessId: user.businessId,
      propertyId: 'prop_1',
      roomNumber: '101',
      floor: 1,
      sharingType: RoomSharingType.double,
      isAc: true,
      category: RoomCategory.normal,
      monthlyRent: 6500,
      bedCapacity: 2,
      createdAt: _now,
      updatedAt: _now,
    );
    final r2 = PgRoom(
      id: 'r2',
      businessId: user.businessId,
      propertyId: 'prop_1',
      roomNumber: '102',
      floor: 1,
      sharingType: RoomSharingType.double,
      isAc: false,
      category: RoomCategory.normal,
      monthlyRent: 5500,
      bedCapacity: 2,
      createdAt: _now,
      updatedAt: _now,
    );

    return Success<List<RoomWithBeds>>([
      RoomWithBeds(
        room: r1,
        beds: [
          PgBed(
            id: 'b1',
            businessId: user.businessId,
            propertyId: 'prop_1',
            roomId: 'r1',
            roomNumber: '101',
            bedNumber: 'Bed 1',
            monthlyRent: 6500,
            status: BedStatus.occupied,
            tenantName: 'Aarav Patel',
            createdAt: _now,
            updatedAt: _now,
          ),
          PgBed(
            id: 'b2',
            businessId: user.businessId,
            propertyId: 'prop_1',
            roomId: 'r1',
            roomNumber: '101',
            bedNumber: 'Bed 2',
            monthlyRent: 6500,
            status: BedStatus.occupied,
            tenantName: 'Rohan Verma',
            createdAt: _now,
            updatedAt: _now,
          ),
        ],
      ),
      RoomWithBeds(
        room: r2,
        beds: [
          PgBed(
            id: 'b3',
            businessId: user.businessId,
            propertyId: 'prop_1',
            roomId: 'r2',
            roomNumber: '102',
            bedNumber: 'Bed 1',
            monthlyRent: 5500,
            status: BedStatus.available,
            createdAt: _now,
            updatedAt: _now,
          ),
        ],
      ),
    ]);
  }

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
