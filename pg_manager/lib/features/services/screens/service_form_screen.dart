import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';
import 'package:pg_manager/core/utils/formatters.dart';
import 'package:pg_manager/core/utils/validators.dart';
import 'package:pg_manager/core/widgets/widgets.dart';
import 'package:pg_manager/domain/entities/pg_bed.dart';
import 'package:pg_manager/domain/entities/pg_complaint.dart';
import 'package:pg_manager/domain/entities/pg_property.dart';
import 'package:pg_manager/domain/entities/pg_room.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/dashboard/providers/dashboard_provider.dart';
import 'package:pg_manager/features/rooms/providers/room_provider.dart';
import 'package:pg_manager/features/services/providers/complaint_provider.dart';

class ServiceFormScreen extends ConsumerStatefulWidget {
  const ServiceFormScreen({
    super.key,
    this.complaintId,
  });

  final String? complaintId;

  bool get isEditing => complaintId != null && complaintId!.isNotEmpty;

  @override
  ConsumerState<ServiceFormScreen> createState() => _ServiceFormScreenState();
}

class _ServiceFormScreenState extends ConsumerState<ServiceFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final ImagePicker _picker = ImagePicker();

  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _assigneeController = TextEditingController();
  final TextEditingController _repairCostController =
      TextEditingController(text: '0');

  ComplaintCategory _category = ComplaintCategory.plumbing;
  ComplaintPriority _priority = ComplaintPriority.medium;
  String? _selectedPropertyId;
  String? _selectedRoomId;
  String? _selectedBedId;
  DateTime? _expectedDate;
  final List<String> _imagePaths = <String>[];
  PgComplaint? _originalComplaint;
  bool _isSaving = false;
  bool _hydrated = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _assigneeController.dispose();
    _repairCostController.dispose();
    super.dispose();
  }

  void _hydrate(List<PgProperty> properties) {
    if (_hydrated) return;

    if (widget.isEditing) {
      final existing = ref.read(complaintByIdProvider(widget.complaintId!));
      if (existing != null) {
        _originalComplaint = existing;
        _selectedPropertyId = existing.propertyId;
        _selectedRoomId = existing.roomId;
        _selectedBedId = existing.bedId;
        _category = existing.category;
        _priority = existing.priority;
        _titleController.text = existing.title;
        _descriptionController.text = existing.description;
        _assigneeController.text = existing.assignedEmployeeName ?? '';
        _repairCostController.text = existing.repairCost.toStringAsFixed(0);
        _expectedDate = existing.expectedCompletionDate;
        _imagePaths.addAll(existing.imagePaths);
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

  Future<void> _attachImage() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1400,
        imageQuality: 82,
      );
      if (picked != null && mounted) {
        setState(() => _imagePaths.add(picked.path));
      }
    } catch (_) {
      if (!mounted) return;
      PgFeedback.showWarning(context, 'Unable to open gallery on this device.');
    }
  }

  Future<void> _submit(
    List<PgProperty> properties,
    List<RoomWithBeds> allRooms,
  ) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_selectedPropertyId == null || _selectedPropertyId!.isEmpty) {
      PgFeedback.showWarning(context, 'Please select a PG location.');
      return;
    }

    final user = ref.read(currentUserProvider);
    if (user == null) return;

    final prop = properties.firstWhere(
      (p) => p.id == _selectedPropertyId,
      orElse: () => properties.first,
    );

    String? roomNumber;
    String? bedNumber;
    String? tenantId;
    String? tenantName;

    if (_selectedRoomId != null) {
      for (final r in allRooms) {
        if (r.room.id == _selectedRoomId) {
          roomNumber = r.room.roomNumber;
          if (_selectedBedId != null) {
            for (final b in r.beds) {
              if (b.id == _selectedBedId) {
                bedNumber = b.bedNumber;
                tenantId = b.tenantId;
                tenantName = b.tenantName;
                break;
              }
            }
          }
          break;
        }
      }
    }

    final now = DateTime.now();
    final complaint = PgComplaint(
      id: _originalComplaint?.id ?? '',
      businessId: user.businessId,
      propertyId: prop.id,
      propertyName: prop.name,
      roomId: _selectedRoomId,
      roomNumber: roomNumber,
      bedId: _selectedBedId,
      bedNumber: bedNumber,
      tenantId: tenantId,
      tenantName: tenantName,
      category: _category,
      title: _titleController.text.trim().isEmpty
          ? _category.label
          : _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      imagePaths: List<String>.from(_imagePaths),
      priority: _priority,
      status: _originalComplaint?.status ?? ComplaintStatus.open,
      assignedEmployeeId: _originalComplaint?.assignedEmployeeId,
      assignedEmployeeName: _assigneeController.text.trim().isEmpty
          ? null
          : _assigneeController.text.trim(),
      expectedCompletionDate: _expectedDate,
      resolvedDate: _originalComplaint?.resolvedDate,
      repairCost: double.tryParse(_repairCostController.text.trim()) ?? 0,
      resolutionDetails: _originalComplaint?.resolutionDetails,
      repairNotes: _originalComplaint?.repairNotes ?? const <ComplaintNoteEntry>[],
      createdAt: _originalComplaint?.createdAt ?? now,
      updatedAt: now,
    );

    setState(() => _isSaving = true);
    final failure = await ref
        .read(complaintMutationControllerProvider)
        .saveComplaint(complaint);

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (failure != null) {
      PgFeedback.showError(context, failure.message);
      return;
    }

    PgFeedback.showSuccess(
      context,
      widget.isEditing
          ? 'Service ticket updated.'
          : 'Service ticket raised successfully.',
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

    _hydrate(properties);

    final propertyRooms = allRooms
        .where((r) => r.room.propertyId == _selectedPropertyId)
        .toList();

    final roomBeds = <PgBed>[];
    for (final r in propertyRooms) {
      if (r.room.id == _selectedRoomId) {
        roomBeds.addAll(r.beds);
      }
    }

    return Scaffold(
      appBar: PgAppBar(
        title: widget.isEditing ? 'Edit Service Ticket' : 'Raise Service',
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
                      'Issue Category & Priority',
                      style: textTheme.titleMedium?.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text('Category', style: textTheme.titleSmall),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: ComplaintCategory.values.map((cat) {
                        final selected = _category == cat;
                        return ChoiceChip(
                          label: Text(cat.label),
                          selected: selected,
                          selectedColor: colors.softPurple,
                          labelStyle: textTheme.labelMedium?.copyWith(
                            color: selected
                                ? colors.primary
                                : colors.textSecondary,
                          ),
                          onSelected: (_) {
                            setState(() {
                              _category = cat;
                              if (_titleController.text.trim().isEmpty) {
                                _titleController.text = cat.label;
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text('Priority Level', style: textTheme.titleSmall),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      children: ComplaintPriority.values.map((prio) {
                        final selected = _priority == prio;
                        return ChoiceChip(
                          label: Text(prio.label),
                          selected: selected,
                          selectedColor: colors.softPurple,
                          labelStyle: textTheme.labelMedium?.copyWith(
                            color: selected
                                ? colors.primary
                                : colors.textSecondary,
                          ),
                          onSelected: (_) =>
                              setState(() => _priority = prio),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    PgTextField(
                      label: 'Complaint Title',
                      controller: _titleController,
                      hintText: 'Water Leakage in Bathroom',
                      validator: (v) => AppValidators.requiredField(
                        v,
                        fieldName: 'Complaint title',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    PgTextField(
                      label: 'Issue Description',
                      controller: _descriptionController,
                      hintText: 'Describe the problem and urgency...',
                      maxLines: 3,
                      validator: (v) => AppValidators.requiredField(
                        v,
                        fieldName: 'Description',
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
                      'Location & Assignment',
                      style: textTheme.titleMedium?.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text('PG Location', style: textTheme.titleSmall),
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
                        setState(() {
                          _selectedPropertyId = val;
                          _selectedRoomId = null;
                          _selectedBedId = null;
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
                              Text('Room (Optional)', style: textTheme.titleSmall),
                              const SizedBox(height: AppSpacing.xs),
                              DropdownButtonFormField<String?>(
                                initialValue: _selectedRoomId,
                                items: [
                                  const DropdownMenuItem<String?>(
                                    value: null,
                                    child: Text('Common Area'),
                                  ),
                                  ...propertyRooms.map(
                                    (r) => DropdownMenuItem<String?>(
                                      value: r.room.id,
                                      child: Text('Room ${r.room.roomNumber}'),
                                    ),
                                  ),
                                ],
                                onChanged: (val) {
                                  setState(() {
                                    _selectedRoomId = val;
                                    _selectedBedId = null;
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
                              Text('Bed (Optional)', style: textTheme.titleSmall),
                              const SizedBox(height: AppSpacing.xs),
                              DropdownButtonFormField<String?>(
                                initialValue: _selectedBedId,
                                items: [
                                  const DropdownMenuItem<String?>(
                                    value: null,
                                    child: Text('All / None'),
                                  ),
                                  ...roomBeds.map(
                                    (b) => DropdownMenuItem<String?>(
                                      value: b.id,
                                      child: Text(b.bedNumber),
                                    ),
                                  ),
                                ],
                                onChanged: (val) =>
                                    setState(() => _selectedBedId = val),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    PgTextField(
                      label: 'Assign Staff / Technician (Optional)',
                      controller: _assigneeController,
                      hintText: 'Ramesh Kumar (Plumber / Maintenance)',
                      prefixIcon: Icons.engineering_outlined,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: PgTextField(
                            label: 'Target Date (Optional)',
                            controller: TextEditingController(
                              text: _expectedDate != null
                                  ? AppFormatters.date(_expectedDate!)
                                  : '',
                            ),
                            hintText: 'Select date',
                            readOnly: true,
                            onTap: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: _expectedDate ??
                                    DateTime.now().add(const Duration(days: 1)),
                                firstDate: DateTime.now()
                                    .subtract(const Duration(days: 7)),
                                lastDate: DateTime.now()
                                    .add(const Duration(days: 180)),
                              );
                              if (picked != null) {
                                setState(() => _expectedDate = picked);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: PgTextField(
                            label: 'Repair Cost (₹)',
                            controller: _repairCostController,
                            keyboardType: TextInputType.number,
                            validator: (v) => AppValidators.positiveAmount(
                              v,
                              fieldName: 'Repair cost',
                              allowZero: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    PgSecondaryButton(
                      label: _imagePaths.isEmpty
                          ? 'Attach Complaint Photo'
                          : '${_imagePaths.length} Photo(s) Attached',
                      icon: Icons.add_a_photo_outlined,
                      onPressed: _attachImage,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              PgPrimaryButton(
                label: widget.isEditing
                    ? 'Save Ticket Changes'
                    : 'Submit Service Ticket',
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
