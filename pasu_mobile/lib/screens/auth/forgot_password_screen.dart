import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/app_error.dart';
import '../../providers/auth_provider.dart';
import '../../routing/app_routes.dart';
import '../../theme/pasu_colors.dart';
import '../../theme/pasu_spacing.dart';
import '../../widgets/pasu_app_bar.dart';
import '../../widgets/pasu_button.dart';
import '../../widgets/pasu_card.dart';
import '../../widgets/pasu_motion.dart';
import '../../widgets/pasu_state_views.dart';
import '../../widgets/pasu_text_field.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _emailFormKey = GlobalKey<FormState>();
  final _otpFormKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _otpController = TextEditingController();

  bool _sendingEmail = false;
  bool _verifyingCode = false;
  bool _emailSent = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _sendResetLink() async {
    if (_sendingEmail) return;
    FocusScope.of(context).unfocus();
    if (!_emailFormKey.currentState!.validate()) return;

    setState(() {
      _sendingEmail = true;
      _errorMessage = null;
    });

    try {
      await ref
          .read(authProvider.notifier)
          .sendPasswordResetEmail(_emailController.text);
      if (mounted) {
        setState(() => _emailSent = true);
      }
    } on AppError catch (error) {
      if (mounted) {
        setState(() => _errorMessage = error.message);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _errorMessage = AppError.userMessage(error));
      }
    } finally {
      if (mounted) {
        setState(() => _sendingEmail = false);
      }
    }
  }

  Future<void> _verifyOtp() async {
    if (_verifyingCode) return;
    FocusScope.of(context).unfocus();
    if (!_emailFormKey.currentState!.validate() ||
        !_otpFormKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _verifyingCode = true;
      _errorMessage = null;
    });

    try {
      await ref
          .read(authProvider.notifier)
          .verifyRecoveryOtp(
            email: _emailController.text,
            token: _otpController.text,
          );
      if (mounted) {
        context.go(AppRoutes.resetPassword);
      }
    } on AppError catch (error) {
      if (mounted) {
        setState(() => _errorMessage = error.message);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _errorMessage = AppError.userMessage(error));
      }
    } finally {
      if (mounted) {
        setState(() => _verifyingCode = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: const PasuAppBar(
        title: 'Reset password',
        subtitle: 'Account recovery',
        showBrandMark: false,
      ),
      body: SafeArea(
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: PasuSpacing.screenPadding,
          children: [
            PasuFadeSlideIn(
              index: 0,
              child: PasuCard(
                padding: const EdgeInsets.all(PasuSpacing.lg),
                child: Form(
                  key: _emailFormKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Recover your Pasu account',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Enter your registered email address to receive a password reset link or recovery code.',
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: PasuSpacing.md),
                      PasuTextField(
                        controller: _emailController,
                        label: 'Email address',
                        hintText: 'you@example.com',
                        prefixIcon: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                        enabled: !_sendingEmail && !_verifyingCode,
                        validator: (value) {
                          final trimmed = (value ?? '').trim();
                          if (trimmed.isEmpty || !trimmed.contains('@')) {
                            return 'Enter a valid email address.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: PasuSpacing.md),
                      PasuButton(
                        label: _sendingEmail
                            ? 'Sending reset email...'
                            : 'Send recovery email',
                        icon: Icons.mark_email_read_outlined,
                        fullWidth: true,
                        isLoading: _sendingEmail,
                        onPressed: _verifyingCode ? null : _sendResetLink,
                      ),
                      if (_emailSent) ...[
                        const SizedBox(height: PasuSpacing.md),
                        PasuCard(
                          backgroundColor: PasuColors.successBg,
                          borderColor: PasuColors.successBorder,
                          elevated: false,
                          padding: const EdgeInsets.all(PasuSpacing.sm),
                          child: Text(
                            'If an account exists for ${_emailController.text.trim()}, '
                            'a recovery email has been dispatched. Open the link on this phone '
                            'or enter the 6-digit code below.',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: PasuColors.primary),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: PasuSpacing.md),
            PasuFadeSlideIn(
              index: 1,
              child: PasuCard(
                padding: const EdgeInsets.all(PasuSpacing.lg),
                child: Form(
                  key: _otpFormKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Verify using email recovery code',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'If your recovery email includes a numeric verification code, enter it here.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: PasuSpacing.sm),
                      PasuTextField(
                        controller: _otpController,
                        label: 'Recovery code',
                        hintText: '6-digit code',
                        prefixIcon: Icons.pin_outlined,
                        keyboardType: TextInputType.number,
                        enabled: !_sendingEmail && !_verifyingCode,
                        validator: (value) {
                          if ((value ?? '').trim().length < 6) {
                            return 'Enter the recovery code from your email.';
                          }
                          return null;
                        },
                      ),
                      if (_errorMessage != null) ...[
                        const SizedBox(height: PasuSpacing.sm),
                        PasuErrorView(
                          title: 'Recovery failed',
                          message: _errorMessage!,
                        ),
                      ],
                      const SizedBox(height: PasuSpacing.md),
                      PasuButton(
                        label: _verifyingCode
                            ? 'Verifying code...'
                            : 'Verify code & reset password',
                        variant: PasuButtonVariant.tonal,
                        fullWidth: true,
                        isLoading: _verifyingCode,
                        onPressed: _sendingEmail ? null : _verifyOtp,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: PasuSpacing.sm),
            Center(
              child: TextButton(
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go(AppRoutes.login);
                  }
                },
                child: const Text('Back to sign in'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
