import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../models/app_error.dart';
import '../models/cattle_listing.dart';
import '../providers/auth_provider.dart';
import '../providers/seller_provider.dart';
import '../providers/service_providers.dart';
import '../routing/app_routes.dart';
import '../services/formatting_service.dart';
import '../theme/pasu_spacing.dart';
import '../theme/pasu_typography.dart';
import '../widgets/pasu_button.dart';
import '../widgets/pasu_card.dart';
import '../widgets/pasu_overlays.dart';

/// Opens an animated modal bottom sheet allowing signed-in buyers to send a direct enquiry
/// to the seller on `public.enquiries`.
Future<void> showSendEnquirySheet({
  required BuildContext context,
  required CattleListing listing,
}) {
  return showPasuBottomSheet<void>(
    context: context,
    builder: (sheetContext) =>
        _SendEnquirySheet(listing: listing, parentContext: context),
  );
}

class _SendEnquirySheet extends ConsumerStatefulWidget {
  const _SendEnquirySheet({required this.listing, required this.parentContext});

  final CattleListing listing;
  final BuildContext parentContext;

  @override
  ConsumerState<_SendEnquirySheet> createState() => _SendEnquirySheetState();
}

class _SendEnquirySheetState extends ConsumerState<_SendEnquirySheet> {
  final TextEditingController _controller = TextEditingController();
  bool _submitting = false;
  String? _errorMessage;

  static const List<String> _quickPrompts = [
    'Is this animal still available?',
    'Can I arrange a farm visit to inspect?',
    'Please share recent milk yield and vaccination records.',
  ];

  @override
  void initState() {
    super.initState();
    _controller.text =
        'Hi ${widget.listing.sellerName}, I am interested in ${widget.listing.title}. Is it still available?';
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      setState(() => _errorMessage = 'Enter a message before sending.');
      return;
    }

    final container = ProviderScope.containerOf(context, listen: false);
    final parentRouter = GoRouter.maybeOf(widget.parentContext);
    final parentMessenger = ScaffoldMessenger.maybeOf(widget.parentContext);

    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    try {
      await container
          .read(enquiriesRepositoryProvider)
          .createEnquiry(
            listingId: widget.listing.id,
            sellerId: widget.listing.sellerId,
            message: text,
          );

      container.invalidate(myEnquiriesProvider);

      if (!mounted) return;
      Navigator.of(context).pop();

      if (widget.parentContext.mounted) {
        parentMessenger
          ?..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: const Text('Enquiry sent to the seller.'),
              action: SnackBarAction(
                label: 'View',
                onPressed: () {
                  if (widget.parentContext.mounted) {
                    widget.parentContext.push(AppRoutes.sellerEnquiries);
                  } else {
                    parentRouter?.push(AppRoutes.sellerEnquiries);
                  }
                },
              ),
            ),
          );
      }
    } on AppError catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _errorMessage = 'Unable to send enquiry. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final scheme = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        PasuSpacing.md,
        0,
        PasuSpacing.md,
        PasuSpacing.lg + bottomInset,
      ),
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Send Enquiry',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: PasuSpacing.xxs),
            Text(
              'Ask ${widget.listing.sellerName} about availability, farm visits, or health records.',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: PasuSpacing.md),
            PasuCard(
              backgroundColor: scheme.surfaceContainerLow,
              elevated: false,
              padding: const EdgeInsets.all(PasuSpacing.sm),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.listing.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${widget.listing.breed} · ${widget.listing.city}, ${widget.listing.district}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: PasuSpacing.xs),
                  Flexible(
                    flex: 0,
                    child: Text(
                      FormattingService.formatLkr(
                        widget.listing.askingPriceLkr,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: PasuTypography.priceStyle(context, fontSize: 15),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: PasuSpacing.md),
            if (!authState.isAuthenticated) ...[
              Text(
                'Sign in to send an enquiry and track seller responses in your account.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: PasuSpacing.md),
              PasuButton(
                label: 'Sign in to enquire',
                icon: Icons.login_rounded,
                fullWidth: true,
                onPressed: () {
                  Navigator.of(context).pop();
                  widget.parentContext.push(AppRoutes.login);
                },
              ),
            ] else ...[
              Wrap(
                spacing: PasuSpacing.xs,
                runSpacing: PasuSpacing.xs,
                children: [
                  for (final prompt in _quickPrompts)
                    ActionChip(
                      label: Text(prompt),
                      onPressed: _submitting
                          ? null
                          : () {
                              _controller.text = prompt;
                              setState(() => _errorMessage = null);
                            },
                    ),
                ],
              ),
              const SizedBox(height: PasuSpacing.sm),
              TextField(
                controller: _controller,
                enabled: !_submitting,
                minLines: 3,
                maxLines: 5,
                maxLength: 2000,
                decoration: InputDecoration(
                  labelText: 'Message to seller',
                  hintText: 'Write your question about this animal...',
                  errorText: _errorMessage,
                ),
              ),
              const SizedBox(height: PasuSpacing.md),
              PasuButton(
                label: 'Send Enquiry',
                icon: Icons.send_rounded,
                isLoading: _submitting,
                fullWidth: true,
                onPressed: _submitting ? null : _submit,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
