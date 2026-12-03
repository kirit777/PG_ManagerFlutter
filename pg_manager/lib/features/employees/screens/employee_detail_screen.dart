import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pg_manager/core/constants/role_permissions.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';
import 'package:pg_manager/core/utils/formatters.dart';
import 'package:pg_manager/core/utils/validators.dart';
import 'package:pg_manager/core/widgets/widgets.dart';
import 'package:pg_manager/domain/entities/pg_employee.dart';
import 'package:pg_manager/domain/entities/rent_record.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/employees/providers/employee_provider.dart';
import 'package:pg_manager/features/employees/services/salary_slip_pdf_service.dart';
import 'package:pg_manager/presentation/routes/app_routes.dart';
import 'package:url_launcher/url_launcher.dart';

enum _EmployeeTab {
  profile('Profile'),
  attendance('Attendance'),
  salary('Salary & Payroll');

  const _EmployeeTab(this.label);
  final String label;
}

class EmployeeDetailScreen extends ConsumerStatefulWidget {
  const EmployeeDetailScreen({
    required this.employeeId,
    super.key,
  });

  final String employeeId;

  @override
  ConsumerState<EmployeeDetailScreen> createState() =>
      _EmployeeDetailScreenState();
}

class _EmployeeDetailScreenState extends ConsumerState<EmployeeDetailScreen> {
  _EmployeeTab _activeTab = _EmployeeTab.profile;
  DateTime _selectedAttendanceDate = DateTime.now();

  Future<void> _callEmployee(PgEmployee employee) async {
    final uri = Uri(scheme: 'tel', path: employee.phone);
    final ok = await launchUrl(uri);
    if (!ok && mounted) {
      PgFeedback.showWarning(context, 'Unable to open phone dialer.');
    }
  }

