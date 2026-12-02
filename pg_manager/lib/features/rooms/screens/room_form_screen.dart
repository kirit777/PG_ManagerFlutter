import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';
import 'package:pg_manager/core/utils/validators.dart';
import 'package:pg_manager/core/widgets/widgets.dart';
import 'package:pg_manager/domain/entities/pg_property.dart';
import 'package:pg_manager/domain/entities/pg_room.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/dashboard/providers/dashboard_provider.dart';
import 'package:pg_manager/features/rooms/providers/room_provider.dart';

class RoomFormScreen extends ConsumerStatefulWidget {
  const RoomFormScreen({
    super.key,
    this.roomId,
  });

  final String? roomId;

  bool get isEditing => roomId != null && roomId!.isNotEmpty;

  @override
  ConsumerState<RoomFormScreen> createState() => _RoomFormScreenState();
}

class _RoomFormScreenState extends ConsumerState<RoomFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _roomNumberController = TextEditingController();
  final TextEditingController _floorController =
      TextEditingController(text: '1');
  final TextEditingController _capacityController =
      TextEditingController(text: '2');
  final TextEditingController _rentController =
      TextEditingController(text: '6500');
  final TextEditingController _customCategoryController =
      TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  static const List<String> _availableFacilities = [
    'Wi-Fi',
    'Attached Washroom',
    'Geyser',
    'Balcony',
    'Wardrobe',
    'Study Table',
    'Power Backup',
    'TV',
  ];

  String? _selectedPropertyId;
  RoomSharingType _sharingType = RoomSharingType.double;
  RoomCategory _category = RoomCategory.normal;
  bool _isAc = true;
  final Set<String> _selectedFacilities = {'Wi-Fi', 'Wardrobe'};
  PgRoom? _originalRoom;
  bool _isSaving = false;
  bool _hydrated = false;

  @override
  void dispose() {
    _roomNumberController.dispose();
    _floorController.dispose();
    _capacityController.dispose();
    _rentController.dispose();
    _customCategoryController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _hydrate(List<PgProperty> properties) {
    if (_hydrated) return;

    if (widget.isEditing) {
      final existing = ref.read(roomWithBedsByIdProvider(widget.roomId!));
      if (existing != null) {
        final room = existing.room;
        _originalRoom = room;
        _selectedPropertyId = room.propertyId;
        _roomNumberController.text = room.roomNumber;
        _floorController.text = room.floor.toString();
        _capacityController.text = room.bedCapacity.toString();
        _rentController.text = room.monthlyRent.toStringAsFixed(0);
        _sharingType = room.sharingType;
        _category = room.category;
        _isAc = room.isAc;
        _customCategoryController.text = room.customCategoryLabel ?? '';
        _descriptionController.text = room.description ?? '';
        _selectedFacilities
          ..clear()
          ..addAll(room.facilities);
        _hydrated = true;
        return;
      }
    }

    final globalSelected = ref.read(selectedPropertyIdProvider);
    if (globalSelected != null &&
        properties.any((p) => p.id == globalSelected)) {
      _selectedPropertyId = globalSelected;
    } else if (properties.isNotEmpty) {
      _selectedPropertyId = properties.first.id;
    }
    _hydrated = true;
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_selectedPropertyId == null || _selectedPropertyId!.isEmpty) {
      PgFeedback.showWarning(context, 'Please select a PG location.');
      return;
    }

    final user = ref.read(currentUserProvider);
    if (user == null) return;

    final now = DateTime.now();
    final floor = int.tryParse(_floorController.text.trim()) ?? 0;
    final capacity =
        (int.tryParse(_capacityController.text.trim()) ?? 1).clamp(1, 30);
    final rent = double.tryParse(_rentController.text.trim()) ?? 0;

    final room = PgRoom(
      id: _originalRoom?.id ?? '',
      businessId: user.businessId,
      propertyId: _selectedPropertyId!,
      roomNumber: _roomNumberController.text.trim(),
      floor: floor,
      sharingType: _sharingType,
      isAc: _isAc,
      category: _category,
      customCategoryLabel: _category == RoomCategory.custom
          ? _customCategoryController.text.trim()
          : null,
      monthlyRent: rent,
      bedCapacity: capacity,
      facilities: _selectedFacilities.toList(),
      description: _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      createdAt: _originalRoom?.createdAt ?? now,
      updatedAt: now,
    );

    setState(() => _isSaving = true);
    final failure =
        await ref.read(roomMutationControllerProvider).saveRoom(room: room);

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (failure != null) {
      PgFeedback.showError(context, failure.message);
      return;
    }

    PgFeedback.showSuccess(
      context,
      widget.isEditing
          ? 'Room ${room.roomNumber} updated.'
          : 'Room ${room.roomNumber} created with $capacity beds.',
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
        title: widget.isEditing ? 'Edit Room' : 'Add Room',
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
                      'Room Identity & Location',
                      style: textTheme.titleMedium?.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'PG Building',
                      style: textTheme.titleSmall,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedPropertyId,
                      decoration: const InputDecoration(),
                      items: properties.map((prop) {
                        return DropdownMenuItem<String>(
                          value: prop.id,
                          child: Text(prop.name),
                        );
                      }).toList(),
                      onChanged: widget.isEditing
                          ? null
                          : (val) => setState(() => _selectedPropertyId = val),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: PgTextField(
                            label: 'Room Number',
                            controller: _roomNumberController,
                            hintText: '101',
                            prefixIcon: Icons.meeting_room_outlined,
                            validator: (v) => AppValidators.requiredField(
                              v,
                              fieldName: 'Room number',
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: PgTextField(
                            label: 'Floor (0 = Ground)',
                            controller: _floorController,
                            hintText: '1',
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(2),
                            ],
                          ),
                        ),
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
                      'Sharing & Room Category',
                      style: textTheme.titleMedium?.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text('Occupancy Sharing Type', style: textTheme.titleSmall),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: RoomSharingType.values.map((type) {
                        final selected = _sharingType == type;
                        return ChoiceChip(
                          label: Text(type.label),
                          selected: selected,
                          selectedColor: colors.softPurple,
                          labelStyle: textTheme.labelMedium?.copyWith(
                            color: selected
                                ? colors.primary
                                : colors.textSecondary,
                          ),
                          onSelected: (_) {
                            setState(() {
                              _sharingType = type;
                              if (!widget.isEditing) {
                                _capacityController.text =
                                    type.defaultCapacity.toString();
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: PgTextField(
                            label: 'Bed Capacity',
                            controller: _capacityController,
                            enabled: !widget.isEditing,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(2),
                            ],
                            validator: (v) {
                              final count = int.tryParse(v ?? '');
                              if (count == null || count < 1) {
                                return 'Min 1 bed';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          flex: 2,
                          child: PgTextField(
                            label: 'Monthly Rent / Bed (₹)',
                            controller: _rentController,
                            prefixIcon: Icons.currency_rupee_rounded,
                            keyboardType: TextInputType.number,
                            validator: (v) => AppValidators.positiveAmount(
                              v,
                              fieldName: 'Monthly rent',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        'Air Conditioned (AC Room)',
                        style: textTheme.titleSmall,
                      ),
                      subtitle: Text(
                        _isAc ? 'AC Room' : 'Non-AC Room',
                        style: textTheme.bodySmall,
                      ),
                      value: _isAc,
                      activeTrackColor: colors.primary,
                      onChanged: (val) => setState(() => _isAc = val),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text('Room Tier / Category', style: textTheme.titleSmall),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: RoomCategory.values.map((cat) {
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
                            setState(() => _category = cat);
                          },
                        );
                      }).toList(),
                    ),
                    if (_category == RoomCategory.custom) ...[
                      const SizedBox(height: AppSpacing.md),
                      PgTextField(
                        label: 'Custom Category Name',
                        controller: _customCategoryController,
                        hintText: 'Executive Studio / Twin Deluxe',
                        validator: (v) => _category == RoomCategory.custom
                            ? AppValidators.requiredField(
                                v,
                                fieldName: 'Custom category',
                              )
                            : null,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              PgCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Facilities & Notes',
                      style: textTheme.titleMedium?.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: _availableFacilities.map((facility) {
                        final selected = _selectedFacilities.contains(facility);
                        return FilterChip(
                          label: Text(facility),
                          selected: selected,
                          selectedColor: colors.softPurple,
                          checkmarkColor: colors.primary,
                          labelStyle: textTheme.labelMedium?.copyWith(
                            color: selected
                                ? colors.primary
                                : colors.textSecondary,
                          ),
                          onSelected: (checked) {
                            setState(() {
                              if (checked) {
                                _selectedFacilities.add(facility);
                              } else {
                                _selectedFacilities.remove(facility);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    PgTextField(
                      label: 'Room Description (Optional)',
                      controller: _descriptionController,
                      hintText: 'Corner ventilation, garden facing...',
                      maxLines: 2,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              PgPrimaryButton(
                label: widget.isEditing ? 'Save Room Changes' : 'Create Room & Beds',
                icon: Icons.check_rounded,
                isLoading: _isSaving,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
