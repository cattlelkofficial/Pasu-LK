import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../config/sri_lanka_constants.dart';
import '../../models/app_error.dart';
import '../../models/auth_session_state.dart';
import '../../models/farming_profile.dart';
import '../../providers/auth_provider.dart';
import '../../routing/app_routes.dart';
import '../../theme/pasu_spacing.dart';
import '../../widgets/pasu_app_bar.dart';
import '../../widgets/pasu_badge.dart';
import '../../widgets/pasu_button.dart';
import '../../widgets/pasu_card.dart';
import '../../widgets/pasu_motion.dart';
import '../../widgets/pasu_state_views.dart';
import '../../widgets/pasu_text_field.dart';

class FarmingProfileScreen extends ConsumerStatefulWidget {
  const FarmingProfileScreen({super.key});

  @override
  ConsumerState<FarmingProfileScreen> createState() =>
      _FarmingProfileScreenState();
}

class _FarmingProfileScreenState extends ConsumerState<FarmingProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _farmNameController = TextEditingController();
  final _herdSizeController = TextEditingController();
  final _experienceController = TextEditingController();
  final _bioController = TextEditingController();

  String _farmingType = FarmingProfile.farmingTypes.first;
  Set<String> _selectedBreeds = <String>{};
  bool _hydrated = false;
  bool _saving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(authProvider).profile;
    if (profile != null) {
      _populateFromFarming(profile.farmingProfile);
    }
  }

  void _populateFromFarming(FarmingProfile farm) {
    if (_hydrated) return;
    _hydrated = true;
    _farmNameController.text = farm.farmName;
    _herdSizeController.text = farm.herdSize > 0
        ? farm.herdSize.toString()
        : '';
    _experienceController.text = farm.yearsExperience > 0
        ? farm.yearsExperience.toString()
        : '';
    _bioController.text = farm.bio;
    _farmingType = farm.farmingType.isNotEmpty
        ? farm.farmingType
        : FarmingProfile.farmingTypes.first;
    _selectedBreeds = Set<String>.from(farm.primaryBreeds);
  }

  @override
  void dispose() {
    _farmNameController.dispose();
    _herdSizeController.dispose();
    _experienceController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    if (_selectedBreeds.isEmpty) {
      setState(() {
        _errorMessage = 'Select at least one cattle breed raised on your farm.';
      });
      return;
    }

    setState(() {
      _saving = true;
      _errorMessage = null;
    });

    final herdSize = int.tryParse(_herdSizeController.text.trim()) ?? 0;
    final yearsExp = int.tryParse(_experienceController.text.trim()) ?? 0;

    final updated = FarmingProfile(
      farmName: _farmNameController.text.trim(),
      farmingType: _farmingType,
      herdSize: herdSize,
      yearsExperience: yearsExp,
      primaryBreeds: _selectedBreeds.toList(),
      bio: _bioController.text.trim(),
    );

    try {
      await ref.read(authProvider.notifier).updateFarmingProfile(updated);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Farming profile saved.')));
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
        setState(() => _populateFromFarming(incoming.farmingProfile));
      }
    });

    final profile = ref.watch(authProvider).profile;
    final scheme = Theme.of(context).colorScheme;

    if (profile != null && !_hydrated) {
      _populateFromFarming(profile.farmingProfile);
    }

    if (profile == null) {
      return const Scaffold(
        appBar: PasuAppBar(title: 'Farming Profile', showBrandMark: false),
        body: PasuLoadingView(message: 'Loading farming profile...'),
      );
    }

    return Scaffold(
      appBar: const PasuAppBar(
        title: 'Farming Profile',
        subtitle: 'Required for full seller access',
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
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              'Farm & Herd Details',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          const SizedBox(width: PasuSpacing.xs),
                          PasuBadge(
                            label: profile.farmingProfile.isComplete
                                ? 'Complete'
                                : 'Setup required',
                            tone: profile.farmingProfile.isComplete
                                ? PasuBadgeTone.success
                                : PasuBadgeTone.warning,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Buyers trust sellers who share clear farm details. Complete this profile before listing cattle.',
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: PasuSpacing.md),
                      PasuTextField(
                        controller: _farmNameController,
                        label: 'Farm or dairy name',
                        hintText: 'e.g. Kandy Meadow Dairy',
                        prefixIcon: Icons.agriculture_outlined,
                        textInputAction: TextInputAction.next,
                        enabled: !_saving,
                        validator: (value) {
                          if ((value ?? '').trim().length < 2) {
                            return 'Enter your farm or dairy name.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: PasuSpacing.md),
                      Text(
                        'Farming type',
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      const SizedBox(height: PasuSpacing.xs),
                      Wrap(
                        spacing: PasuSpacing.xs,
                        runSpacing: PasuSpacing.xs,
                        children: FarmingProfile.farmingTypes.map((type) {
                          final selected = _farmingType == type;
                          return ChoiceChip(
                            label: Text(type),
                            selected: selected,
                            onSelected: _saving
                                ? null
                                : (_) => setState(() => _farmingType = type),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: PasuSpacing.md),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: PasuTextField(
                              controller: _herdSizeController,
                              label: 'Herd size (cattle)',
                              hintText: 'e.g. 12',
                              keyboardType: TextInputType.number,
                              textInputAction: TextInputAction.next,
                              enabled: !_saving,
                              validator: (value) {
                                final n = int.tryParse((value ?? '').trim());
                                if (n == null || n < 1) {
                                  return 'Enter at least 1.';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: PasuSpacing.sm),
                          Expanded(
                            child: PasuTextField(
                              controller: _experienceController,
                              label: 'Years experience',
                              hintText: 'e.g. 6',
                              keyboardType: TextInputType.number,
                              textInputAction: TextInputAction.next,
                              enabled: !_saving,
                              validator: (value) {
                                final trimmed = (value ?? '').trim();
                                if (trimmed.isEmpty) return null;
                                final n = int.tryParse(trimmed);
                                if (n == null || n < 0 || n > 90) {
                                  return 'Enter 0–90.';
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
              ),
              const SizedBox(height: PasuSpacing.md),
              PasuFadeSlideIn(
                index: 1,
                child: PasuCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Primary cattle breeds',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: PasuSpacing.xs),
                      Wrap(
                        spacing: PasuSpacing.xs,
                        runSpacing: PasuSpacing.xs,
                        children: SriLankaConstants.commonBreeds.map((breed) {
                          final selected = _selectedBreeds.contains(breed);
                          return FilterChip(
                            label: Text(breed),
                            selected: selected,
                            onSelected: _saving
                                ? null
                                : (checked) {
                                    setState(() {
                                      if (checked) {
                                        _selectedBreeds.add(breed);
                                      } else {
                                        _selectedBreeds.remove(breed);
                                      }
                                      _errorMessage = null;
                                    });
                                  },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: PasuSpacing.md),
                      PasuTextField(
                        controller: _bioController,
                        label: 'Farm & care notes (optional)',
                        hintText: 'Pasture/feed routine, veterinary records, milking setup...',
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
                  title: 'Check farming profile',
                  message: _errorMessage!,
                ),
              ],
              const SizedBox(height: PasuSpacing.lg),
              PasuButton(
                label: _saving ? 'Saving...' : 'Save farming profile',
                icon: Icons.check_circle_outline_rounded,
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
