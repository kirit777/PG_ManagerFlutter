import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive/hive.dart';
import 'package:pg_manager/core/constants/role_permissions.dart';
import 'package:pg_manager/core/services/firebase_bootstrap_service.dart';
import 'package:pg_manager/core/services/hive_cache_service.dart';
import 'package:pg_manager/core/services/local_storage_service.dart';
import 'package:pg_manager/data/datasources/complaint_local_datasource.dart';
import 'package:pg_manager/data/datasources/dashboard_local_datasource.dart';
import 'package:pg_manager/data/datasources/employee_local_datasource.dart';
import 'package:pg_manager/data/datasources/expense_local_datasource.dart';
import 'package:pg_manager/data/datasources/operations_local_datasource.dart';
import 'package:pg_manager/data/datasources/rent_local_datasource.dart';
import 'package:pg_manager/data/datasources/report_local_datasource.dart';
import 'package:pg_manager/data/datasources/room_local_datasource.dart';
import 'package:pg_manager/data/datasources/tenant_local_datasource.dart';
import 'package:pg_manager/data/models/pg_property_model.dart';
import 'package:pg_manager/data/repositories/complaint_repository_impl.dart';
import 'package:pg_manager/data/repositories/dashboard_repository_impl.dart';
import 'package:pg_manager/data/repositories/employee_repository_impl.dart';
import 'package:pg_manager/data/repositories/expense_repository_impl.dart';
import 'package:pg_manager/data/repositories/operations_repository_impl.dart';
import 'package:pg_manager/data/repositories/rent_repository_impl.dart';
import 'package:pg_manager/data/repositories/report_repository_impl.dart';
import 'package:pg_manager/data/repositories/room_repository_impl.dart';
import 'package:pg_manager/data/repositories/tenant_repository_impl.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/pg_complaint.dart';
import 'package:pg_manager/domain/entities/pg_employee.dart';
import 'package:pg_manager/domain/entities/pg_expense.dart';
import 'package:pg_manager/domain/entities/pg_notice.dart';
import 'package:pg_manager/domain/entities/pg_room.dart';
import 'package:pg_manager/domain/entities/pg_tenant.dart';
import 'package:pg_manager/domain/entities/pg_visitor.dart';
import 'package:pg_manager/domain/entities/rent_record.dart';
import 'package:pg_manager/domain/entities/report_analytics.dart';
import 'package:pg_manager/features/notifications/services/notification_reminder_service.dart';
import 'package:pg_manager/features/payments/services/receipt_pdf_service.dart';
import 'package:pg_manager/features/reports/services/report_export_service.dart';
import 'package:pg_manager/features/settings/services/business_backup_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory tempDir;
  late HiveCacheService cacheService;

  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    tempDir = await Directory.systemTemp.createTemp('pg_manager_e2e_test_');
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

  test('Phase 15 End-to-End Multi-PG Business Lifecycle', () async {
    final now = DateTime.now();
    final monthKey = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final owner = AppUser(
      uid: 'usr_owner_1',
      businessId: 'biz_green_valley',
      fullName: 'Rahul Sharma',
      phone: '+919876543210',
      businessName: 'Green Valley Group',
      role: UserRole.owner,
      isPhoneVerified: true,
      createdAt: now,
      updatedAt: now,
    );

    final firebaseBootstrap = FirebaseBootstrapService();
    final dashboardLocal = DashboardLocalDataSource(cacheService);
    final dashboardRepo = DashboardRepositoryImpl(
      firebaseBootstrap: firebaseBootstrap,
      localDataSource: dashboardLocal,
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
    final expenseRepo = ExpenseRepositoryImpl(
      localDataSource: ExpenseLocalDataSource(cacheService),
    );
    final complaintRepo = ComplaintRepositoryImpl(
      localDataSource: ComplaintLocalDataSource(cacheService),
    );
    final employeeRepo = EmployeeRepositoryImpl(
      localDataSource: EmployeeLocalDataSource(cacheService),
    );
    final opsRepo = OperationsRepositoryImpl(
      localDataSource: OperationsLocalDataSource(cacheService),
    );
    final reportRepo = ReportRepositoryImpl(
      localDataSource: ReportLocalDataSource(cacheService),
    );

    // 1. Seed 2 PG Locations
    final pg1 = PgPropertyModel(
      id: 'prop_green_valley',
      businessId: owner.businessId,
      name: 'Green Valley PG',
      address: 'Whitefield Main Rd',
      city: 'Bengaluru',
      state: 'Karnataka',
      postalCode: '560066',
      contactNumber: '+919876543210',
      totalFloors: 3,
      createdAt: now,
      updatedAt: now,
    );

    final pg2 = PgPropertyModel(
      id: 'prop_sunrise_hostel',
      businessId: owner.businessId,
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

    await dashboardLocal.cacheProperties(
      businessId: owner.businessId,
      properties: [pg1, pg2],
    );

    // 2. Add Rooms & Beds across both PG buildings
    await roomRepo.saveRoom(
      user: owner,
      propertyName: pg1.name,
      room: PgRoom(
        id: '',
        businessId: owner.businessId,
        propertyId: pg1.id,
        roomNumber: '101',
        floor: 1,
        sharingType: RoomSharingType.double,
        isAc: true,
        category: RoomCategory.normal,
        monthlyRent: 7500,
        bedCapacity: 2,
        createdAt: now,
        updatedAt: now,
      ),
    );

    await roomRepo.saveRoom(
      user: owner,
      propertyName: pg2.name,
      room: PgRoom(
        id: '',
        businessId: owner.businessId,
        propertyId: pg2.id,
        roomNumber: '201',
        floor: 2,
        sharingType: RoomSharingType.triple,
        isAc: false,
        category: RoomCategory.normal,
        monthlyRent: 5500,
        bedCapacity: 3,
        createdAt: now,
        updatedAt: now,
      ),
    );

    final pg1Rooms = (await roomRepo.getRoomsWithBeds(
      user: owner,
      propertyId: pg1.id,
    ))
        .valueOrNull!;
    final targetBed = pg1Rooms.first.beds.first;

    // 3. Check-in Tenant Aarav Patel into PG 1, Room 101, Bed 1
    final tenant = (await tenantRepo.saveTenant(
      user: owner,
      localIdDocumentPath: '/private/kyc/aarav_aadhaar.jpg',
      tenant: PgTenant(
        id: '',
        businessId: owner.businessId,
        propertyId: pg1.id,
        propertyName: pg1.name,
        roomId: pg1Rooms.first.room.id,
        roomNumber: '101',
        bedId: targetBed.id,
        bedNumber: targetBed.bedNumber,
        fullName: 'Aarav Patel',
        phone: '9876543210',
        permanentAddress: 'Ahmedabad, Gujarat',
        emergencyContactName: 'Rajesh Patel',
        emergencyContactPhone: '9876500000',
        identityDocType: IdentityDocType.aadhaar,
        identityDocNumber: '123456789012',
        joiningDate: now,
        monthlyRent: 7500,
        securityDeposit: 15000,
        status: TenantStatus.active,
        createdAt: now,
        updatedAt: now,
      ),
    ))
        .valueOrNull!;
    expect(tenant.maskedIdNumber, 'XXXX-XXXX-9012');

    // 4. Generate Monthly Rent (Duplicate-Safe) & Collect Partial + Full Payment
    final generatedCount = (await rentRepo.generateMonthlyRent(
      user: owner,
      billingMonth: monthKey,
    ))
        .valueOrNull!;
    expect(generatedCount, 1);

    final duplicateCount = (await rentRepo.generateMonthlyRent(
      user: owner,
      billingMonth: monthKey,
    ))
        .valueOrNull!;
    expect(duplicateCount, 0);

    final rentInvoice = (await rentRepo.getRentRecords(
      user: owner,
      billingMonth: monthKey,
    ))
        .valueOrNull!
        .first;

    await rentRepo.collectPayment(
      user: owner,
      rentRecordId: rentInvoice.id,
      amount: 4000,
      method: PaymentMethod.upi,
      paymentDate: now,
      referenceNumber: 'UTR998877',
    );
    final settledInvoice = (await rentRepo.collectPayment(
      user: owner,
      rentRecordId: rentInvoice.id,
      amount: 3500,
      method: PaymentMethod.cash,
      paymentDate: now,
    ))
        .valueOrNull!;
    expect(settledInvoice.status, RentStatus.paid);

    final receiptPdf = await ReceiptPdfService.buildRentReceiptBytes(
      businessName: owner.businessName,
      record: settledInvoice,
    );
    expect(receiptPdf.isNotEmpty, isTrue);

    // 5. Record Operational Expense & Pay Staff Salary
    await expenseRepo.saveExpense(
      user: owner,
      expense: PgExpense(
        id: '',
        businessId: owner.businessId,
        propertyId: pg1.id,
        propertyName: pg1.name,
        category: ExpenseCategory.electricity,
        title: 'Monthly Power Bill',
        amount: 2000,
        expenseDate: now,
        monthKey: monthKey,
        paymentMethod: PaymentMethod.upi,
        recordedBy: owner.fullName,
        createdAt: now,
        updatedAt: now,
      ),
    );

    final staff = (await employeeRepo.saveEmployee(
      user: owner,
      employee: PgEmployee(
        id: '',
        businessId: owner.businessId,
        propertyId: pg1.id,
        propertyName: pg1.name,
        fullName: 'Ramesh Kumar',
        phone: '9876512345',
        role: EmployeeRole.watchman,
        shiftTiming: 'Night Shift',
        joiningDate: now,
        monthlySalary: 3000,
        createdAt: now,
        updatedAt: now,
      ),
    ))
        .valueOrNull!;

    await employeeRepo.paySalary(
      user: owner,
      employee: staff,
      salaryMonth: monthKey,
      advancePaid: 500,
      deductions: 0,
      method: PaymentMethod.bankTransfer,
      paidDate: now,
    );

    // 6. Raise & Resolve Maintenance Complaint
    final complaint = (await complaintRepo.saveComplaint(
      user: owner,
      complaint: PgComplaint(
        id: '',
        businessId: owner.businessId,
        propertyId: pg1.id,
        propertyName: pg1.name,
        roomNumber: '101',
        category: ComplaintCategory.plumbing,
        title: 'Tap Leakage',
        description: 'Washbasin tap dripping',
        priority: ComplaintPriority.high,
        status: ComplaintStatus.open,
        createdAt: now,
        updatedAt: now,
      ),
    ))
        .valueOrNull!;

    await complaintRepo.updateComplaintStatus(
      user: owner,
      complaintId: complaint.id,
      status: ComplaintStatus.resolved,
      repairCost: 300,
      resolutionDetails: 'Replaced washer',
    );

    // 7. Publish Notice & Log Visitor
    await opsRepo.saveNotice(
      user: owner,
      notice: PgNotice(
        id: '',
        businessId: owner.businessId,
        title: 'Gate Timing Update',
        message: 'Main gate closes at 10:30 PM.',
        category: NoticeCategory.houseRules,
        publishedBy: owner.fullName,
        createdAt: now,
        updatedAt: now,
      ),
    );

    await opsRepo.logVisitorEntry(
      user: owner,
      visitor: PgVisitor(
        id: '',
        businessId: owner.businessId,
        propertyId: pg1.id,
        propertyName: pg1.name,
        visitorName: 'Karan Mehta',
        visitorPhone: '9876598765',
        purpose: VisitorPurpose.guest,
        roomNumber: '101',
        checkInTime: now,
        loggedBy: owner.fullName,
        createdAt: now,
        updatedAt: now,
      ),
    );

    // 8. Verify Live Dashboard Summary & Financial P&L Report
    final dashSummary = (await dashboardRepo.getDashboardSummary(
      user: owner,
      accessibleProperties: [pg1, pg2],
    ))
        .valueOrNull!;
    expect(dashSummary.totalLocations, 2);
    expect(dashSummary.totalBeds, 5);
    expect(dashSummary.occupiedBeds, 1);
    expect(dashSummary.monthlyCollection, 7500);
    expect(dashSummary.monthlyExpenses, 2000);
    expect(dashSummary.openComplaints, 0);

    final analytics = (await reportRepo.getAnalyticsSummary(
      user: owner,
      period: ReportPeriod.thisMonth,
    ))
        .valueOrNull!;
    // Revenue (7500) - Outflow (2000 expense + 2500 net salary) = 3000 net profit
    expect(analytics.netOperatingProfit, 3000);

    final reportPdf = await ReportExportService.buildPdfReportBytes(
      businessName: owner.businessName,
      locationLabel: 'All Locations',
      summary: analytics,
    );
    expect(reportPdf.isNotEmpty, isTrue);

    // 9. Verify Notifications & Full JSON Backup Export
    final notifService = NotificationReminderService(
      localStorage: LocalStorageService(prefs),
      cacheService: cacheService,
      firebaseBootstrap: firebaseBootstrap,
    );
    final alerts = await notifService.buildOperationalAlerts(user: owner);
    expect(alerts, isEmpty);

    final backupJson = await BusinessBackupService.buildBackupJson(
      cacheService: cacheService,
      user: owner,
    );
    expect(backupJson, contains('Green Valley PG'));
    expect(backupJson, contains('Aarav Patel'));
    expect(backupJson, contains('Gate Timing Update'));
    expect(backupJson, contains('Karan Mehta'));
  });
}
