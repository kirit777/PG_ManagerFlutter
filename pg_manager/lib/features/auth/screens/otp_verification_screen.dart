import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pg_manager/core/theme/app_colors.dart';
import 'package:pg_manager/core/theme/app_spacing.dart';
import 'package:pg_manager/core/utils/formatters.dart';
import 'package:pg_manager/core/utils/validators.dart';
import 'package:pg_manager/core/widgets/widgets.dart';
import 'package:pg_manager/features/auth/providers/auth_provider.dart';
import 'package:pg_manager/presentation/routes/app_routes.dart';

class OtpVerificationScreen extends ConsumerStatefulWidget {
  const OtpVerificationScreen({super.key});

  @override
  ConsumerState<OtpVerificationScreen> createState() =>
      _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends ConsumerState<OtpVerificationScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _otpController = TextEditingController();

  Timer? _resendTimer;
  int _secondsRemaining = 30;
  bool _isVerifying = false;
  bool _isResending = false;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _otpController.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _resendTimer?.cancel();
    setState(() => _secondsRemaining = 30);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsRemaining <= 1) {
        timer.cancel();
        setState(() => _secondsRemaining = 0);
      } else {
        setState(() => _secondsRemaining -= 1);
      }
    });
  }

  Future<void> _verifyOtp() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isVerifying = true);
    final failure = await ref
        .read(authControllerProvider.notifier)
        .verifyOtp(_otpController.text);

    if (!mounted) return;
    setState(() => _isVerifying = false);

    if (failure != null) {
      PgFeedback.showError(context, failure.message);
      return;
    }

    PgFeedback.showSuccess(context, 'Mobile number verified successfully.');
    context.go(AppRoutes.home);
  }

  Future<void> _resendOtp() async {
    setState(() => _isResending = true);
    final failure = await ref.read(authControllerProvider.notifier).resendOtp();

    if (!mounted) return;
    setState(() => _isResending = false);

    if (failure != null) {
      PgFeedback.showError(context, failure.message);
      return;
    }

    _startCountdown();
    PgFeedback.showSuccess(context, 'A new 6-digit OTP has been sent.');
  }

  void _changeNumber() {
    ref.read(authControllerProvider.notifier).clearPendingOtpSession();
    if (Navigator.of(context).canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final session = ref.watch(pendingOtpSessionProvider);

    if (session == null) {
      return Scaffold(
        appBar: const PgAppBar(title: 'Verify Mobile Number'),
        body: PgEmptyState(
          icon: Icons.sms_failed_outlined,
          title: 'OTP Session Expired',
          message: 'Please enter your mobile number again to request a new OTP.',
          actionLabel: 'Back to Sign In',
          onAction: () => context.go(AppRoutes.login),
        ),
      );
    }

    return Scaffold(
      appBar: PgAppBar(
        title: 'Verify Mobile Number',
        onBack: _changeNumber,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: PgCard(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: colors.softPurple,
                            borderRadius: AppRadius.lgAll,
                          ),
                          child: Icon(
                            Icons.phonelink_lock_rounded,
                            color: colors.primary,
                            size: 32,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Enter Verification Code',
                        textAlign: TextAlign.center,
                        style: textTheme.headlineSmall?.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'We sent a 6-digit SMS code to\n${AppFormatters.phone(session.phone)}',
                        textAlign: TextAlign.center,
                        style: textTheme.bodyMedium?.copyWith(
                          color: colors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                      if (session.devOtpHint != null) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: colors.softPurple,
                            borderRadius: AppRadius.mdAll,
                          ),
                          child: Text(
                            'Local Mode Test OTP: ${session.devOtpHint}',
                            textAlign: TextAlign.center,
                            style: textTheme.labelMedium?.copyWith(
                              color: colors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.lg),
                      PgTextField(
                        label: '6-Digit OTP',
                        controller: _otpController,
                        hintText: '123456',
                        prefixIcon: Icons.pin_outlined,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.done,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(6),
                        ],
                        validator: AppValidators.otpCode,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      PgPrimaryButton(
                        label: session.isRegistration
                            ? 'Verify & Create Workspace'
                            : 'Verify & Sign In',
                        isLoading: _isVerifying,
                        onPressed: _verifyOtp,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          TextButton(
                            onPressed: _isVerifying ? null : _changeNumber,
                            child: const Text('Change Number'),
                          ),
                          if (_secondsRemaining > 0)
                            Text(
                              'Resend in ${_secondsRemaining}s',
                              style: textTheme.bodySmall?.copyWith(
                                color: colors.textSecondary,
                              ),
                            )
                          else
                            TextButton(
                              onPressed: _isResending ? null : _resendOtp,
                              child: Text(
                                _isResending ? 'Sending...' : 'Resend OTP',
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
