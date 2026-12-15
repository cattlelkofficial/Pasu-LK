import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/app_error.dart';
import '../../providers/auth_provider.dart';
import '../../routing/app_routes.dart';
import '../../services/formatting_service.dart';
import '../../theme/pasu_colors.dart';
import '../../theme/pasu_spacing.dart';
import '../../widgets/pasu_app_bar.dart';
import '../../widgets/pasu_badge.dart';
import '../../widgets/pasu_button.dart';
import '../../widgets/pasu_card.dart';
import '../../widgets/pasu_motion.dart';
import '../../widgets/pasu_state_views.dart';
import '../../widgets/pasu_text_field.dart';

enum _LoginMethod { email, phone }

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({
    super.key,
    this.initialEmail,
    this.noticeMessage,
    this.redirectTo,
  });

  final String? initialEmail;
  final String? noticeMessage;
  final String? redirectTo;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _identifierController;
  final _passwordController = TextEditingController();

  _LoginMethod _method = _LoginMethod.email;
  bool _obscurePassword = true;
  bool _submitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _identifierController = TextEditingController(
      text: widget.initialEmail ?? '',
    );
  }

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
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
      final identifier = _identifierController.text.trim();
      final password = _passwordController.text;
      final notifier = ref.read(authProvider.notifier);

      if (_method == _LoginMethod.email) {
        await notifier.signInWithEmail(email: identifier, password: password);
      } else {
        await notifier.signInWithPhone(phone: identifier, password: password);
      }

      if (!mounted) return;
      final target = widget.redirectTo;
      if (target != null && target.startsWith('/')) {
        context.go(target);
      } else {
        context.go(AppRoutes.profile);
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
        title: 'Sign in',
        subtitle: 'Pasu Marketplace',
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
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: PasuColors.primarySoft,
                              borderRadius: BorderRadius.circular(
                                PasuSpacing.radiusMd,
                              ),
                            ),
                            child: const Icon(
                              Icons.person_outline_rounded,
                              color: PasuColors.primary,
                            ),
                          ),
                          const SizedBox(width: PasuSpacing.sm),
                          const Expanded(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: PasuBadge(
                                label: 'Buyer & Seller Account',
                                tone: PasuBadgeTone.success,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: PasuSpacing.md),
                      Text(
                        'Good to see you.',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Sign in to browse saved cattle, manage listings, and chat with farmers across Sri Lanka.',
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                      if (widget.noticeMessage != null &&
                          widget.noticeMessage!.isNotEmpty) ...[
                        const SizedBox(height: PasuSpacing.md),
                        PasuCard(
                          backgroundColor: PasuColors.successBg,
                          borderColor: PasuColors.successBorder,
                          elevated: false,
                          padding: const EdgeInsets.all(PasuSpacing.sm),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.mark_email_read_outlined,
                                size: 20,
                                color: PasuColors.primary,
                              ),
                              const SizedBox(width: PasuSpacing.xs),
                              Expanded(
                                child: Text(
                                  widget.noticeMessage!,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(color: PasuColors.primary),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: PasuSpacing.md),
                      SegmentedButton<_LoginMethod>(
                        segments: const [
                          ButtonSegment(
                            value: _LoginMethod.email,
                            label: Text('Email'),
                            icon: Icon(Icons.email_outlined),
                          ),
                          ButtonSegment(
                            value: _LoginMethod.phone,
                            label: Text('Phone'),
                            icon: Icon(Icons.phone_outlined),
                          ),
                        ],
                        selected: {_method},
                        onSelectionChanged: _submitting
                            ? null
                            : (selection) {
                                setState(() {
                                  _method = selection.first;
                                  _errorMessage = null;
                                  _identifierController.clear();
                                });
                              },
                      ),
                      const SizedBox(height: PasuSpacing.md),
                      PasuTextField(
                        controller: _identifierController,
                        label: _method == _LoginMethod.email
                            ? 'Email address'
                            : 'Sri Lankan phone number',
                        hintText: _method == _LoginMethod.email
                            ? 'you@example.com'
                            : '077 123 4567',
                        prefixIcon: _method == _LoginMethod.email
                            ? Icons.email_outlined
                            : Icons.phone_outlined,
                        keyboardType: _method == _LoginMethod.email
                            ? TextInputType.emailAddress
                            : TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        enabled: !_submitting,
                        validator: (value) {
                          final trimmed = (value ?? '').trim();
                          if (_method == _LoginMethod.email) {
                            if (trimmed.isEmpty || !trimmed.contains('@')) {
                              return 'Enter a valid email address.';
                            }
                          } else {
                            if (!FormattingService.isValidSriLankanPhone(
                              trimmed,
                            )) {
                              return 'Enter a valid Sri Lankan mobile number (e.g. 077 123 4567).';
                            }
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: PasuSpacing.sm),
                      PasuTextField(
                        controller: _passwordController,
                        label: 'Password',
                        hintText: 'Enter your password',
                        prefixIcon: Icons.lock_outline_rounded,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.done,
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
                            return 'Password must be at least 6 characters.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: PasuSpacing.xs),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: _submitting
                              ? null
                              : () => context.push(AppRoutes.forgotPassword),
                          child: const Text('Forgot password?'),
                        ),
                      ),
                      if (_errorMessage != null) ...[
                        const SizedBox(height: PasuSpacing.xs),
                        PasuErrorView(
                          title: 'Could not sign in',
                          message: _errorMessage!,
                        ),
                      ],
                      const SizedBox(height: PasuSpacing.md),
                      PasuButton(
                        label: _submitting ? 'Signing in...' : 'Sign in',
                        icon: Icons.login_rounded,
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
            PasuFadeSlideIn(
              index: 1,
              child: PasuCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'New to Pasu?',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Create one account to buy and sell cattle.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: PasuSpacing.sm),
                    PasuButton(
                      label: 'Register',
                      variant: PasuButtonVariant.tonal,
                      onPressed: _submitting
                          ? null
                          : () => context.push(
                              Uri(
                                path: AppRoutes.register,
                                queryParameters: widget.redirectTo != null
                                    ? {'from': widget.redirectTo!}
                                    : null,
                              ).toString(),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
