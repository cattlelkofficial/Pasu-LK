import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../components/cattle_listing_removal_helper.dart';
import '../../config/sri_lanka_constants.dart';
import '../../models/app_error.dart';
import '../../models/cattle_listing.dart';
import '../../providers/auth_provider.dart';
import '../../providers/seller_provider.dart';
import '../../providers/service_providers.dart';
import '../../routing/app_routes.dart';
import '../../theme/pasu_colors.dart';
import '../../theme/pasu_spacing.dart';
import '../../widgets/pasu_app_bar.dart';
import '../../widgets/pasu_badge.dart';
import '../../widgets/pasu_button.dart';
import '../../widgets/pasu_card.dart';
import '../../widgets/pasu_district_picker.dart';
import '../../widgets/pasu_motion.dart';
import '../../widgets/pasu_state_views.dart';
import '../../widgets/pasu_text_field.dart';

/// Create or edit cattle listing screen (`/seller/create` & `/seller/edit/:id`).
class CreateEditListingScreen extends ConsumerStatefulWidget {
  const CreateEditListingScreen({super.key, this.listingId});

  final String? listingId;

  bool get isEditing => listingId != null && listingId!.trim().isNotEmpty;

  @override
  ConsumerState<CreateEditListingScreen> createState() =>
      _CreateEditListingScreenState();
}

