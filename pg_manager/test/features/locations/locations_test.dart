import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive/hive.dart';
import 'package:pg_manager/core/constants/role_permissions.dart';
import 'package:pg_manager/core/constants/storage_keys.dart';
import 'package:pg_manager/core/errors/failure.dart';
import 'package:pg_manager/core/services/firebase_bootstrap_service.dart';
import 'package:pg_manager/core/services/hive_cache_service.dart';
import 'package:pg_manager/core/services/local_storage_service.dart';
import 'package:pg_manager/core/theme/app_theme.dart';
import 'package:pg_manager/core/utils/result.dart';
import 'package:pg_manager/data/datasources/location_local_datasource.dart';
import 'package:pg_manager/data/repositories/location_repository_impl.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/pg_property.dart';
import 'package:pg_manager/domain/entities/property_occupancy_stats.dart';
import 'package:pg_manager/domain/repositories/location_repository.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/locations/providers/location_provider.dart';
import 'package:pg_manager/features/locations/screens/locations_list_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory tempDir;
  late HiveCacheService cacheService;

  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    tempDir = await Directory.systemTemp.createTemp('pg_manager_loc_test_');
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

  group('LocationRepositoryImpl (Multi-PG Management & Safety Guards)', () {
    test('creates, edits, blocks unsafe deletion, and safely archives PG',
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

      final localDs = LocationLocalDataSource(cacheService);
      final repository = LocationRepositoryImpl(
        firebaseBootstrap: FirebaseBootstrapService(),
        localDataSource: localDs,
      );

      // 1. Add PG Location
      final saveResult = await repository.saveLocation(
        user: owner,
        property: PgProperty(
          id: '',
          businessId: 'biz_1',
          name: 'Green Valley PG',
          address: 'Whitefield',
          city: 'Bengaluru',
          state: 'Karnataka',
          postalCode: '560066',
          contactNumber: '+919876543210',
          totalFloors: 4,
          pgCategory: PgCategory.coLiving,
          billingDayOfMonth: 5,
          createdAt: now,
          updatedAt: now,
        ),
      );

      expect(saveResult.isSuccess, isTrue);
      final created = saveResult.valueOrNull!;
      expect(created.id, startsWith('prop_'));
      expect(created.billingDayOfMonth, 5);

      // 2. Edit PG Location
      final editResult = await repository.saveLocation(
        user: owner,
        property: created.copyWith(
          name: 'Green Valley Executive PG',
          totalFloors: 5,
        ),
      );
      expect(editResult.isSuccess, isTrue);
      expect(editResult.valueOrNull?.name, 'Green Valley Executive PG');
      expect(editResult.valueOrNull?.totalFloors, 5);

      // 3. Seed an occupied bed and verify deletion is blocked
      final dashBox = cacheService.box(StorageKeys.dashboardBox);
      await dashBox.put(
        'beds_biz_1',
        jsonEncode([
          {
            'id': 'bed_1',
            'propertyId': created.id,
            'status': 'occupied',
          },
        ]),
      );

      final blockedResult = await repository.archiveOrDeleteLocation(
        user: owner,
        propertyId: created.id,
        permanentDelete: true,
      );
      expect(blockedResult.isFailure, isTrue);
      expect(blockedResult.failureOrNull, isA<ValidationFailure>());

      // 4. Vacate bed and safely archive PG
      await dashBox.put(
        'beds_biz_1',
        jsonEncode([
          {
            'id': 'bed_1',
            'propertyId': created.id,
            'status': 'available',
          },
        ]),
      );

      final archiveResult = await repository.archiveOrDeleteLocation(
        user: owner,
        propertyId: created.id,
        permanentDelete: false,
      );
      expect(archiveResult.isSuccess, isTrue);

      final remaining = await repository.getLocationsWithStats(user: owner);
      expect(remaining.valueOrNull, isEmpty);
    });
  });

  group('Phase 05 Locations UI', () {
    testWidgets('renders PG Locations list with occupancy rings and search',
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

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            localStorageServiceProvider.overrideWithValue(
              LocalStorageService(prefs),
            ),
            currentUserProvider.overrideWithValue(owner),
            locationRepositoryProvider.overrideWithValue(
              _FakeLocationRepository(now),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const LocationsListScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('PG Locations'), findsOneWidget);
      expect(find.text('Green Valley PG'), findsOneWidget);
      expect(find.text('Sunrise Hostel'), findsOneWidget);
      expect(find.text('88%'), findsOneWidget);
      expect(find.text('75%'), findsOneWidget);
      expect(find.text('+ Add Location'), findsOneWidget);

      // Search filtering
      await tester.enterText(find.byType(TextField), 'Sunrise');
      await tester.pumpAndSettle();

      expect(find.text('Sunrise Hostel'), findsOneWidget);
      expect(find.text('Green Valley PG'), findsNothing);
    });
  });
}

class _FakeLocationRepository implements LocationRepository {
  _FakeLocationRepository(this._now);

  final DateTime _now;

  @override
  Future<Result<void>> archiveOrDeleteLocation({
    required AppUser user,
    required String propertyId,
    required bool permanentDelete,
  }) async =>
      const Success<void>(null);

  @override
  Future<Result<List<PropertyOccupancyStats>>> getLocationsWithStats({
    required AppUser user,
  }) async {
    return Success<List<PropertyOccupancyStats>>([
      PropertyOccupancyStats(
        property: PgProperty(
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
        totalRooms: 10,
        totalBeds: 32,
        occupiedBeds: 28,
      ),
      PropertyOccupancyStats(
        property: PgProperty(
          id: 'prop_2',
          businessId: user.businessId,
          name: 'Sunrise Hostel',
          address: 'Marathahalli',
          city: 'Bengaluru',
          state: 'Karnataka',
          postalCode: '560037',
          contactNumber: '+919876543210',
          totalFloors: 2,
          pgCategory: PgCategory.girls,
          createdAt: _now,
          updatedAt: _now,
        ),
        totalRooms: 8,
        totalBeds: 24,
        occupiedBeds: 18,
      ),
    ]);
  }

  @override
  Future<Result<PgProperty>> saveLocation({
    required AppUser user,
    required PgProperty property,
    String? localImagePath,
  }) async =>
      Success<PgProperty>(property);
}
