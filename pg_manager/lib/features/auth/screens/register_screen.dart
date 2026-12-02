import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';
import 'package:pg_manager/core/utils/validators.dart';
import 'package:pg_manager/core/widgets/widgets.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/presentation/routes/app_routes.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _businessNameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();

  bool _isSubmitting = false;

  @override
  void dispose() {
    _fullNameController.dispose();
    _businessNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submitRegister() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSubmitting = true);
    final failure =
        await ref.read(authControllerProvider.notifier).requestRegistrationOtp(
              fullName: _fullNameController.text,
              businessName: _businessNameController.text,
              phone: _phoneController.text,
              email: _emailController.text,
            );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (failure != null) {
      PgFeedback.showError(context, failure.message);
      return;
    }

    context.push(AppRoutes.verifyOtp);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: const PgAppBar(title: 'Create Business Account'),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Set up your owner workspace using your mobile number to manage multiple PG buildings, tenants, staff, and reports.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                PgCard(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      PgTextField(
                        label: 'Owner Full Name',
                        controller: _fullNameController,
                        hintText: 'Rahul Sharma',
                        prefixIcon: Icons.person_outline_rounded,
                        textInputAction: TextInputAction.next,
                        validator: (v) => AppValidators.requiredField(
                          v,
                          fieldName: 'Full name',
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      PgTextField(
                        label: 'PG / Hostel Business Name',
                        controller: _businessNameController,
                        hintText: 'Green Valley Hostels',
                        prefixIcon: Icons.apartment_rounded,
                        textInputAction: TextInputAction.next,
                        validator: (v) => AppValidators.requiredField(
                          v,
                          fieldName: 'Business name',
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      PgTextField(
                        label: 'Mobile Number (+91)',
                        controller: _phoneController,
                        hintText: '98765 43210',
                        prefixIcon: Icons.phone_android_rounded,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(10),
                        ],
                        validator: AppValidators.mobileNumber,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      PgTextField(
                        label: 'Business Email (Optional)',
                        controller: _emailController,
                        hintText: 'rahul@greenvalleypg.com',
                        prefixIcon: Icons.mail_outline_rounded,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.done,
                        validator: (v) =>
                            AppValidators.email(v, isRequired: false),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      PgPrimaryButton(
                        label: 'Send Verification OTP',
                        icon: Icons.sms_outlined,
                        isLoading: _isSubmitting,
                        onPressed: _submitRegister,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Already have an account? ',
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    TextButton(
                      onPressed:
                          _isSubmitting ? null : () => context.go(AppRoutes.login),
                      child: const Text('Sign In'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