class _CreateEditListingScreenState
    extends ConsumerState<CreateEditListingScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final ImagePicker _imagePicker = ImagePicker();

  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _customBreedController = TextEditingController();
  final TextEditingController _ageYearsController = TextEditingController(
    text: '4',
  );
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _dailyYieldController = TextEditingController(
    text: '0',
  );
  final TextEditingController _morningYieldController = TextEditingController();
  final TextEditingController _eveningYieldController = TextEditingController();

  String _breedChoice = SriLankaConstants.commonBreeds.first;
  String _gender = 'Female';
  String _district = 'Kandy';
  String _healthCondition = 'Excellent';
  String _vaccinationStatus = 'Up to date';
  String _pregnancyStatus = 'Not applicable';

  bool _populated = false;
  bool _submitting = false;
  String? _submitError;
  String? _createdListingId;

  CattleListing? _loadedListing;
  final Set<String> _removedImageIds = <String>{};
  final List<({XFile file, Uint8List bytes})> _newPhotos = [];

  String? get _effectiveListingId =>
      widget.isEditing ? widget.listingId!.trim() : _createdListingId;

  static const List<String> _healthOptions = [
    'Excellent',
    'Good',
    'Needs attention',
  ];

  static const List<String> _vaccinationOptions = [
    'Up to date',
    'Partially complete',
    'Not vaccinated',
  ];

  static const List<String> _pregnancyOptions = [
    'Not applicable',
    'Pregnant',
    'Not pregnant',
  ];

  @override
  void initState() {
    super.initState();
    final profile = ref.read(authProvider).profile;
    if (profile != null) {
      if ((profile.district ?? '').trim().isNotEmpty) {
        _district = profile.district!.trim();
      }
      if ((profile.city ?? '').trim().isNotEmpty) {
        _cityController.text = profile.city!.trim();
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _customBreedController.dispose();
    _ageYearsController.dispose();
    _priceController.dispose();
    _cityController.dispose();
    _descriptionController.dispose();
    _dailyYieldController.dispose();
    _morningYieldController.dispose();
    _eveningYieldController.dispose();
    super.dispose();
  }

  void _populateFromListing(CattleListing listing) {
    if (_populated) return;
    _populated = true;
    _loadedListing = listing;

    _titleController.text = listing.title;
    if (SriLankaConstants.commonBreeds.contains(listing.breed) &&
        listing.breed != 'Other') {
      _breedChoice = listing.breed;
    } else {
      _breedChoice = 'Other';
      _customBreedController.text = listing.breed;
    }
    _gender = listing.gender == 'Male' ? 'Male' : 'Female';
    final years = (listing.estimatedAgeMonths ?? 48) / 12.0;
    _ageYearsController.text = years % 1 == 0
        ? years.toInt().toString()
        : years.toStringAsFixed(1);
    _priceController.text = listing.askingPriceLkr.toStringAsFixed(0);
    _district = listing.district;
    _cityController.text = listing.city;
    _descriptionController.text = listing.description;
    _dailyYieldController.text = listing.dailyYieldLiters.toStringAsFixed(
      listing.dailyYieldLiters % 1 == 0 ? 0 : 1,
    );
    _morningYieldController.text = listing.morningYieldLiters > 0
        ? listing.morningYieldLiters.toString()
        : '';
    _eveningYieldController.text = listing.eveningYieldLiters > 0
        ? listing.eveningYieldLiters.toString()
        : '';
    _healthCondition = _healthOptions.contains(listing.healthCondition)
        ? listing.healthCondition
        : _healthOptions.first;
    _vaccinationStatus = _vaccinationOptions.contains(listing.vaccinationStatus)
        ? listing.vaccinationStatus
        : _vaccinationOptions.first;
    final preg = listing.pregnancyStatus ?? 'Not applicable';
    _pregnancyStatus = _pregnancyOptions.contains(preg)
        ? preg
        : _pregnancyOptions.first;
  }

  int get _keptExistingCount {
    final images = _loadedListing?.images ?? const <CattleImage>[];
    return images
        .where((img) => img.id == null || !_removedImageIds.contains(img.id))
        .length;
  }

  int get _totalPhotoCount => _keptExistingCount + _newPhotos.length;

  Future<void> _pickGalleryPhotos(int maxPhotos) async {
    final remaining = maxPhotos - _totalPhotoCount;
    if (remaining <= 0) return;

    try {
      final picked = await _imagePicker.pickMultiImage(
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (picked.isEmpty) return;

      final added = <({XFile file, Uint8List bytes})>[];
      for (final file in picked.take(remaining)) {
        final bytes = await file.readAsBytes();
        if (bytes.length > 10 * 1024 * 1024) {
          if (mounted) {
            setState(
              () => _submitError =
                  '"${file.name}" exceeds the 10 MB per-photo limit.',
            );
          }
          continue;
        }
        added.add((file: file, bytes: bytes));
      }
      if (mounted && added.isNotEmpty) {
        setState(() {
          _newPhotos.addAll(added);
          _submitError = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _submitError = 'Unable to pick images from your gallery.',
        );
      }
    }
  }

  Future<void> _capturePhoto(int maxPhotos) async {
    if (_totalPhotoCount >= maxPhotos) return;
    try {
      final file = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (bytes.length > 10 * 1024 * 1024) {
        if (mounted) {
          setState(
            () => _submitError =
                'Captured photo exceeds the 10 MB per-photo limit.',
          );
        }
        return;
      }
      if (mounted) {
        setState(() {
          _newPhotos.add((file: file, bytes: bytes));
          _submitError = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _submitError = 'Unable to open camera on this device.');
      }
    }
  }

  CattleListingInput? _buildValidatedInput(int maxPhotos) {
    if (!_formKey.currentState!.validate()) {
      return null;
    }

    final breed = _breedChoice == 'Other'
        ? _customBreedController.text.trim()
        : _breedChoice;
    final ageYears = double.tryParse(_ageYearsController.text.trim()) ?? -1;
    final ageMonths = (ageYears * 12).round();
    final price = double.tryParse(_priceController.text.trim()) ?? -1;
    final dailyYield = double.tryParse(_dailyYieldController.text.trim()) ?? 0;
    final morningYield =
        double.tryParse(_morningYieldController.text.trim()) ?? 0;
    final eveningYield =
        double.tryParse(_eveningYieldController.text.trim()) ?? 0;

    final input = CattleListingInput(
      title: _titleController.text.trim(),
      breed: breed,
      gender: _gender,
      estimatedAgeMonths: ageMonths,
      askingPriceLkr: price,
      dailyYieldLiters: dailyYield,
      morningYieldLiters: morningYield,
      eveningYieldLiters: eveningYield,
      district: _district,
      city: _cityController.text.trim(),
      description: _descriptionController.text.trim(),
      healthCondition: _healthCondition,
      vaccinationStatus: _vaccinationStatus,
      pregnancyStatus: _pregnancyStatus,
    );

    final error = input.validate(
      totalPhotoCount: _totalPhotoCount,
      maxPhotos: maxPhotos,
    );
    if (error != null) {
      setState(() => _submitError = error);
      return null;
    }
    return input;
  }

  Future<void> _submit({required bool asDraft, required int maxPhotos}) async {
    final input = _buildValidatedInput(maxPhotos);
    if (input == null) return;

    final container = ProviderScope.containerOf(context, listen: false);
    final editingId = _effectiveListingId;

    setState(() {
      _submitting = true;
      _submitError = null;
    });

    try {
      final repo = container.read(cattleRepositoryProvider);
      if (editingId != null) {
        await repo.updateListing(
          listingId: editingId,
          input: input,
          removedImageIds: _removedImageIds.toList(),
          keptImageCount: _keptExistingCount,
          newPhotos: _newPhotos.map((p) => p.file).toList(),
          targetStatus: asDraft ? 'draft' : 'pending',
        );
        invalidateListingMutationProvidersFromContainer(
          container,
          listingId: editingId,
        );
      } else {
        final createdId = await repo.createListing(
          input: input,
          photos: _newPhotos.map((p) => p.file).toList(),
          asDraft: asDraft,
        );
        invalidateListingMutationProvidersFromContainer(
          container,
          listingId: createdId,
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              asDraft
                  ? 'Listing saved as a draft.'
                  : 'Listing submitted for verification review.',
            ),
          ),
        );
      final router = GoRouter.maybeOf(context);
      if (router != null) {
        if (router.canPop()) {
          router.pop();
        } else {
          router.go(AppRoutes.home);
        }
      }
    } on ListingPhotoUploadError catch (error) {
      _createdListingId ??= error.listingId;
      invalidateListingMutationProvidersFromContainer(
        container,
        listingId: error.listingId,
      );
      if (mounted) setState(() => _submitError = error.message);
    } on AppError catch (error) {
      if (mounted) setState(() => _submitError = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _submitError = 'Unable to save cattle listing. Try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxPhotos = ref.watch(maxListingImagesProvider).asData?.value ?? 6;
    final profile = ref.watch(authProvider).profile;

    if (widget.isEditing) {
      final editableAsync = ref.watch(
        editableListingProvider(widget.listingId!),
      );
      return editableAsync.when(
        loading: () => const Scaffold(
          appBar: PasuAppBar(title: 'Edit Listing', showBrandMark: false),
          body: PasuLoadingView(message: 'Loading listing details...'),
        ),
        error: (error, _) => Scaffold(
          appBar: const PasuAppBar(title: 'Edit Listing', showBrandMark: false),
          body: Center(
            child: SingleChildScrollView(
              padding: PasuSpacing.screenPadding,
              child: PasuErrorView(
                title: 'Cannot edit listing',
                message: AppError.userMessage(error),
                onRetry: () =>
                    ref.invalidate(editableListingProvider(widget.listingId!)),
              ),
            ),
          ),
        ),
        data: (listing) {
          if (listing == null) {
            return Scaffold(
              appBar: const PasuAppBar(
                title: 'Edit Listing',
                showBrandMark: false,
              ),
              body: Center(
                child: SingleChildScrollView(
                  padding: PasuSpacing.screenPadding,
                  child: PasuEmptyView(
                    icon: Icons.edit_off_outlined,
                    title: 'Listing not editable',
                    description:
                        'This listing was not found under your seller account.',
                    actionLabel: 'Back to Seller Hub',
                    onAction: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.push(AppRoutes.sellerDashboard);
                      }
                    },
                  ),
                ),
              ),
            );
          }
          if (!listing.canSellerEdit) {
            return Scaffold(
              appBar: const PasuAppBar(
                title: 'Edit Listing',
                showBrandMark: false,
              ),
              body: Center(
                child: SingleChildScrollView(
                  padding: PasuSpacing.screenPadding,
                  child: PasuEmptyView(
                    icon: Icons.lock_outline_rounded,
                    title: 'Approved listing locked',
                    description: 'Approved or completed listings cannot be modified by sellers under marketplace review rules.',
                    actionLabel: 'View Details',
                    onAction: () =>
                        context.push(AppRoutes.listingDetailPath(listing.id)),
                  ),
                ),
              ),
            );
          }
          _populateFromListing(listing);
          return _buildFormScaffold(
            context: context,
            maxPhotos: maxPhotos,
            profileComplete: profile?.isProfileComplete ?? true,
          );
        },
      );
    }

    return _buildFormScaffold(
      context: context,
      maxPhotos: maxPhotos,
      profileComplete: profile?.isProfileComplete ?? true,
    );
  }

  Widget _buildFormScaffold({
    required BuildContext context,
    required int maxPhotos,
    required bool profileComplete,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final existingImages = (_loadedListing?.images ?? const <CattleImage>[])
        .where((img) => img.id == null || !_removedImageIds.contains(img.id))
        .toList();

    return Scaffold(
      appBar: PasuAppBar(
        title: widget.isEditing ? 'Edit Listing' : 'Create Cattle Listing',
        showBrandMark: false,
        actions: [
          if (widget.isEditing && _loadedListing != null)
            IconButton(
              tooltip: 'Remove listing',
              icon: Icon(Icons.delete_outline_rounded, color: scheme.error),
              onPressed: _submitting
                  ? null
                  : () async {
                      setState(() => _submitting = true);
                      try {
                        await confirmAndRemoveCattleListing(
                          context: context,
                          listing: _loadedListing!,
                          popOnSuccess: true,
                        );
                      } finally {
                        if (mounted) setState(() => _submitting = false);
                      }
                    },
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(
            PasuSpacing.md,
            PasuSpacing.md,
            PasuSpacing.md,
            100,
          ),
          children: [
            if (!profileComplete) ...[
              PasuCard(
                backgroundColor: scheme.primaryContainer.withValues(alpha: 0.4),
                borderColor: PasuColors.successBorder,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      color: PasuColors.warningText,
                    ),
                    const SizedBox(width: PasuSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Profile details required to publish',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          Text(
                            'Complete name, email, phone, district, and city before publishing.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: PasuSpacing.xs),
                    TextButton(
                      onPressed: () => context.push(AppRoutes.editProfile),
                      child: const Text('Update'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: PasuSpacing.md),
            ],
            if (_loadedListing?.isRejected == true &&
                (_loadedListing?.rejectionReason?.trim().isNotEmpty ??
                    false)) ...[
              PasuCard(
                backgroundColor: scheme.errorContainer.withValues(alpha: 0.4),
                borderColor: scheme.error.withValues(alpha: 0.25),
                elevated: false,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: PasuColors.errorLight,
                    ),
                    const SizedBox(width: PasuSpacing.sm),
                    Expanded(
                      child: Text(
                        'Admin feedback: ${_loadedListing!.rejectionReason!}',
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: PasuColors.errorLight),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: PasuSpacing.md),
            ],
            if (_submitError != null) ...[
              PasuErrorView(
                title: 'Check listing details',
                message: _submitError!,
              ),
              const SizedBox(height: PasuSpacing.md),
            ],
            PasuFadeSlideIn(
              index: 0,
              child: PasuCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '1. Cattle Details',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: PasuSpacing.sm),
                    PasuTextField(
                      controller: _titleController,
                      label: 'Listing title',
                      hintText: 'e.g. Nanda — High-yield Jersey Cross Cow',
                      prefixIcon: Icons.pets_outlined,
                      enabled: !_submitting,
                      validator: (value) {
                        final trimmed = value?.trim() ?? '';
                        if (trimmed.length < 2 || trimmed.length > 120) {
                          return 'Enter a title between 2 and 120 characters.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: PasuSpacing.sm),
                    PasuSearchablePickerField(
                      label: 'Breed',
                      value: _breedChoice,
                      options: SriLankaConstants.commonBreeds,
                      prefixIcon: Icons.category_outlined,
                      enabled: !_submitting,
                      onSelected: (value) =>
                          setState(() => _breedChoice = value),
                    ),
                    if (_breedChoice == 'Other') ...[
                      const SizedBox(height: PasuSpacing.sm),
                      PasuTextField(
                        controller: _customBreedController,
                        label: 'Custom breed name',
                        enabled: !_submitting,
                        validator: (value) =>
                            (value == null || value.trim().isEmpty)
                            ? 'Enter the cattle breed name.'
                            : null,
                      ),
                    ],
                    const SizedBox(height: PasuSpacing.sm),
                    Text(
                      'Gender',
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                    const SizedBox(height: PasuSpacing.xxs),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(value: 'Female', label: Text('Female')),
                          ButtonSegment(value: 'Male', label: Text('Male')),
                        ],
                        selected: {_gender},
                        onSelectionChanged: _submitting
                            ? null
                            : (selection) =>
                                  setState(() => _gender = selection.first),
                      ),
                    ),
                    const SizedBox(height: PasuSpacing.sm),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: PasuTextField(
                            controller: _ageYearsController,
                            label: 'Age (years)',
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            enabled: !_submitting,
                            validator: (value) {
                              final parsed = double.tryParse(
                                value?.trim() ?? '',
                              );
                              if (parsed == null || parsed < 0 || parsed > 30) {
                                return '0–30 yrs';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: PasuSpacing.sm),
                        Expanded(
                          child: PasuTextField(
                            controller: _priceController,
                            label: 'Asking price (LKR)',
                            keyboardType: TextInputType.number,
                            enabled: !_submitting,
                            validator: (value) {
                              final parsed = double.tryParse(
                                value?.trim() ?? '',
                              );
                              if (parsed == null || parsed <= 0) {
                                return 'Price > 0';
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: PasuSpacing.sm),
                    PasuSearchablePickerField.district(
                      value: _district,
                      enabled: !_submitting,
                      onSelected: (value) => setState(() => _district = value),
                    ),
                    const SizedBox(height: PasuSpacing.sm),
                    PasuTextField(
                      controller: _cityController,
                      label: 'City / area',
                      hintText: 'e.g. Gampola',
                      prefixIcon: Icons.location_city_outlined,
                      enabled: !_submitting,
                      validator: (value) =>
                          (value == null || value.trim().isEmpty)
                          ? 'Enter city or town.'
                          : null,
                    ),
                    const SizedBox(height: PasuSpacing.sm),
                    PasuTextField(
                      controller: _descriptionController,
                      label: 'Description',
                      hintText: 'Feeding routine, temperament, calving history, and farm notes',
                      maxLines: 4,
                      enabled: !_submitting,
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '2. Production & Health',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: PasuSpacing.sm),
                    PasuTextField(
                      controller: _dailyYieldController,
                      label: 'Daily milk yield (litres)',
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      enabled: !_submitting,
                      validator: (value) {
                        final parsed = double.tryParse(value?.trim() ?? '');
                        if (parsed == null || parsed < 0) {
                          return 'Enter 0 or higher';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: PasuSpacing.sm),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: PasuTextField(
                            controller: _morningYieldController,
                            label: 'AM yield (L, opt.)',
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            enabled: !_submitting,
                          ),
                        ),
                        const SizedBox(width: PasuSpacing.sm),
                        Expanded(
                          child: PasuTextField(
                            controller: _eveningYieldController,
                            label: 'PM yield (L, opt.)',
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            enabled: !_submitting,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: PasuSpacing.sm),
                    DropdownButtonFormField<String>(
                      initialValue: _healthCondition,
                      decoration: const InputDecoration(
                        labelText: 'Health condition',
                      ),
                      items: _healthOptions
                          .map(
                            (item) => DropdownMenuItem(
                              value: item,
                              child: Text(item),
                            ),
                          )
                          .toList(),
                      onChanged: _submitting
                          ? null
                          : (v) {
                              if (v != null) {
                                setState(() => _healthCondition = v);
                              }
                            },
                    ),
                    const SizedBox(height: PasuSpacing.sm),
                    DropdownButtonFormField<String>(
                      initialValue: _vaccinationStatus,
                      decoration: const InputDecoration(
                        labelText: 'Vaccination status',
                      ),
                      items: _vaccinationOptions
                          .map(
                            (item) => DropdownMenuItem(
                              value: item,
                              child: Text(item),
                            ),
                          )
                          .toList(),
                      onChanged: _submitting
                          ? null
                          : (v) {
                              if (v != null) {
                                setState(() => _vaccinationStatus = v);
                              }
                            },
                    ),
                    const SizedBox(height: PasuSpacing.sm),
                    DropdownButtonFormField<String>(
                      initialValue: _pregnancyStatus,
                      decoration: const InputDecoration(
                        labelText: 'Pregnancy status',
                      ),
                      items: _pregnancyOptions
                          .map(
                            (item) => DropdownMenuItem(
                              value: item,
                              child: Text(item),
                            ),
                          )
                          .toList(),
                      onChanged: _submitting
                          ? null
                          : (v) {
                              if (v != null) {
                                setState(() => _pregnancyStatus = v);
                              }
                            },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: PasuSpacing.md),
            PasuFadeSlideIn(
              index: 2,
              child: PasuCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '3. Cattle Photographs',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        PasuBadge(
                          label: '$_totalPhotoCount / $maxPhotos',
                          tone: PasuBadgeTone.neutral,
                          compact: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: PasuSpacing.xxs),
                    Text(
                      'Add clear photos up to 10 MB each. First photo is shown as the cover.',
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: PasuSpacing.sm),
                    Wrap(
                      spacing: PasuSpacing.xs,
                      runSpacing: PasuSpacing.xs,
                      children: [
                        OutlinedButton.icon(
                          onPressed:
                              (_submitting || _totalPhotoCount >= maxPhotos)
                              ? null
                              : () => _pickGalleryPhotos(maxPhotos),
                          icon: const Icon(
                            Icons.photo_library_outlined,
                            size: 18,
                          ),
                          label: const Text('Gallery'),
                        ),
                        OutlinedButton.icon(
                          onPressed:
                              (_submitting || _totalPhotoCount >= maxPhotos)
                              ? null
                              : () => _capturePhoto(maxPhotos),
                          icon: const Icon(
                            Icons.photo_camera_outlined,
                            size: 18,
                          ),
                          label: const Text('Camera'),
                        ),
                      ],
                    ),
                    if (existingImages.isNotEmpty || _newPhotos.isNotEmpty) ...[
                      const SizedBox(height: PasuSpacing.sm),
                      Wrap(
                        spacing: PasuSpacing.xs,
                        runSpacing: PasuSpacing.xs,
                        children: [
                          for (var i = 0; i < existingImages.length; i++)
                            _PhotoPreviewTile(
                              isCover: i == 0,
                              onRemove: _submitting
                                  ? null
                                  : () {
                                      final id = existingImages[i].id;
                                      if (id != null) {
                                        setState(
                                          () => _removedImageIds.add(id),
                                        );
                                      }
                                    },
                              child: Image.network(
                                existingImages[i].imageUrl,
                                fit: BoxFit.cover,
                                cacheWidth: 360,
                                gaplessPlayback: true,
                              ),
                            ),
                          for (var i = 0; i < _newPhotos.length; i++)
                            _PhotoPreviewTile(
                              isCover: existingImages.isEmpty && i == 0,
                              onRemove: _submitting
                                  ? null
                                  : () =>
                                        setState(() => _newPhotos.removeAt(i)),
                              child: Image.memory(
                                _newPhotos[i].bytes,
                                fit: BoxFit.cover,
                                cacheWidth: 360,
                                gaplessPlayback: true,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.surface,
            boxShadow: PasuShadows.dock,
            border: Border(top: BorderSide(color: scheme.outlineVariant)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              PasuSpacing.md,
              PasuSpacing.sm,
              PasuSpacing.md,
              PasuSpacing.sm,
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: PasuButton(
                    label: 'Save Draft',
                    variant: PasuButtonVariant.outlined,
                    compact: true,
                    isLoading: _submitting,
                    onPressed: _submitting
                        ? null
                        : () => _submit(asDraft: true, maxPhotos: maxPhotos),
                  ),
                ),
                const SizedBox(width: PasuSpacing.sm),
                Expanded(
                  flex: 3,
                  child: PasuButton(
                    label: widget.isEditing
                        ? 'Resubmit Review'
                        : 'Submit Review',
                    icon: Icons.check_circle_outline_rounded,
                    compact: true,
                    isLoading: _submitting,
                    onPressed: _submitting
                        ? null
                        : () => _submit(asDraft: false, maxPhotos: maxPhotos),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PhotoPreviewTile extends StatelessWidget {
  const _PhotoPreviewTile({
    required this.isCover,
    required this.onRemove,
    required this.child,
  });

  final bool isCover;
  final VoidCallback? onRemove;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(PasuSpacing.radiusMd),
          child: SizedBox(width: 92, height: 92, child: child),
        ),
        if (isCover)
          Positioned(
            left: 4,
            bottom: 4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: PasuColors.primary,
                borderRadius: BorderRadius.circular(PasuSpacing.radiusPill),
              ),
              child: Text(
                'Cover',
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: Colors.white),
              ),
            ),
          ),
        if (onRemove != null)
          Positioned(
            top: 4,
            right: 4,
            child: Material(
              color: Colors.black54,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onRemove,
                child: const Padding(
                  padding: EdgeInsets.all(5),
                  child: Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
