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
import 'package:pg_manager/data/datasources/complaint_local_datasource.dart';
import 'package:pg_manager/data/repositories/complaint_repository_impl.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/pg_complaint.dart';
import 'package:pg_manager/domain/entities/pg_property.dart';
import 'package:pg_manager/domain/repositories/complaint_repository.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/dashboard/providers/dashboard_provider.dart';
import 'package:pg_manager/features/services/providers/complaint_provider.dart';
import 'package:pg_manager/features/services/screens/services_list_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory tempDir;
  late HiveCacheService cacheService;

  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    tempDir = await Directory.systemTemp.createTemp('pg_manager_srv_test_');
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

  group('ComplaintRepositoryImpl (Ticket Lifecycle & Repair Costs)', () {
    test('creates ticket, assigns employee, adds notes, and resolves ticket',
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

      final repository = ComplaintRepositoryImpl(
        localDataSource: ComplaintLocalDataSource(cacheService),
      );

      // 1. Create Complaint
      final createRes = await repository.saveComplaint(
        user: owner,
        complaint: PgComplaint(
          id: '',
          businessId: 'biz_1',
          propertyId: 'prop_1',
          propertyName: 'Green Valley PG',
          roomNumber: '102',
          category: ComplaintCategory.waterLeakage,
          title: 'Water Leakage',
          description: 'Bathroom tap pipe leaking continuously.',
          priority: ComplaintPriority.high,
          status: ComplaintStatus.open,
          createdAt: now,
          updatedAt: now,
        ),
      );

      expect(createRes.isSuccess, isTrue);
      final created = createRes.valueOrNull!;
      expect(created.status, ComplaintStatus.open);

      // 2. Assign Employee -> transitions to Assigned
      final assignRes = await repository.assignEmployee(
        user: owner,
        complaintId: created.id,
        employeeName: 'Ramesh Kumar',
      );
      expect(assignRes.valueOrNull?.status, ComplaintStatus.assigned);
      expect(assignRes.valueOrNull?.assignedEmployeeName, 'Ramesh Kumar');

      // 3. Add Repair Note
      final noteRes = await repository.addRepairNote(
        user: owner,
        complaintId: created.id,
        note: 'Replaced worn PVC elbow joint.',
      );
      expect(noteRes.valueOrNull?.repairNotes.length, 3);

      // 4. Resolve with Repair Cost -> preserved in history
      final resolveRes = await repository.updateComplaintStatus(
        user: owner,
        complaintId: created.id,
        status: ComplaintStatus.resolved,
        repairCost: 450,
        resolutionDetails: 'Leak fixed and pressure verified.',
      );
      final resolved = resolveRes.valueOrNull!;
      expect(resolved.status, ComplaintStatus.resolved);
      expect(resolved.repairCost, 450);

      final allHistory = (await repository.getComplaints(user: owner)).valueOrNull!;
      expect(allHistory.length, 1);
      expect(allHistory.first.status, ComplaintStatus.resolved);
    });
  });

  group('Phase 09 ServicesListScreen UI', () {
    testWidgets('renders Services & Complaints tabs and priority badges',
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
            complaintRepositoryProvider.overrideWithValue(
              _FakeComplaintRepository(now),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ServicesListScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Services & Complaints'), findsOneWidget);
      expect(find.text('Water Leakage'), findsOneWidget);
      expect(find.text('High'), findsOneWidget);
      expect(find.text('+ Raise Service'), findsOneWidget);

      // Switch to In Progress tab
      await tester.tap(find.textContaining('In Progress'));
      await tester.pumpAndSettle();
      expect(find.text('AC Not Working'), findsOneWidget);
      expect(find.text('Medium'), findsOneWidget);
    });
  });
}

class _FakeComplaintRepository implements ComplaintRepository {
  _FakeComplaintRepository(this._now);

  final DateTime _now;

  @override
  Future<Result<PgComplaint>> addRepairNote({
    required AppUser user,
    required String complaintId,
    required String note,
    String? attachmentPath,
  }) =>
      throw UnimplementedError();

  @override
  Future<Result<PgComplaint>> assignEmployee({
    required AppUser user,
    required String complaintId,
    String? employeeId,
    required String employeeName,
  }) =>
      throw UnimplementedError();

  @override
  Future<Result<List<PgComplaint>>> getComplaints({
    required AppUser user,
    String? propertyId,
  }) async {
    return Success<List<PgComplaint>>([
      PgComplaint(
        id: 'c1',
        businessId: user.businessId,
        propertyId: 'prop_1',
        propertyName: 'Green Valley PG',
        roomNumber: '102',
        category: ComplaintCategory.waterLeakage,
        title: 'Water Leakage',
        description: 'Tap leaking',
        priority: ComplaintPriority.high,
        status: ComplaintStatus.open,
        createdAt: _now,
        updatedAt: _now,
      ),
      PgComplaint(
        id: 'c2',
        businessId: user.businessId,
        propertyId: 'prop_1',
        propertyName: 'Green Valley PG',
        roomNumber: '204',
        category: ComplaintCategory.acNotWorking,
        title: 'AC Not Working',
        description: 'Cooling low',
        priority: ComplaintPriority.medium,
        status: ComplaintStatus.inProgress,
        createdAt: _now,
        updatedAt: _now,
      ),
    ]);
  }

  @override
  Future<Result<PgComplaint>> saveComplaint({
    required AppUser user,
    required PgComplaint complaint,
  }) async =>
      Success<PgComplaint>(complaint);

  @override
  Future<Result<PgComplaint>> updateComplaintStatus({
    required AppUser user,
    required String complaintId,
    required ComplaintStatus status,
    double? repairCost,
    String? resolutionDetails,
    String? note,
  }) =>
      throw UnimplementedError();
}