  Future<void> _showPaySalarySheet(PgEmployee employee) async {
    final now = DateTime.now();
    final defaultMonth =
        '${now.year}-${now.month.toString().padLeft(2, '0')}';

    final formKey = GlobalKey<FormState>();
    final monthController = TextEditingController(text: defaultMonth);
    final advanceController = TextEditingController(text: '0');
    final deductionsController = TextEditingController(text: '0');
    final notesController = TextEditingController();
    var method = PaymentMethod.bankTransfer;
    final paidDate = now;
    var isSaving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final colors = context.colors;
            final textTheme = Theme.of(context).textTheme;
            final advance =
                double.tryParse(advanceController.text.trim()) ?? 0;
            final deductions =
                double.tryParse(deductionsController.text.trim()) ?? 0;
            final netPayable = (employee.monthlySalary - advance - deductions)
                .clamp(0.0, double.infinity);

            return Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.md,
                0,
                AppSpacing.md,
                MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
              ),
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Process Salary • ${employee.fullName}',
                        style: textTheme.titleLarge,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Base Salary: ${AppFormatters.currency(employee.monthlySalary)} • Net Payable: ${AppFormatters.currency(netPayable)}',
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      PgTextField(
                        label: 'Salary Month (YYYY-MM)',
                        controller: monthController,
                        validator: (v) => AppValidators.requiredField(
                          v,
                          fieldName: 'Salary month',
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          Expanded(
                            child: PgTextField(
                              label: 'Advance Paid (₹)',
                              controller: advanceController,
                              keyboardType: TextInputType.number,
                              onChanged: (_) => setModalState(() {}),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: PgTextField(
                              label: 'Deductions (₹)',
                              controller: deductionsController,
                              keyboardType: TextInputType.number,
                              onChanged: (_) => setModalState(() {}),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text('Payment Mode', style: textTheme.titleSmall),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.xs,
                        children: [
                          PaymentMethod.bankTransfer,
                          PaymentMethod.upi,
                          PaymentMethod.cash,
                        ].map((m) {
                          final selected = method == m;
                          return ChoiceChip(
                            label: Text(m.label),
                            selected: selected,
                            selectedColor: colors.softPurple,
                            labelStyle: textTheme.labelMedium?.copyWith(
                              color: selected
                                  ? colors.primary
                                  : colors.textSecondary,
                            ),
                            onSelected: (_) => setModalState(() => method = m),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      PgTextField(
                        label: 'Payroll Notes (Optional)',
                        controller: notesController,
                        hintText: 'Monthly salary settlement...',
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      PgPrimaryButton(
                        label:
                            'Pay Net Salary (${AppFormatters.currency(netPayable)})',
                        icon: Icons.check_circle_outline_rounded,
                        isLoading: isSaving,
                        onPressed: () async {
                          if (!(formKey.currentState?.validate() ?? false)) {
                            return;
                          }
                          setModalState(() => isSaving = true);
                          final failure = await ref
                              .read(employeeMutationControllerProvider)
                              .paySalary(
                                employee: employee,
                                salaryMonth: monthController.text.trim(),
                                advancePaid: advance,
                                deductions: deductions,
                                method: method,
                                paidDate: paidDate,
                                notes: notesController.text,
                              );

                          if (!sheetContext.mounted) return;
                          setModalState(() => isSaving = false);

                          if (failure != null) {
                            PgFeedback.showError(sheetContext, failure.message);
                            return;
                          }
                          Navigator.of(sheetContext).pop();
                          PgFeedback.showSuccess(
                            context,
                            'Salary paid to ${employee.fullName}.',
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final user = ref.watch(currentUserProvider);
    final employee = ref.watch(employeeByIdProvider(widget.employeeId));

    if (employee == null) {
      return Scaffold(
        appBar: const PgAppBar(title: 'Employee Details'),
        body: PgEmptyState(
          icon: Icons.badge_outlined,
          title: 'Employee Not Found',
          message: 'This staff record could not be loaded.',
          actionLabel: 'Back to Employees',
          onAction: () => context.pop(),
        ),
      );
    }

    final canManage =
        user?.hasPermission(AppPermission.manageEmployeesAndSalaries) ?? false;

    return Scaffold(
      appBar: PgAppBar(
        title: 'Employee Details',
        actions: [
          if (canManage)
            IconButton(
              tooltip: 'Edit Employee',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () =>
                  context.push(AppRoutes.editEmployeePath(employee.id)),
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            PgCard(
              child: Row(
                children: [
                  PgAvatar(name: employee.fullName, radius: 28),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                employee.fullName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.titleLarge,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            PgStatusBadge(
                              label: employee.isActive ? 'Active' : 'Inactive',
                              tone: employee.isActive
                                  ? PgBadgeTone.success
                                  : PgBadgeTone.neutral,
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${employee.role.label} • ${employee.propertyName}',
                          style: textTheme.bodySmall,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${AppFormatters.currency(employee.monthlySalary)} / month • ${employee.shiftTiming}',
                          style: textTheme.labelSmall?.copyWith(
                            color: colors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Call Staff',
                    icon: Icon(Icons.call_outlined, color: colors.primary),
                    onPressed: () => _callEmployee(employee),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: _EmployeeTab.values.map((tab) {
                final selected = tab == _activeTab;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: tab != _EmployeeTab.salary ? AppSpacing.xs : 0,
                    ),
                    child: InkWell(
                      onTap: () => setState(() => _activeTab = tab),
                      borderRadius: AppRadius.pillAll,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: selected ? colors.primary : colors.surface,
                          borderRadius: AppRadius.pillAll,
                          border: Border.all(
                            color: selected ? colors.primary : colors.border,
                          ),
                        ),
                        child: Text(
                          tab.label,
                          textAlign: TextAlign.center,
                          style: textTheme.labelMedium?.copyWith(
                            color: selected
                                ? Colors.white
                                : colors.textSecondary,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: AppSpacing.md),
            switch (_activeTab) {
              _EmployeeTab.profile => _buildProfileTab(employee),
              _EmployeeTab.attendance =>
                _buildAttendanceTab(employee, canManage: canManage),
              _EmployeeTab.salary => _buildSalaryTab(
                  employee,
                  canManage: canManage,
                  businessName: user?.businessName ?? 'PG Manager',
                ),
            },
          ],
        ),
      ),
    );
  }

  Widget _buildProfileTab(PgEmployee employee) {
    final textTheme = Theme.of(context).textTheme;
    return PgCard(
      child: Column(
        children: [
          _LineItem(
            label: 'Mobile Number',
            value: AppFormatters.phone(employee.phone),
          ),
          const SizedBox(height: AppSpacing.sm),
          _LineItem(label: 'Role', value: employee.role.label),
          const SizedBox(height: AppSpacing.sm),
          _LineItem(label: 'Assigned PG', value: employee.propertyName),
          const SizedBox(height: AppSpacing.sm),
          _LineItem(label: 'Shift Timing', value: employee.shiftTiming),
          const SizedBox(height: AppSpacing.sm),
          _LineItem(
            label: 'Joining Date',
            value: AppFormatters.date(employee.joiningDate),
          ),
          const SizedBox(height: AppSpacing.sm),
          _LineItem(label: 'Identity ID', value: employee.maskedIdNumber),
          if (employee.address != null && employee.address!.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            _LineItem(label: 'Address', value: employee.address!),
          ],
          if (employee.emergencyContactName != null) ...[
            const SizedBox(height: AppSpacing.sm),
            _LineItem(
              label: 'Emergency Contact',
              value:
                  '${employee.emergencyContactName} ${employee.emergencyContactPhone ?? ''}',
              style: textTheme.titleSmall,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAttendanceTab(
    PgEmployee employee, {
    required bool canManage,
  }) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final attendanceAsync = ref.watch(employeeAttendanceProvider(employee.id));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (canManage)
          PgCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Mark Daily Attendance', style: textTheme.titleMedium),
                    TextButton.icon(
                      icon: const Icon(Icons.calendar_today_outlined, size: 16),
                      label: Text(AppFormatters.date(_selectedAttendanceDate)),
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _selectedAttendanceDate,
                          firstDate: employee.joiningDate,
                          lastDate: DateTime.now(),
                        );
                        if (picked != null) {
                          setState(() => _selectedAttendanceDate = picked);
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: AttendanceStatus.values.map((st) {
                    return ActionChip(
                      label: Text(st.label),
                      backgroundColor: colors.softPurple,
                      labelStyle: textTheme.labelMedium?.copyWith(
                        color: colors.primary,
                      ),
                      onPressed: () async {
                        final failure = await ref
                            .read(employeeMutationControllerProvider)
                            .markAttendance(
                              employeeId: employee.id,
                              date: _selectedAttendanceDate,
                              status: st,
                            );
                        if (!mounted) return;
                        if (failure != null) {
                          PgFeedback.showError(context, failure.message);
                        } else {
                          PgFeedback.showSuccess(
                            context,
                            'Marked ${st.label} for ${AppFormatters.date(_selectedAttendanceDate)}.',
                          );
                        }
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        const SizedBox(height: AppSpacing.md),
        attendanceAsync.when(
          loading: () => const PgLoadingState(),
          error: (e, _) => PgErrorState(message: e.toString()),
          data: (entries) {
            if (entries.isEmpty) {
              return const PgCard(
                child: PgEmptyState(
                  icon: Icons.event_available_outlined,
                  title: 'No Attendance Logs Yet',
                  message: 'Use the controls above to record daily attendance.',
                ),
              );
            }

            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: entries.length,
              separatorBuilder: (_, __) =>
                  const SizedBox(height: AppSpacing.xs),
              itemBuilder: (context, index) {
                final item = entries[index];
                final tone = switch (item.status) {
                  AttendanceStatus.present => PgBadgeTone.success,
                  AttendanceStatus.halfDay => PgBadgeTone.warning,
                  AttendanceStatus.onLeave => PgBadgeTone.primary,
                  AttendanceStatus.absent => PgBadgeTone.error,
                };
                return PgCard(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        AppFormatters.date(item.date),
                        style: textTheme.titleSmall,
                      ),
                      PgStatusBadge(label: item.status.label, tone: tone),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }

  Widget _buildSalaryTab(
    PgEmployee employee, {
    required bool canManage,
    required String businessName,
  }) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final salaryAsync = ref.watch(employeeSalaryRecordsProvider(employee.id));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (canManage) ...[
          PgPrimaryButton(
            label: 'Pay Monthly Salary',
            icon: Icons.payments_outlined,
            onPressed: () => _showPaySalarySheet(employee),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        salaryAsync.when(
          loading: () => const PgLoadingState(),
          error: (e, _) => PgErrorState(message: e.toString()),
          data: (records) {
            if (records.isEmpty) {
              return const PgCard(
                child: PgEmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: 'No Salary Slips Yet',
                  message:
                      'Processed monthly salaries, advances, and downloadable PDF salary slips will appear here.',
                ),
              );
            }

            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: records.length,
              separatorBuilder: (_, __) =>
                  const SizedBox(height: AppSpacing.xs),
              itemBuilder: (context, index) {
                final rec = records[index];
                return PgCard(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Salary • ${rec.salaryMonth}',
                              style: textTheme.titleSmall,
                            ),
                            Text(
                              'Paid: ${AppFormatters.currency(rec.paidAmount)} • ${rec.paymentMethod?.label ?? 'Recorded'}',
                              style: textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Share PDF Salary Slip',
                        icon: Icon(
                          Icons.picture_as_pdf_outlined,
                          color: colors.primary,
                        ),
                        onPressed: () => SalarySlipPdfService.shareSalarySlip(
                          businessName: businessName,
                          record: rec,
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}

class _LineItem extends StatelessWidget {
  const _LineItem({
    required this.label,
    required this.value,
    this.style,
  });

  final String label;
  final String value;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: textTheme.bodyMedium),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: style ?? textTheme.titleSmall,
          ),
        ),
      ],
    );
  }
}
