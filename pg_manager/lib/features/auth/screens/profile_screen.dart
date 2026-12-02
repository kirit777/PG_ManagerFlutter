import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pg_manager/core/constants/role_permissions.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';
import 'package:pg_manager/core/utils/formatters.dart';
import 'package:pg_manager/core/utils/validators.dart';
import 'package:pg_manager/core/widgets/widgets.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/presentation/routes/app_routes.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _businessController;

  bool _isSaving = false;
  bool _initialized = false;

  @override
  void dispose() {
    if (_initialized) {
      _nameController.dispose();
      _emailController.dispose();
      _businessController.dispose();
    }
    super.dispose();
  }

  void _initControllersIfNeeded() {
    if (_initialized) return;
    final user = ref.read(currentUserProvider);
    _nameController = TextEditingController(text: user?.fullName ?? '');
    _emailController = TextEditingController(text: user?.email ?? '');
    _businessController = TextEditingController(text: user?.businessName ?? '');
    _initialized = true;
  }

  Future<void> _saveProfile() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSaving = true);
    final failure = await ref.read(authControllerProvider.notifier).updateProfile(
          fullName: _nameController.text,
          businessName: _businessController.text,
          email: _emailController.text,
        );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (failure != null) {
      PgFeedback.showError(context, failure.message);
      return;
    }

    PgFeedback.showSuccess(context, 'Profile updated successfully.');
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text(
          'Are you sure you want to sign out of your PG Manager account?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(96, 42),
              backgroundColor: AppColors.error,
            ),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    await ref.read(authControllerProvider.notifier).logout();
    if (!mounted) return;
    context.go(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final user = ref.watch(currentUserProvider);

    if (user == null) {
      return const Scaffold(
        body: PgLoadingState(message: 'Loading profile...'),
      );
    }

    _initControllersIfNeeded();
    final isOwner = user.role == UserRole.owner;

    return Scaffold(
      appBar: const PgAppBar(title: 'Account & Profile'),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppSpacing.screenPadding,
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PgCard(
                  child: Row(
                    children: [
                      PgAvatar(
                        name: user.fullName,
                        imageUrl: user.photoUrl,
                        radius: 28,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.fullName,
                              style: textTheme.titleLarge?.copyWith(
                                color: colors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              AppFormatters.phone(user.phone),
                              style: textTheme.bodyMedium?.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Wrap(
                              spacing: AppSpacing.xs,
                              runSpacing: AppSpacing.xxs,
                              children: [
                                PgStatusBadge(
                                  label: user.role.label,
                                  tone: PgBadgeTone.primary,
                                ),
                                PgStatusBadge(
                                  label: user.isPhoneVerified
                                      ? 'Mobile Verified'
                                      : 'Unverified',
                                  tone: user.isPhoneVerified
                                      ? PgBadgeTone.success
                                      : PgBadgeTone.warning,
                                ),
                              ],
                            ),
                          ],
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
                        'Personal & Business Details',
                        style: textTheme.titleMedium?.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      PgTextField(
                        label: 'Full Name',
                        controller: _nameController,
                        prefixIcon: Icons.person_outline_rounded,
                        validator: (v) => AppValidators.requiredField(
                          v,
                          fieldName: 'Full name',
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      PgTextField(
                        label: 'Registered Mobile Number',
                        controller: TextEditingController(
                          text: AppFormatters.phone(user.phone),
                        ),
                        prefixIcon: Icons.phone_android_rounded,
                        enabled: false,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      PgTextField(
                        label: 'Business / PG Group Name',
                        controller: _businessController,
                        prefixIcon: Icons.apartment_rounded,
                        enabled: isOwner,
                        validator: (v) => AppValidators.requiredField(
                          v,
                          fieldName: 'Business name',
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      PgTextField(
                        label: 'Email Address (Optional)',
                        controller: _emailController,
                        hintText: 'owner@yourpg.com',
                        prefixIcon: Icons.mail_outline_rounded,
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) =>
                            AppValidators.email(v, isRequired: false),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Member Since',
                            style: textTheme.bodyMedium,
                          ),
                          Text(
                            AppFormatters.date(user.createdAt),
                            style: textTheme.titleSmall,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Property Access',
                            style: textTheme.bodyMedium,
                          ),
                          Text(
                            isOwner
                                ? 'All Business Locations'
                                : '${user.assignedPropertyIds.length} Assigned',
                            style: textTheme.titleSmall,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      PgPrimaryButton(
                        label: 'Save Changes',
                        isLoading: _isSaving,
                        onPressed: _saveProfile,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                PgSecondaryButton(
                  label: 'Sign Out',
                  icon: Icons.logout_rounded,
                  foregroundColor: colors.error,
                  onPressed: _confirmLogout,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
