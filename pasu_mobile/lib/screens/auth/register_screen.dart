import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/app_error.dart';
import '../../providers/auth_provider.dart';
import '../../routing/app_routes.dart';
import '../../services/formatting_service.dart';
import '../../theme/pasu_spacing.dart';
import '../../widgets/pasu_app_bar.dart';
import '../../widgets/pasu_badge.dart';
import '../../widgets/pasu_button.dart';
import '../../widgets/pasu_card.dart';
import '../../widgets/pasu_district_picker.dart';
import '../../widgets/pasu_motion.dart';
import '../../widgets/pasu_state_views.dart';
import '../../widgets/pasu_text_field.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key, this.redirectTo});

  final String? redirectTo;

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _cityController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  String _district = '';
  bool _obscurePassword = true;
  bool _submitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _cityController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    try {
      final result = await ref
          .read(authProvider.notifier)
          .register(
            fullName: _nameController.text,
            email: _emailController.text,
            phone: _phoneController.text,
            district: _district,
            city: _cityController.text,
            password: _passwordController.text,
          );

      if (!mounted) return;
      if (result.requiresEmailConfirmation) {
        final target = Uri(
          path: AppRoutes.login,
          queryParameters: {
            'email': result.email,
            'notice':
                'Account created. Confirm the verification link sent to ${result.email}, then sign in.',
            if (widget.redirectTo != null) 'from': widget.redirectTo!,
          },
        ).toString();
        context.go(target);
      } else {
        final destination =
            widget.redirectTo != null && widget.redirectTo!.isNotEmpty
            ? widget.redirectTo!
            : AppRoutes.farmingProfile;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              destination == AppRoutes.farmingProfile
                  ? 'Account ready! Complete your farming profile to unlock selling.'
                  : 'Account created! Returning you to Pasu.',
            ),
          ),
        );
        context.go(destination);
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
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: const PasuAppBar(
        title: 'Create account',
        subtitle: 'Join Pasu Sri Lanka',
        showBrandMark: false,
      ),
      body: SafeArea(
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: PasuSpacing.screenPadding,
          children: [
            PasuFadeSlideIn(
              child: PasuCard(
                padding: const EdgeInsets.all(PasuSpacing.lg),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: PasuBadge(
                          label: 'One account · Buy & Sell',
                          tone: PasuBadgeTone.success,
                        ),
                      ),
                      const SizedBox(height: PasuSpacing.sm),
                      Text(
                        'Start trading cattle directly.',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Enter your personal and Sri Lankan location details. You can add your farming profile right after.',
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: PasuSpacing.md),
                      PasuTextField(
                        controller: _nameController,
                        label: 'Full name',
                        hintText: 'e.g. Nimal Perera',
                        prefixIcon: Icons.person_outline_rounded,
                        textInputAction: TextInputAction.next,
                        enabled: !_submitting,
                        validator: (value) {
                          if ((value ?? '').trim().length < 2) {
                            return 'Enter your full name.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: PasuSpacing.sm),
                      PasuTextField(
                        controller: _emailController,
                        label: 'Email address',
                        hintText: 'you@example.com',
                        prefixIcon: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        enabled: !_submitting,
                        validator: (value) {
                          final trimmed = (value ?? '').trim();
                          if (trimmed.isEmpty || !trimmed.contains('@')) {
                            return 'Enter a valid email address.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: PasuSpacing.sm),
                      PasuTextField(
                        controller: _phoneController,
                        label: 'Mobile number (Sri Lanka)',
                        hintText: '077 123 4567',
                        helperText: 'Saved in +94 international format',
                        prefixIcon: Icons.phone_outlined,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        enabled: !_submitting,
                        validator: (value) {
                          if (!FormattingService.isValidSriLankanPhone(
                            value ?? '',
                          )) {
                            return 'Enter a valid 9-digit Sri Lankan mobile number.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: PasuSpacing.sm),
                      PasuSearchablePickerField.district(
                        value: _district,
                        enabled: !_submitting,
                        onSelected: (selected) {
                          setState(() => _district = selected);
                        },
                        validator: (value) {
                          if ((value ?? '').trim().isEmpty) {
                            return 'Select your district.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: PasuSpacing.sm),
                      PasuTextField(
                        controller: _cityController,
                        label: 'City / village / town',
                        hintText: 'e.g. Gampola',
                        prefixIcon: Icons.location_city_outlined,
                        textInputAction: TextInputAction.next,
                        enabled: !_submitting,
                        validator: (value) {
                          if ((value ?? '').trim().isEmpty) {
                            return 'Enter your city or town.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: PasuSpacing.sm),
                      PasuTextField(
                        controller: _passwordController,
                        label: 'Password',
                        hintText: 'At least 6 characters',
                        prefixIcon: Icons.lock_outline_rounded,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.next,
                        enabled: !_submitting,
                        suffixIcon: IconButton(
                          tooltip: _obscurePassword
                              ? 'Show password'
                              : 'Hide password',
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                          onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword,
                          ),
                        ),
                        validator: (value) {
                          if ((value ?? '').length < 6) {
                            return 'Use at least 6 characters.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: PasuSpacing.sm),
                      PasuTextField(
                        controller: _confirmPasswordController,
                        label: 'Confirm password',
                        hintText: 'Repeat password',
                        prefixIcon: Icons.lock_outline_rounded,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.done,
                        enabled: !_submitting,
                        validator: (value) {
                          if (value != _passwordController.text) {
                            return 'Passwords do not match.';
                          }
                          return null;
                        },
                      ),
                      if (_errorMessage != null) ...[
                        const SizedBox(height: PasuSpacing.md),
                        PasuErrorView(
                          title: 'Registration failed',
                          message: _errorMessage!,
                        ),
                      ],
                      const SizedBox(height: PasuSpacing.lg),
                      PasuButton(
                        label: _submitting
                            ? 'Creating account...'
                            : 'Create account',
                        icon: Icons.person_add_alt_1_outlined,
                        fullWidth: true,
                        isLoading: _submitting,
                        onPressed: _submit,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: PasuSpacing.md),
            Center(
              child: TextButton(
                onPressed: _submitting
                    ? null
                    : () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go(AppRoutes.login);
                        }
                      },
                child: const Text('Already have an account? Sign in'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
