import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/app_error.dart';
import '../../models/auth_session_state.dart';
import '../../models/user_profile.dart';
import '../../providers/auth_provider.dart';
import '../../routing/app_routes.dart';
import '../../services/formatting_service.dart';
import '../../theme/pasu_spacing.dart';
import '../../widgets/pasu_app_bar.dart';
import '../../widgets/pasu_button.dart';
import '../../widgets/pasu_card.dart';
import '../../widgets/pasu_district_picker.dart';
import '../../widgets/pasu_motion.dart';
import '../../widgets/pasu_state_views.dart';
import '../../widgets/pasu_text_field.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _cityController = TextEditingController();
  final _addressController = TextEditingController();

  String _district = '';
  bool _hydrated = false;
  bool _saving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(authProvider).profile;
    if (profile != null) {
      _populateFromProfile(profile);
    }
  }

  void _populateFromProfile(UserProfile profile) {
    if (_hydrated) return;
    _hydrated = true;
    _nameController.text = profile.fullName;
    _emailController.text = profile.email;
    _phoneController.text = profile.phoneNumber;
    _cityController.text = profile.city ?? '';
    _addressController.text = profile.address ?? '';
    _district = profile.district ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _cityController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _saving = true;
      _errorMessage = null;
    });

    try {
      await ref
          .read(authProvider.notifier)
          .updatePersonalAndLocation(
            fullName: _nameController.text,
            email: _emailController.text,
            phoneNumber: _phoneController.text,
            district: _district,
            city: _cityController.text,
            address: _addressController.text,
          );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Personal and location details saved.')),
      );
      if (context.canPop()) {
        context.pop();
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
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthSessionState>(authProvider, (previous, next) {
      final incoming = next.profile;
      if (!_hydrated && incoming != null) {
        setState(() => _populateFromProfile(incoming));
      }
    });

    final profile = ref.watch(authProvider).profile;
    if (profile != null && !_hydrated) {
      _populateFromProfile(profile);
    }
    if (profile == null) {
      return const Scaffold(
        appBar: PasuAppBar(title: 'Personal & Location', showBrandMark: false),
        body: PasuLoadingView(message: 'Loading profile...'),
      );
    }

    return Scaffold(
      appBar: const PasuAppBar(
        title: 'Personal & Location',
        subtitle: 'Contact & Sri Lankan address',
        showBrandMark: false,
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: PasuSpacing.screenPadding,
            children: [
              PasuFadeSlideIn(
                index: 0,
                child: PasuCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Personal information',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: PasuSpacing.sm),
                      PasuTextField(
                        controller: _nameController,
                        label: 'Full name',
                        prefixIcon: Icons.person_outline_rounded,
                        textInputAction: TextInputAction.next,
                        enabled: !_saving,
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
                        label: 'Contact email',
                        prefixIcon: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        enabled: !_saving,
                        validator: (value) {
                          final trimmed = (value ?? '').trim();
                          if (trimmed.length < 4 || !trimmed.contains('@')) {
                            return 'Enter a valid email address.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: PasuSpacing.sm),
                      PasuTextField(
                        controller: _phoneController,
                        label: 'Phone number',
                        hintText: '077 123 4567',
                        helperText: 'Normalized to +94 format',
                        prefixIcon: Icons.phone_outlined,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        enabled: !_saving,
                        validator: (value) {
                          if (!FormattingService.isValidSriLankanPhone(
                            value ?? '',
                          )) {
                            return 'Enter a valid Sri Lankan mobile number.';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: PasuSpacing.md),
              PasuFadeSlideIn(
                index: 1,
                child: PasuCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Location',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: PasuSpacing.sm),
                      PasuSearchablePickerField.district(
                        value: _district,
                        enabled: !_saving,
                        onSelected: (value) =>
                            setState(() => _district = value),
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
                        label: 'City / town / village',
                        prefixIcon: Icons.location_city_outlined,
                        textInputAction: TextInputAction.next,
                        enabled: !_saving,
                        validator: (value) {
                          if ((value ?? '').trim().isEmpty) {
                            return 'Enter your city or town.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: PasuSpacing.sm),
                      PasuTextField(
                        controller: _addressController,
                        label: 'Farm or home address (optional)',
                        hintText: 'Road, estate, or landmark',
                        prefixIcon: Icons.home_outlined,
                        maxLines: 3,
                        enabled: !_saving,
                      ),
                    ],
                  ),
                ),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: PasuSpacing.md),
                PasuErrorView(
                  title: 'Could not save profile',
                  message: _errorMessage!,
                ),
              ],
              const SizedBox(height: PasuSpacing.lg),
              PasuButton(
                label: _saving ? 'Saving...' : 'Save changes',
                icon: Icons.save_outlined,
                fullWidth: true,
                isLoading: _saving,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
