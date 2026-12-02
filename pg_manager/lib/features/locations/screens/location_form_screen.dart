import 'dart:io';
import 'package:flutter/foundation.dart';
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
import 'package:pg_manager/domain/entities/pg_property.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/locations/providers/location_provider.dart';

class LocationFormScreen extends ConsumerStatefulWidget {
  const LocationFormScreen({
    super.key,
    this.propertyId,
  });

  final String? propertyId;

  bool get isEditing => propertyId != null && propertyId!.isNotEmpty;

  @override
  ConsumerState<LocationFormScreen> createState() => _LocationFormScreenState();
}

class _LocationFormScreenState extends ConsumerState<LocationFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final ImagePicker _imagePicker = ImagePicker();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _stateController = TextEditingController();
  final TextEditingController _postalCodeController = TextEditingController();
  final TextEditingController _contactController = TextEditingController();
  final TextEditingController _floorsController =
      TextEditingController(text: '3');
  final TextEditingController _latitudeController = TextEditingController();
  final TextEditingController _longitudeController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _billingDayController =
      TextEditingController(text: '1');
  final TextEditingController _graceDaysController =
      TextEditingController(text: '5');
  final TextEditingController _lateFeeController =
      TextEditingController(text: '0');
  final TextEditingController _noticeDaysController =
      TextEditingController(text: '30');

  PgCategory _selectedCategory = PgCategory.coLiving;
  DateTime? _openingDate;
  String? _localImagePath;
  String? _existingImageUrl;
  PgProperty? _originalProperty;
  bool _isSaving = false;
  bool _hydrated = false;

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _postalCodeController.dispose();
    _contactController.dispose();
    _floorsController.dispose();
    _latitudeController.dispose();
    _longitudeController.dispose();
    _descriptionController.dispose();
    _billingDayController.dispose();
    _graceDaysController.dispose();
    _lateFeeController.dispose();
    _noticeDaysController.dispose();
    super.dispose();
  }

  void _hydrateIfEditing() {
    if (_hydrated || !widget.isEditing) return;
    final stats = ref.read(locationStatsByIdProvider(widget.propertyId!));
    if (stats == null) return;

    final prop = stats.property;
    _originalProperty = prop;
    _nameController.text = prop.name;
    _addressController.text = prop.address;
    _cityController.text = prop.city;
    _stateController.text = prop.state;
    _postalCodeController.text = prop.postalCode;
    _contactController.text = prop.contactNumber;
    _floorsController.text = prop.totalFloors.toString();
    _latitudeController.text = prop.latitude?.toString() ?? '';
    _longitudeController.text = prop.longitude?.toString() ?? '';
    _descriptionController.text = prop.description ?? '';
    _billingDayController.text = prop.billingDayOfMonth.toString();
    _graceDaysController.text = prop.gracePeriodDays.toString();
    _lateFeeController.text = prop.lateFeeAmount.toStringAsFixed(0);
    _noticeDaysController.text = prop.noticePeriodDays.toString();
    _selectedCategory = prop.pgCategory;
    _openingDate = prop.openingDate;
    _existingImageUrl = prop.imageUrl;
    _hydrated = true;
  }

  Future<void> _pickImage() async {
    try {
      final picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1280,
        imageQuality: 82,
      );
      if (picked != null && mounted) {
        setState(() => _localImagePath = picked.path);
      }
    } catch (_) {
      if (!mounted) return;
      PgFeedback.showWarning(
        context,
        'Unable to open gallery. You can continue without a building photo.',
      );
    }
  }

  Future<void> _pickOpeningDate() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: _openingDate ?? now,
      firstDate: DateTime(1990),
      lastDate: DateTime(now.year + 5),
    );
    if (selected != null && mounted) {
      setState(() => _openingDate = selected);
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final user = ref.read(currentUserProvider);
    if (user == null) return;

    final now = DateTime.now();
    final floors = int.tryParse(_floorsController.text.trim()) ?? 1;
    final billingDay =
        (int.tryParse(_billingDayController.text.trim()) ?? 1).clamp(1, 28);
    final graceDays =
        (int.tryParse(_graceDaysController.text.trim()) ?? 5).clamp(0, 30);
    final lateFee = double.tryParse(_lateFeeController.text.trim()) ?? 0;
    final noticeDays =
        (int.tryParse(_noticeDaysController.text.trim()) ?? 30).clamp(0, 180);
    final lat = double.tryParse(_latitudeController.text.trim());
    final lng = double.tryParse(_longitudeController.text.trim());

    final property = PgProperty(
      id: _originalProperty?.id ?? '',
      businessId: user.businessId,
      name: _nameController.text.trim(),
      address: _addressController.text.trim(),
      city: _cityController.text.trim(),
      state: _stateController.text.trim(),
      postalCode: _postalCodeController.text.trim(),
      contactNumber: _contactController.text.trim(),
      totalFloors: floors,
      pgCategory: _selectedCategory,
      imageUrl: _existingImageUrl,
      latitude: lat,
      longitude: lng,
      description: _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      openingDate: _openingDate,
      billingDayOfMonth: billingDay,
      gracePeriodDays: graceDays,
      lateFeeAmount: lateFee,
      noticePeriodDays: noticeDays,
      createdAt: _originalProperty?.createdAt ?? now,
      updatedAt: now,
    );

    setState(() => _isSaving = true);
    final failure = await ref
        .read(locationMutationControllerProvider)
        .saveLocation(
          property: property,
          localImagePath: _localImagePath,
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
          ? 'PG location updated successfully.'
          : 'New PG location added successfully.',
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    _hydrateIfEditing();

    return Scaffold(
      appBar: PgAppBar(
        title: widget.isEditing ? 'Edit PG Location' : 'Add PG Location',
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
                      'Building Profile',
                      style: textTheme.titleMedium?.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _ImagePickerBanner(
                      localPath: _localImagePath,
                      networkOrExistingPath: _existingImageUrl,
                      onPickImage: _pickImage,
                      onClearImage: () => setState(() {
                        _localImagePath = null;
                        _existingImageUrl = null;
                      }),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    PgTextField(
                      label: 'PG / Hostel Name',
                      controller: _nameController,
                      hintText: 'Green Valley PG',
                      prefixIcon: Icons.apartment_rounded,
                      textInputAction: TextInputAction.next,
                      validator: (v) => AppValidators.requiredField(
                        v,
                        fieldName: 'PG name',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Property Category',
                      style: textTheme.titleSmall?.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: PgCategory.values.map((category) {
                        final selected = _selectedCategory == category;
                        return ChoiceChip(
                          label: Text(category.label),
                          selected: selected,
                          selectedColor: colors.softPurple,
                          labelStyle: textTheme.labelMedium?.copyWith(
                            color: selected
                                ? colors.primary
                                : colors.textSecondary,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                          ),
                          side: BorderSide(
                            color: selected ? colors.primary : colors.border,
                          ),
                          onSelected: (_) {
                            setState(() => _selectedCategory = category);
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: PgTextField(
                            label: 'Contact Number',
                            controller: _contactController,
                            hintText: '9876543210',
                            prefixIcon: Icons.phone_outlined,
                            keyboardType: TextInputType.phone,
                            textInputAction: TextInputAction.next,
                            validator: AppValidators.mobileNumber,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: PgTextField(
                            label: 'Total Floors',
                            controller: _floorsController,
                            hintText: '3',
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(2),
                            ],
                            validator: (v) {
                              final numVal = int.tryParse(v ?? '');
                              if (numVal == null || numVal < 1) {
                                return 'Min 1';
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    PgTextField(
                      label: 'Opening Date (Optional)',
                      controller: TextEditingController(
                        text: _openingDate != null
                            ? AppFormatters.date(_openingDate!)
                            : '',
                      ),
                      hintText: 'Select opening date',
                      prefixIcon: Icons.calendar_today_outlined,
                      readOnly: true,
                      onTap: _pickOpeningDate,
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
                      'Address & Google Maps Location',
                      style: textTheme.titleMedium?.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    PgTextField(
                      label: 'Street Address / Area',
                      controller: _addressController,
                      hintText: 'Plot 42, ITPL Main Road, Whitefield',
                      prefixIcon: Icons.location_on_outlined,
                      textInputAction: TextInputAction.next,
                      validator: (v) => AppValidators.requiredField(
                        v,
                        fieldName: 'Address',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: PgTextField(
                            label: 'City',
                            controller: _cityController,
                            hintText: 'Bengaluru',
                            textInputAction: TextInputAction.next,
                            validator: (v) => AppValidators.requiredField(
                              v,
                              fieldName: 'City',
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: PgTextField(
                            label: 'State',
                            controller: _stateController,
                            hintText: 'Karnataka',
                            textInputAction: TextInputAction.next,
                            validator: (v) => AppValidators.requiredField(
                              v,
                              fieldName: 'State',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    PgTextField(
                      label: 'Postal Code',
                      controller: _postalCodeController,
                      hintText: '560066',
                      prefixIcon: Icons.pin_drop_outlined,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(6),
                      ],
                      validator: (v) {
                        if (v == null || v.trim().length != 6) {
                          return 'Enter a 6-digit postal code.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: PgTextField(
                            label: 'Latitude (Optional)',
                            controller: _latitudeController,
                            hintText: '12.9698',
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                              signed: true,
                            ),
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) return null;
                              final parsed = double.tryParse(v.trim());
                              if (parsed == null ||
                                  parsed < -90 ||
                                  parsed > 90) {
                                return 'Invalid lat';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: PgTextField(
                            label: 'Longitude (Optional)',
                            controller: _longitudeController,
                            hintText: '77.7500',
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                              signed: true,
                            ),
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) return null;
                              final parsed = double.tryParse(v.trim());
                              if (parsed == null ||
                                  parsed < -180 ||
                                  parsed > 180) {
                                return 'Invalid lng';
                              }
                              return null;
                            },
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
                      'Property-Specific Billing & Policy Settings',
                      style: textTheme.titleMedium?.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: PgTextField(
                            label: 'Monthly Billing Day',
                            controller: _billingDayController,
                            hintText: '1 (1–28)',
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(2),
                            ],
                            validator: (v) {
                              final day = int.tryParse(v ?? '');
                              if (day == null || day < 1 || day > 28) {
                                return 'Enter 1–28';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: PgTextField(
                            label: 'Grace Period (Days)',
                            controller: _graceDaysController,
                            hintText: '5',
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(2),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: PgTextField(
                            label: 'Late Fee (₹)',
                            controller: _lateFeeController,
                            hintText: '0',
                            keyboardType: TextInputType.number,
                            validator: (v) => AppValidators.positiveAmount(
                              v,
                              fieldName: 'Late fee',
                              allowZero: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: PgTextField(
                            label: 'Notice Period (Days)',
                            controller: _noticeDaysController,
                            hintText: '30',
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(3),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    PgTextField(
                      label: 'Property Notes & House Rules (Optional)',
                      controller: _descriptionController,
                      hintText:
                          'Gate closing timings, Wi-Fi details, food timings...',
                      maxLines: 3,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              PgPrimaryButton(
                label: widget.isEditing ? 'Save Changes' : 'Save PG Location',
                icon: Icons.check_rounded,
                isLoading: _isSaving,
                onPressed: _submit,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
          ),
        ),
      ),
    );
  }
}

class _ImagePickerBanner extends StatelessWidget {
  const _ImagePickerBanner({
    required this.localPath,
    required this.networkOrExistingPath,
    required this.onPickImage,
    required this.onClearImage,
  });

  final String? localPath;
  final String? networkOrExistingPath;
  final VoidCallback onPickImage;
  final VoidCallback onClearImage;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final activePath = localPath ?? networkOrExistingPath;
    final hasImage = activePath != null && activePath.trim().isNotEmpty;

    Widget? preview;
    if (hasImage) {
      if (activePath.startsWith('http://') ||
          activePath.startsWith('https://')) {
        preview = Image.network(activePath, fit: BoxFit.cover);
      } else if (!kIsWeb && File(activePath).existsSync()) {
        preview = Image.file(File(activePath), fit: BoxFit.cover);
      }
    }

    return InkWell(
      onTap: onPickImage,
      borderRadius: AppRadius.mdAll,
      child: Container(
        height: 120,
        decoration: BoxDecoration(
          color: colors.softPurple.withValues(alpha: 0.5),
          borderRadius: AppRadius.mdAll,
          border: Border.all(color: colors.border),
        ),
        child: preview != null
            ? Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: AppRadius.mdAll,
                    child: preview,
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Material(
                      color: Colors.black54,
                      borderRadius: AppRadius.pillAll,
                      child: InkWell(
                        onTap: onClearImage,
                        borderRadius: AppRadius.pillAll,
                        child: const Padding(
                          padding: EdgeInsets.all(6),
                          child: Icon(
                            Icons.close_rounded,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.add_a_photo_outlined,
                    color: colors.primary,
                    size: 28,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Upload Building Photo',
                    style: textTheme.labelLarge?.copyWith(
                      color: colors.primary,
                    ),
                  ),
                  Text(
                    'Optional • Recommended 16:9 image',
                    style: textTheme.bodySmall,
                  ),
                ],
              ),
      ),
    );
  }
}
