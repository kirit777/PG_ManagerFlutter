import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';
import 'package:pg_manager/core/utils/formatters.dart';
import 'package:pg_manager/core/utils/validators.dart';
import 'package:pg_manager/core/widgets/widgets.dart';
import 'package:pg_manager/domain/entities/pg_expense.dart';
import 'package:pg_manager/domain/entities/pg_property.dart';
import 'package:pg_manager/domain/entities/rent_record.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/features/dashboard/providers/dashboard_provider.dart';
import 'package:pg_manager/features/expenses/providers/expense_provider.dart';

class ExpenseFormScreen extends ConsumerStatefulWidget {
  const ExpenseFormScreen({
    super.key,
    this.expenseId,
  });

  final String? expenseId;

  bool get isEditing => expenseId != null && expenseId!.isNotEmpty;

  @override
  ConsumerState<ExpenseFormScreen> createState() => _ExpenseFormScreenState();
}

class _ExpenseFormScreenState extends ConsumerState<ExpenseFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final ImagePicker _picker = ImagePicker();

  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _vendorController = TextEditingController();
  final TextEditingController _refController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  String? _selectedPropertyId;
  ExpenseCategory _category = ExpenseCategory.electricity;
  PaymentMethod _paymentMethod = PaymentMethod.upi;
  DateTime _expenseDate = DateTime.now();
  String? _receiptPath;
  PgExpense? _originalExpense;
  bool _isSaving = false;
  bool _hydrated = false;

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _vendorController.dispose();
    _refController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _hydrate(List<PgProperty> properties) {
    if (_hydrated) return;

    if (widget.isEditing) {
      final existing = ref.read(expenseByIdProvider(widget.expenseId!));
      if (existing != null) {
        _originalExpense = existing;
        _selectedPropertyId = existing.propertyId;
        _category = existing.category;
        _paymentMethod = existing.paymentMethod;
        _expenseDate = existing.expenseDate;
        _receiptPath = existing.receiptPath;
        _titleController.text = existing.title;
        _amountController.text = existing.amount.toStringAsFixed(0);
        _vendorController.text = existing.vendorName ?? '';
        _refController.text = existing.referenceNumber ?? '';
        _notesController.text = existing.notes ?? '';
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

  Future<void> _pickReceipt() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1400,
        imageQuality: 82,
      );
      if (picked != null && mounted) {
        setState(() => _receiptPath = picked.path);
      }
    } catch (_) {
      if (!mounted) return;
      PgFeedback.showWarning(context, 'Unable to open gallery on this device.');
    }
  }

  Future<void> _submit(List<PgProperty> properties) async {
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

    final now = DateTime.now();
    final expense = PgExpense(
      id: _originalExpense?.id ?? '',
      businessId: user.businessId,
      propertyId: prop.id,
      propertyName: prop.name,
      category: _category,
      title: _titleController.text.trim(),
      amount: double.parse(_amountController.text.trim()),
      expenseDate: _expenseDate,
      monthKey: PgExpense.monthKeyFromDate(_expenseDate),
      paymentMethod: _paymentMethod,
      vendorName: _vendorController.text.trim(),
      referenceNumber: _refController.text.trim(),
      receiptPath: _receiptPath,
      notes: _notesController.text.trim(),
      recordedBy: user.fullName,
      createdAt: _originalExpense?.createdAt ?? now,
      updatedAt: now,
    );

    setState(() => _isSaving = true);
    final failure = await ref
        .read(expenseMutationControllerProvider)
        .saveExpense(expense);

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (failure != null) {
      PgFeedback.showError(context, failure.message);
      return;
    }

    PgFeedback.showSuccess(
      context,
      widget.isEditing ? 'Expense updated.' : 'Expense recorded successfully.',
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
        title: widget.isEditing ? 'Edit Expense' : 'Add Expense',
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
                      'Expense Details',
                      style: textTheme.titleMedium?.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text('PG Building', style: textTheme.titleSmall),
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
                    Text('Expense Category', style: textTheme.titleSmall),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: ExpenseCategory.values.map((cat) {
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
                                _titleController.text = '${cat.label} Bill';
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    PgTextField(
                      label: 'Expense Title',
                      controller: _titleController,
                      hintText: 'BESCOM Monthly Electricity Bill',
                      validator: (v) => AppValidators.requiredField(
                        v,
                        fieldName: 'Expense title',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: PgTextField(
                            label: 'Amount (₹)',
                            controller: _amountController,
                            prefixIcon: Icons.currency_rupee_rounded,
                            keyboardType: TextInputType.number,
                            validator: (v) => AppValidators.positiveAmount(
                              v,
                              fieldName: 'Expense amount',
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: PgTextField(
                            label: 'Expense Date',
                            controller: TextEditingController(
                              text: AppFormatters.date(_expenseDate),
                            ),
                            readOnly: true,
                            onTap: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: _expenseDate,
                                firstDate: DateTime(2020),
                                lastDate: DateTime.now()
                                    .add(const Duration(days: 30)),
                              );
                              if (picked != null) {
                                setState(() => _expenseDate = picked);
                              }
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
                      'Payment & Receipt',
                      style: textTheme.titleMedium?.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text('Payment Mode', style: textTheme.titleSmall),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: PaymentMethod.values.map((method) {
                        final selected = _paymentMethod == method;
                        return ChoiceChip(
                          label: Text(method.label),
                          selected: selected,
                          selectedColor: colors.softPurple,
                          labelStyle: textTheme.labelMedium?.copyWith(
                            color: selected
                                ? colors.primary
                                : colors.textSecondary,
                          ),
                          onSelected: (_) =>
                              setState(() => _paymentMethod = method),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: PgTextField(
                            label: 'Vendor / Payee (Optional)',
                            controller: _vendorController,
                            hintText: 'BESCOM / Broadband',
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: PgTextField(
                            label: 'Bill / Ref # (Optional)',
                            controller: _refController,
                            hintText: 'INV-9021',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    PgSecondaryButton(
                      label: _receiptPath != null
                          ? 'Bill / Receipt Attached'
                          : 'Attach Bill / Receipt Photo',
                      icon: Icons.receipt_outlined,
                      onPressed: _pickReceipt,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    PgTextField(
                      label: 'Notes (Optional)',
                      controller: _notesController,
                      hintText: 'Meter reading or additional remarks...',
                      maxLines: 2,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              PgPrimaryButton(
                label: widget.isEditing ? 'Save Changes' : 'Record Expense',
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
