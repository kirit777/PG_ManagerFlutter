import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';
import 'package:pg_manager/core/utils/formatters.dart';
import 'package:pg_manager/core/utils/validators.dart';
import 'package:pg_manager/core/widgets/widgets.dart';
import 'package:pg_manager/domain/entities/pg_bed.dart';
import 'package:pg_manager/domain/entities/pg_property.dart';
import 'package:pg_manager/domain/entities/pg_room.dart';
import 'package:pg_manager/domain/entities/pg_tenant.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/dashboard/providers/dashboard_provider.dart';
import 'package:pg_manager/features/rooms/providers/room_provider.dart';
import 'package:pg_manager/features/tenants/providers/tenant_provider.dart';

class TenantFormScreen extends ConsumerStatefulWidget {
  const TenantFormScreen({
    super.key,
    this.tenantId,
  });

  final String? tenantId;

  bool get isEditing => tenantId != null && tenantId!.isNotEmpty;

  @override
  ConsumerState<TenantFormScreen> createState() => _TenantFormScreenState();
}

class _TenantFormScreenState extends ConsumerState<TenantFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final ImagePicker _picker = ImagePicker();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _emergencyNameController =
      TextEditingController();
  final TextEditingController _emergencyPhoneController =
      TextEditingController();
  final TextEditingController _guardianNameController = TextEditingController();
  final TextEditingController _guardianPhoneController =
      TextEditingController();
  final TextEditingController _guardianRelationController =
      TextEditingController();
  final TextEditingController _idNumberController = TextEditingController();
  final TextEditingController _rentController =
      TextEditingController(text: '6500');
  final TextEditingController _depositController =
      TextEditingController(text: '10000');
  final TextEditingController _agreementNotesController =
      TextEditingController();

  String? _selectedPropertyId;
  String? _selectedRoomId;
  String? _selectedBedId;
  IdentityDocType _docType = IdentityDocType.aadhaar;
  PoliceVerificationStatus _policeStatus =
      PoliceVerificationStatus.notStarted;
  DateTime? _dob;
  DateTime _joiningDate = DateTime.now();
  DateTime? _expectedLeavingDate;
  String? _localPhotoPath;
  String? _localIdDocPath;
  PgTenant? _originalTenant;
  bool _isSaving = false;
  bool _hydrated = false;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _emergencyNameController.dispose();
    _emergencyPhoneController.dispose();
    _guardianNameController.dispose();
    _guardianPhoneController.dispose();
    _guardianRelationController.dispose();
    _idNumberController.dispose();
    _rentController.dispose();
    _depositController.dispose();
    _agreementNotesController.dispose();
    super.dispose();
  }

  void _hydrate(
    List<PgProperty> properties,
    List<RoomWithBeds> allRooms,
  ) {
    if (_hydrated) return;

    if (widget.isEditing) {
      final existing = ref.read(tenantByIdProvider(widget.tenantId!));
      if (existing != null) {
        _originalTenant = existing;
        _selectedPropertyId = existing.propertyId;
        _selectedRoomId = existing.roomId;
        _selectedBedId = existing.bedId;
        _nameController.text = existing.fullName;
        _phoneController.text = existing.phone;
        _emailController.text = existing.email ?? '';
        _addressController.text = existing.permanentAddress;
        _emergencyNameController.text = existing.emergencyContactName;
        _emergencyPhoneController.text = existing.emergencyContactPhone;
        _guardianNameController.text = existing.guardianName ?? '';
        _guardianPhoneController.text = existing.guardianPhone ?? '';
        _guardianRelationController.text = existing.guardianRelation ?? '';
        _idNumberController.text = existing.identityDocNumber;
        _rentController.text = existing.monthlyRent.toStringAsFixed(0);
        _depositController.text = existing.securityDeposit.toStringAsFixed(0);
        _agreementNotesController.text = existing.agreementNotes ?? '';
        _docType = existing.identityDocType;
        _policeStatus = existing.policeVerificationStatus;
        _dob = existing.dateOfBirth;
        _joiningDate = existing.joiningDate;
        _expectedLeavingDate = existing.expectedLeavingDate;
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

    if (_selectedPropertyId != null) {
      _syncDefaultRoomAndBed(_selectedPropertyId!, allRooms);
    }
    _hydrated = true;
  }

  void _syncDefaultRoomAndBed(
    String propertyId,
    List<RoomWithBeds> allRooms,
  ) {
    final propRooms = allRooms
        .where((r) => r.room.propertyId == propertyId && r.hasAvailableBed)
        .toList();
    if (propRooms.isNotEmpty) {
      final firstRoom = propRooms.first;
      _selectedRoomId = firstRoom.room.id;
      final availableBed =
          firstRoom.beds.firstWhere((b) => b.isAvailable);
      _selectedBedId = availableBed.id;
      _rentController.text = availableBed.monthlyRent.toStringAsFixed(0);
    } else {
      _selectedRoomId = null;
      _selectedBedId = null;
    }
  }

  Future<void> _pickFile({required bool isPhoto}) async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1400,
        imageQuality: 84,
      );
      if (file != null && mounted) {
        setState(() {
          if (isPhoto) {
            _localPhotoPath = file.path;
          } else {
            _localIdDocPath = file.path;
          }
        });
      }
    } catch (_) {
      if (!mounted) return;
      PgFeedback.showWarning(
        context,
        'Unable to open gallery on this device.',
      );
    }
  }

  Future<void> _submit(
    List<PgProperty> properties,
    List<RoomWithBeds> allRooms,
  ) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (!widget.isEditing &&
        (_selectedPropertyId == null ||
            _selectedRoomId == null ||
            _selectedBedId == null)) {
      PgFeedback.showWarning(
        context,
        'Please select a PG location, room, and available bed.',
      );
      return;
    }

    final user = ref.read(currentUserProvider);
    if (user == null) return;

    final prop = properties.firstWhere(
      (p) => p.id == _selectedPropertyId,
      orElse: () => properties.first,
    );

    String roomNumber = _originalTenant?.roomNumber ?? '';
    String bedNumber = _originalTenant?.bedNumber ?? '';

    if (!widget.isEditing) {
      final roomItem =
          allRooms.firstWhere((r) => r.room.id == _selectedRoomId);
      final bedItem =
          roomItem.beds.firstWhere((b) => b.id == _selectedBedId);
      roomNumber = roomItem.room.roomNumber;
      bedNumber = bedItem.bedNumber;
    }

    final now = DateTime.now();
    final tenant = PgTenant(
      id: _originalTenant?.id ?? '',
      businessId: user.businessId,
      propertyId: prop.id,
      propertyName: prop.name,
      roomId: _selectedRoomId ?? _originalTenant!.roomId,
      roomNumber: roomNumber,
      bedId: _selectedBedId ?? _originalTenant!.bedId,
      bedNumber: bedNumber,
      photoPath: _originalTenant?.photoPath,
      fullName: _nameController.text.trim(),
      phone: _phoneController.text.trim(),
      email: _emailController.text.trim().isEmpty
          ? null
          : _emailController.text.trim(),
      dateOfBirth: _dob,
      permanentAddress: _addressController.text.trim(),
      emergencyContactName: _emergencyNameController.text.trim(),
      emergencyContactPhone: _emergencyPhoneController.text.trim(),
      guardianName: _guardianNameController.text.trim().isEmpty
          ? null
          : _guardianNameController.text.trim(),
      guardianPhone: _guardianPhoneController.text.trim().isEmpty
          ? null
          : _guardianPhoneController.text.trim(),
      guardianRelation: _guardianRelationController.text.trim().isEmpty
          ? null
          : _guardianRelationController.text.trim(),
      identityDocType: _docType,
      identityDocNumber: _idNumberController.text.trim(),
      policeVerificationStatus: _policeStatus,
      agreementNotes: _agreementNotesController.text.trim().isEmpty
          ? null
          : _agreementNotesController.text.trim(),
      joiningDate: _joiningDate,
      expectedLeavingDate: _expectedLeavingDate,
      actualLeavingDate: _originalTenant?.actualLeavingDate,
      monthlyRent: double.tryParse(_rentController.text.trim()) ?? 0,
      securityDeposit: double.tryParse(_depositController.text.trim()) ?? 0,
      depositRefunded: _originalTenant?.depositRefunded ?? false,
      checkoutNotes: _originalTenant?.checkoutNotes,
      status: _originalTenant?.status ?? TenantStatus.active,
      createdAt: _originalTenant?.createdAt ?? now,
      updatedAt: now,
    );

    setState(() => _isSaving = true);
    final failure = await ref.read(tenantMutationControllerProvider).saveTenant(
          tenant: tenant,
          localPhotoPath: _localPhotoPath,
          localIdDocumentPath: _localIdDocPath,
        );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (failure != null) {
      PgFeedback.showError(context, failure.message);
      return;
    }

    PgFeedback.showSuccess(
      context,
      widget.isEditing
          ? 'Tenant details updated.'
          : '${tenant.fullName} checked into Room $roomNumber ($bedNumber).',
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    final properties = ref.watch(accessiblePropertiesProvider).valueOrNull ??
        const <PgProperty>[];
    final allRooms =
        ref.watch(roomsWithBedsProvider).valueOrNull ?? const <RoomWithBeds>[];

    _hydrate(properties, allRooms);

    final propertyRooms = allRooms
        .where(
          (r) =>
              r.room.propertyId == _selectedPropertyId &&
              (widget.isEditing || r.hasAvailableBed),
        )
        .toList();

    final availableBedsForSelectedRoom = <PgBed>[];
    for (final r in propertyRooms) {
      if (r.room.id == _selectedRoomId) {
        availableBedsForSelectedRoom.addAll(
          r.beds.where((b) => widget.isEditing || b.isAvailable),
        );
      }
    }

    return Scaffold(
      appBar: PgAppBar(
        title: widget.isEditing ? 'Edit Tenant' : 'Tenant Check-In',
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
                      'Personal Information',
                      style: textTheme.titleMedium?.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        PgAvatar(
                          name: _nameController.text.isEmpty
                              ? 'New Tenant'
                              : _nameController.text,
                          radius: 26,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: PgSecondaryButton(
                            label: _localPhotoPath != null
                                ? 'Profile Photo Selected'
                                : 'Upload Profile Photo',
                            icon: Icons.camera_alt_outlined,
                            onPressed: () => _pickFile(isPhoto: true),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    PgTextField(
                      label: 'Full Name',
                      controller: _nameController,
                      hintText: 'Aarav Patel',
                      prefixIcon: Icons.person_outline_rounded,
                      onChanged: (_) => setState(() {}),
                      validator: (v) => AppValidators.requiredField(
                        v,
                        fieldName: 'Full name',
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
                    Row(
                      children: [
                        Expanded(
                          child: PgTextField(
                            label: 'Email (Optional)',
                            controller: _emailController,
                            hintText: 'aarav@email.com',
                            keyboardType: TextInputType.emailAddress,
                            validator: (v) =>
                                AppValidators.email(v, isRequired: false),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: PgTextField(
                            label: 'Date of Birth',
                            controller: TextEditingController(
                              text: _dob != null
                                  ? AppFormatters.date(_dob!)
                                  : '',
                            ),
                            hintText: 'Select DOB',
                            readOnly: true,
                            onTap: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: _dob ?? DateTime(2000, 1, 1),
                                firstDate: DateTime(1950),
                                lastDate: DateTime.now(),
                              );
                              if (picked != null) {
                                setState(() => _dob = picked);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    PgTextField(
                      label: 'Permanent Address',
                      controller: _addressController,
                      hintText: 'City, State, PIN code',
                      prefixIcon: Icons.home_outlined,
                      maxLines: 2,
                      validator: (v) => AppValidators.requiredField(
                        v,
                        fieldName: 'Permanent address',
                      ),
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
                      'Emergency & Guardian Details',
                      style: textTheme.titleMedium?.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: PgTextField(
                            label: 'Emergency Contact Name',
                            controller: _emergencyNameController,
                            hintText: 'Rajesh Patel',
                            validator: (v) => AppValidators.requiredField(
                              v,
                              fieldName: 'Emergency contact',
                            ),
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
                            validator: AppValidators.mobileNumber,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: PgTextField(
                            label: 'Guardian Name (Optional)',
                            controller: _guardianNameController,
                            hintText: 'Parent / Guardian',
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: PgTextField(
                            label: 'Relation (Optional)',
                            controller: _guardianRelationController,
                            hintText: 'Father / Mother',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    PgTextField(
                      label: 'Guardian Phone (Optional)',
                      controller: _guardianPhoneController,
                      hintText: '9876511111',
                      keyboardType: TextInputType.phone,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(10),
                      ],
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
                      'KYC & Police Verification',
                      style: textTheme.titleMedium?.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text('Identity Document Type', style: textTheme.titleSmall),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: IdentityDocType.values.map((doc) {
                        final selected = _docType == doc;
                        return ChoiceChip(
                          label: Text(doc.label),
                          selected: selected,
                          selectedColor: colors.softPurple,
                          labelStyle: textTheme.labelMedium?.copyWith(
                            color: selected
                                ? colors.primary
                                : colors.textSecondary,
                          ),
                          onSelected: (_) => setState(() => _docType = doc),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    PgTextField(
                      label: '${_docType.label} Number',
                      controller: _idNumberController,
                      hintText: 'Enter ID number (stored securely)',
                      prefixIcon: Icons.badge_outlined,
                      validator: (v) => AppValidators.requiredField(
                        v,
                        fieldName: 'Identity document number',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    PgSecondaryButton(
                      label: _localIdDocPath != null
                          ? 'ID Document Attached'
                          : 'Attach Identity Document (Private)',
                      icon: Icons.upload_file_outlined,
                      onPressed: () => _pickFile(isPhoto: false),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Police Verification Status',
                      style: textTheme.titleSmall,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: PoliceVerificationStatus.values.map((status) {
                        final selected = _policeStatus == status;
                        return ChoiceChip(
                          label: Text(status.label),
                          selected: selected,
                          selectedColor: colors.softPurple,
                          labelStyle: textTheme.labelMedium?.copyWith(
                            color: selected
                                ? colors.primary
                                : colors.textSecondary,
                          ),
                          onSelected: (_) =>
                              setState(() => _policeStatus = status),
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
                      'Room Allocation & Agreement',
                      style: textTheme.titleMedium?.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (!widget.isEditing) ...[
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
                        onChanged: (val) {
                          if (val == null) return;
                          setState(() {
                            _selectedPropertyId = val;
                            _syncDefaultRoomAndBed(val, allRooms);
                          });
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Room', style: textTheme.titleSmall),
                                const SizedBox(height: AppSpacing.xs),
                                DropdownButtonFormField<String>(
                                  initialValue: _selectedRoomId,
                                  hint: const Text('Select room'),
                                  items: propertyRooms
                                      .map(
                                        (r) => DropdownMenuItem<String>(
                                          value: r.room.id,
                                          child:
                                              Text('Room ${r.room.roomNumber}'),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (val) {
                                    if (val == null) return;
                                    setState(() {
                                      _selectedRoomId = val;
                                      final chosen = propertyRooms.firstWhere(
                                        (r) => r.room.id == val,
                                      );
                                      final bed = chosen.beds.firstWhere(
                                        (b) => b.isAvailable,
                                      );
                                      _selectedBedId = bed.id;
                                      _rentController.text =
                                          bed.monthlyRent.toStringAsFixed(0);
                                    });
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Available Bed',
                                    style: textTheme.titleSmall),
                                const SizedBox(height: AppSpacing.xs),
                                DropdownButtonFormField<String>(
                                  initialValue: _selectedBedId,
                                  hint: const Text('Select bed'),
                                  items: availableBedsForSelectedRoom
                                      .map(
                                        (b) => DropdownMenuItem<String>(
                                          value: b.id,
                                          child: Text(b.bedNumber),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (val) {
                                    if (val == null) return;
                                    setState(() {
                                      _selectedBedId = val;
                                      final bed =
                                          availableBedsForSelectedRoom.firstWhere(
                                        (b) => b.id == val,
                                      );
                                      _rentController.text =
                                          bed.monthlyRent.toStringAsFixed(0);
                                    });
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ] else ...[
                      PgTextField(
                        label: 'Current Allocation',
                        controller: TextEditingController(
                          text:
                              '${_originalTenant?.propertyName} • ${_originalTenant?.roomBedLabel}',
                        ),
                        enabled: false,
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    Row(
                      children: [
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
                                    DateTime.now().add(const Duration(days: 90)),
                              );
                              if (picked != null) {
                                setState(() => _joiningDate = picked);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: PgTextField(
                            label: 'Expected Leaving',
                            controller: TextEditingController(
                              text: _expectedLeavingDate != null
                                  ? AppFormatters.date(_expectedLeavingDate!)
                                  : '',
                            ),
                            hintText: 'Optional',
                            readOnly: true,
                            onTap: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: _expectedLeavingDate ??
                                    _joiningDate.add(const Duration(days: 330)),
                                firstDate: _joiningDate,
                                lastDate: DateTime(2040),
                              );
                              if (picked != null) {
                                setState(() => _expectedLeavingDate = picked);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: PgTextField(
                            label: 'Monthly Rent (₹)',
                            controller: _rentController,
                            prefixIcon: Icons.currency_rupee_rounded,
                            keyboardType: TextInputType.number,
                            validator: (v) => AppValidators.positiveAmount(
                              v,
                              fieldName: 'Monthly rent',
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: PgTextField(
                            label: 'Security Deposit (₹)',
                            controller: _depositController,
                            prefixIcon: Icons.shield_outlined,
                            keyboardType: TextInputType.number,
                            validator: (v) => AppValidators.positiveAmount(
                              v,
                              fieldName: 'Security deposit',
                              allowZero: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    PgTextField(
                      label: 'Agreement Terms & Notes (Optional)',
                      controller: _agreementNotesController,
                      hintText: '11-month agreement, 1-month notice period...',
                      maxLines: 2,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              PgPrimaryButton(
                label: widget.isEditing
                    ? 'Save Tenant Changes'
                    : 'Complete Check-In',
                icon: Icons.check_rounded,
                isLoading: _isSaving,
                onPressed: () => _submit(properties, allRooms),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
