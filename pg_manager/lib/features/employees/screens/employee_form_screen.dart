import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';
import 'package:pg_manager/core/utils/formatters.dart';
import 'package:pg_manager/core/utils/validators.dart';
import 'package:pg_manager/core/widgets/widgets.dart';
import 'package:pg_manager/domain/entities/pg_employee.dart';
import 'package:pg_manager/domain/entities/pg_property.dart';
import 'package:pg_manager/domain/entities/pg_tenant.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/dashboard/providers/dashboard_provider.dart';
import 'package:pg_manager/features/employees/providers/employee_provider.dart';
import 'package:pg_manager/features/settings/widgets/region_picker_widgets.dart';

class EmployeeFormScreen extends ConsumerStatefulWidget {
  const EmployeeFormScreen({
    super.key,
    this.employeeId,
  });

  final String? employeeId;

  bool get isEditing => employeeId != null && employeeId!.isNotEmpty;

  @override
  ConsumerState<EmployeeFormScreen> createState() => _EmployeeFormScreenState();
}

class _EmployeeFormScreenState extends ConsumerState<EmployeeFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _stateController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _salaryController =
      TextEditingController(text: '14000');
  final TextEditingController _idNumberController = TextEditingController();
  final TextEditingController _emergencyNameController =
      TextEditingController();
  final TextEditingController _emergencyPhoneController =
      TextEditingController();

  String? _selectedPropertyId;
  EmployeeRole _role = EmployeeRole.watchman;
  String _shiftTiming = 'Day Shift';
  IdentityDocType _docType = IdentityDocType.aadhaar;
  DateTime _joiningDate = DateTime.now();
  bool _isActive = true;
  PgEmployee? _originalEmployee;
  bool _isSaving = false;
  bool _hydrated = false;

  static const List<String> _shifts = [
    'Day Shift',
    'Night Shift',
    'General Shift',
    'Full-Time Live-In',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _stateController.dispose();
    _cityController.dispose();
    _addressController.dispose();
    _salaryController.dispose();
    _idNumberController.dispose();
    _emergencyNameController.dispose();
    _emergencyPhoneController.dispose();
    super.dispose();
  }

  void _hydrate(List<PgProperty> properties) {
    if (_hydrated) return;

    if (widget.isEditing) {
      final existing = ref.read(employeeByIdProvider(widget.employeeId!));
      if (existing != null) {
        _originalEmployee = existing;
        _selectedPropertyId = existing.propertyId;
        _nameController.text = existing.fullName;
        _phoneController.text = existing.phone;
        _emailController.text = existing.email ?? '';
        _addressController.text = existing.address ?? '';
        _salaryController.text = existing.monthlySalary.toStringAsFixed(0);
        _idNumberController.text = existing.identityDocNumber;
        _emergencyNameController.text = existing.emergencyContactName ?? '';
        _emergencyPhoneController.text = existing.emergencyContactPhone ?? '';
        _role = existing.role;
        _shiftTiming = _shifts.contains(existing.shiftTiming)
            ? existing.shiftTiming
            : _shifts.first;
        _docType = existing.identityDocType;
        _joiningDate = existing.joiningDate;
        _isActive = existing.isActive;
        _hydrated = true;
        return;
      }
    }

    final globalPropId = ref.read(selectedPropertyIdProvider);
    if (globalPropId != null &&
        properties.any((p) => p.id == globalPropId)) {
      _selectedPropertyId = globalPropId;
    } else if (properties.isNotEmpty) {
      _selectedPropertyId = properties.first.id;
    }
    _hydrated = true;
  }

  Future<void> _submit(List<PgProperty> properties) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_selectedPropertyId == null || _selectedPropertyId!.isEmpty) {
      PgFeedback.showWarning(context, 'Please select an assigned PG location.');
      return;
    }

    final user = ref.read(currentUserProvider);
    if (user == null) return;

    final prop = properties.firstWhere(
      (p) => p.id == _selectedPropertyId,
      orElse: () => properties.first,
    );

    final regionParts = [
      _addressController.text.trim(),
      _cityController.text.trim(),
      _stateController.text.trim(),
    ].where((s) => s.isNotEmpty).join(', ');

    final now = DateTime.now();
    final employee = PgEmployee(
      id: _originalEmployee?.id ?? '',
      businessId: user.businessId,
      propertyId: prop.id,
      propertyName: prop.name,
      fullName: _nameController.text.trim(),
      phone: _phoneController.text.trim(),
      email: _emailController.text.trim(),
      address: regionParts,
      role: _role,
      shiftTiming: _shiftTiming,
      joiningDate: _joiningDate,
      monthlySalary: double.tryParse(_salaryController.text.trim()) ?? 0,
      identityDocType: _docType,
      identityDocNumber: _idNumberController.text.trim(),
      emergencyContactName: _emergencyNameController.text.trim(),
      emergencyContactPhone: _emergencyPhoneController.text.trim(),
      isActive: _isActive,
      createdAt: _originalEmployee?.createdAt ?? now,
      updatedAt: now,
    );

    setState(() => _isSaving = true);
    final failure = await ref
        .read(employeeMutationControllerProvider)
        .saveEmployee(employee);

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (failure != null) {
      PgFeedback.showError(context, failure.message);
      return;
    }

    PgFeedback.showSuccess(
      context,
      widget.isEditing
          ? 'Employee details updated.'
          : '${employee.fullName} added to staff directory.',
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final properties = ref.watch(accessiblePropertiesProvider).valueOrNull ??
        const <PgProperty>[];

    _hydrate(properties);

    return Scaffold(
      appBar: PgAppBar(
        title: widget.isEditing ? 'Edit Employee' : 'Add Employee',
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: AppSpacing.screenPadding,
            children: [
              PgCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Staff Profile & Role',
                      style: textTheme.titleMedium?.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    PgTextField(
                      label: 'Full Name',
                      controller: _nameController,
                      hintText: 'Ramesh Kumar',
                      prefixIcon: Icons.person_outline_rounded,
                      validator: (v) => AppValidators.requiredField(
                        v,
                        fieldName: 'Employee name',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    PgTextField(
                      label: 'Mobile Number',
                      controller: _phoneController,
                      hintText: '9876543210',
                      prefixIcon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(10),
                      ],
                      validator: AppValidators.mobileNumber,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text('Staff Role', style: textTheme.titleSmall),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: EmployeeRole.values.map((role) {
                        final selected = _role == role;
                        return ChoiceChip(
                          label: Text(role.label),
                          selected: selected,
                          selectedColor: colors.softPurple,
                          labelStyle: textTheme.labelMedium?.copyWith(
                            color: selected
                                ? colors.primary
                                : colors.textSecondary,
                          ),
                          onSelected: (_) => setState(() => _role = role),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text('Assigned PG Location', style: textTheme.titleSmall),
                    const SizedBox(height: AppSpacing.xs),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedPropertyId,
                      items: properties
                          .map(
                            (p) => DropdownMenuItem<String>(
                              value: p.id,
                              child: Text(p.name),
                            ),
                          )
                          .toList(),
                      onChanged: (val) =>
                          setState(() => _selectedPropertyId = val),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text('Shift Timing', style: textTheme.titleSmall),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: _shifts.map((shift) {
                        final selected = _shiftTiming == shift;
                        return ChoiceChip(
                          label: Text(shift),
                          selected: selected,
                          selectedColor: colors.softPurple,
                          labelStyle: textTheme.labelMedium?.copyWith(
                            color: selected
                                ? colors.primary
                                : colors.textSecondary,
                          ),
                          onSelected: (_) =>
                              setState(() => _shiftTiming = shift),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              PgCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Compensation & Onboarding',
                      style: textTheme.titleMedium?.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: PgTextField(
                            label: 'Monthly Salary',
                            controller: _salaryController,
                            keyboardType: TextInputType.number,
                            validator: (v) => AppValidators.positiveAmount(
                              v,
                              fieldName: 'Monthly salary',
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: PgTextField(
                            label: 'Joining Date',
                            controller: TextEditingController(
                              text: AppFormatters.date(_joiningDate),
                            ),
                            readOnly: true,
                            onTap: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: _joiningDate,
                                firstDate: DateTime(2015),
                                lastDate:
                                    DateTime.now().add(const Duration(days: 60)),
                              );
                              if (picked != null) {
                                setState(() => _joiningDate = picked);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    PgTextField(
                      label: 'Identity ID Number (Optional)',
                      controller: _idNumberController,
                      hintText: 'Aadhaar / Voter ID number',
                      prefixIcon: Icons.badge_outlined,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    RegionStateCityFields(
                      stateController: _stateController,
                      cityController: _cityController,
                      showCountryHeader: false,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    PgTextField(
                      label: 'Street / Locality (Optional)',
                      controller: _addressController,
                      hintText: 'Street or village name',
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: PgTextField(
                            label: 'Emergency Contact',
                            controller: _emergencyNameController,
                            hintText: 'Family contact name',
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: PgTextField(
                            label: 'Emergency Phone',
                            controller: _emergencyPhoneController,
                            hintText: '9876500000',
                            keyboardType: TextInputType.phone,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(10),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        'Active Staff Member',
                        style: textTheme.titleSmall,
                      ),
                      value: _isActive,
                      activeTrackColor: colors.primary,
                      onChanged: (val) => setState(() => _isActive = val),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              PgPrimaryButton(
                label: widget.isEditing ? 'Save Changes' : 'Save Employee',
                icon: Icons.check_rounded,
                isLoading: _isSaving,
                onPressed: () => _submit(properties),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
