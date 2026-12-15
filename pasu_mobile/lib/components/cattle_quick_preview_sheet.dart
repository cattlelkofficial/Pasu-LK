import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../models/app_error.dart';
import '../models/cattle_listing.dart';
import '../providers/marketplace_provider.dart';
import '../routing/app_routes.dart';
import '../services/formatting_service.dart';
import '../theme/pasu_spacing.dart';
import '../theme/pasu_typography.dart';
import '../widgets/pasu_button.dart';
import '../widgets/pasu_motion.dart';
import '../widgets/pasu_overlays.dart';
import 'cattle_chat_helper.dart';
import 'cattle_health_specs_card.dart';
import 'cattle_image_gallery.dart';
import 'cattle_seller_card.dart';

/// Toggles a listing bookmark with auth gating and undo/saved SnackBar feedback.
Future<void> toggleCattleBookmarkWithFeedback({
  required BuildContext context,
  required WidgetRef ref,
  required CattleListing listing,
}) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final router = GoRouter.maybeOf(context);
  final messenger = ScaffoldMessenger.maybeOf(context);

  try {
    final nowSaved = await ref
        .read(savedIdsProvider.notifier)
        .toggleFavourite(listing.id);
    if (!context.mounted) return;
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text(
            nowSaved
                ? 'Saved ${listing.title}'
                : 'Removed ${listing.title} from saved',
          ),
          action: SnackBarAction(
            label: nowSaved ? 'View' : 'Undo',
            onPressed: () {
              if (nowSaved) {
                if (context.mounted) {
                  context.push(AppRoutes.saved);
                } else {
                  router?.push(AppRoutes.saved);
                }
              } else {
                container
                    .read(savedIdsProvider.notifier)
                    .toggleFavourite(listing.id)
                    .catchError((_) => false);
              }
            },
          ),
        ),
      );
  } on AppError catch (error) {
    if (!context.mounted) return;
    final needsLogin = error.code == 'auth_required';
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(error.message),
          action: needsLogin
              ? SnackBarAction(
                  label: 'Sign in',
                  onPressed: () {
                    if (context.mounted) {
                      context.push(AppRoutes.login);
                    } else {
                      router?.push(AppRoutes.login);
                    }
                  },
                )
              : null,
        ),
      );
  } catch (_) {
    if (!context.mounted) return;
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Unable to update saved listing. Try again.'),
        ),
      );
  }
}

/// Shared modal quick-preview sheet for inspecting livestock details from any catalog list.
Future<void> showCattleQuickPreviewSheet({
  required BuildContext context,
  required CattleListing listing,
}) {
  final hostContext = context;
  final container = ProviderScope.containerOf(hostContext, listen: false);
  final hostRouter = GoRouter.maybeOf(hostContext);
  return showPasuBottomSheet<void>(
    context: context,
    builder: (sheetContext) => Consumer(
      builder: (context, ref, _) {
        final savedIds = ref.watch(savedIdsProvider).asData?.value ?? const {};
        final isSaved = savedIds.contains(listing.id);

        return DraggableScrollableSheet(
          initialChildSize: 0.78,
          minChildSize: 0.5,
          maxChildSize: 0.94,
          expand: false,
          builder: (context, scrollController) => ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(
              PasuSpacing.md,
              0,
              PasuSpacing.md,
              PasuSpacing.xl,
            ),
            children: [
              CattleImageGallery(
                images: listing.images,
                height: 215,
                borderRadius: BorderRadius.circular(PasuSpacing.radiusLg),
                fallbackBreed: listing.breed,
                enableFullscreen: listing.images.isNotEmpty,
              ),
              const SizedBox(height: PasuSpacing.md),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          listing.title,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          FormattingService.formatLkr(listing.askingPriceLkr),
                          style: PasuTypography.priceStyle(
                            context,
                            fontSize: 20,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: PasuSpacing.xs),
                  IconButton.filledTonal(
                    tooltip: isSaved ? 'Remove bookmark' : 'Save listing',
                    onPressed: () => toggleCattleBookmarkWithFeedback(
                      context: hostContext.mounted ? hostContext : context,
                      ref: ref,
                      listing: listing,
                    ),
                    icon: AnimatedSwitcher(
                      duration: PasuMotion.fast,
                      transitionBuilder: (child, anim) =>
                          ScaleTransition(scale: anim, child: child),
                      child: Icon(
                        isSaved
                            ? Icons.bookmark_rounded
                            : Icons.bookmark_border_rounded,
                        key: ValueKey(isSaved),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: PasuSpacing.md),
              CattleHealthSpecsCard(listing: listing),
              const SizedBox(height: PasuSpacing.md),
              CattleSellerCard(
                sellerName: listing.sellerName,
                locationLabel: '${listing.city}, ${listing.district}',
                isVerified: listing.sellerVerified,
                onSendEnquiry: () {
                  Navigator.of(sheetContext).pop();
                  hostRouter?.push(AppRoutes.listingDetailPath(listing.id));
                },
                onMessageSeller: () {
                  Navigator.of(sheetContext).pop();
                  openCattleConversationWithContainer(
                    context: hostContext,
                    container: container,
                    listing: listing,
                  );
                },
              ),
              const SizedBox(height: PasuSpacing.md),
              PasuButton(
                label: 'Open Full Details',
                icon: Icons.open_in_new_rounded,
                variant: PasuButtonVariant.outlined,
                fullWidth: true,
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  hostRouter?.push(AppRoutes.listingDetailPath(listing.id));
                },
              ),
            ],
          ),
        );
      },
    ),
  );
}
