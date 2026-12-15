import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../models/app_error.dart';
import '../models/cattle_listing.dart';
import '../providers/seller_provider.dart';
import '../providers/service_providers.dart';
import '../repositories/cattle_repository.dart';
import '../routing/app_routes.dart';
import '../theme/pasu_spacing.dart';
import '../widgets/pasu_badge.dart';
import '../widgets/pasu_overlays.dart';

/// Prompts the seller to confirm removing [listing] and, on confirmation,
/// deletes/deactivates it in Supabase, cleans listing storage, and refreshes feeds.
///
/// Returns `true` when the listing was deleted or deactivated, or `false` if cancelled/failed.
Future<bool> confirmAndRemoveCattleListing({
  required BuildContext context,
  required CattleListing listing,
  bool popOnSuccess = false,
}) async {
  final scheme = Theme.of(context).colorScheme;
  final confirmed = await showPasuDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      icon: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: scheme.errorContainer,
          shape: BoxShape.circle,
        ),
        child: Icon(Icons.delete_outline_rounded, color: scheme.error),
      ),
      title: const Text('Remove cattle listing?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (listing.isApproved) ...[
            const PasuBadge(
              label: 'Live on marketplace',
              tone: PasuBadgeTone.warning,
              icon: Icons.public_outlined,
              compact: true,
            ),
            const SizedBox(height: PasuSpacing.sm),
          ],
          Text(
            'Removing "${listing.title}" removes it from the marketplace along with its uploaded photos, saved shortlists, buyer chats, and open enquiries.',
            style: Theme.of(dialogContext).textTheme.bodyMedium,
          ),
          const SizedBox(height: PasuSpacing.xs),
          Text(
            'If completed transaction records or reports exist, the listing will be hidden instead to preserve history.',
            style: Theme.of(dialogContext).textTheme.bodySmall?.copyWith(
              color: Theme.of(dialogContext).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: scheme.error,
            foregroundColor: scheme.onError,
          ),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('Remove'),
        ),
      ],
    ),
  );

  if (confirmed != true || !context.mounted) return false;

  final container = ProviderScope.containerOf(context, listen: false);
  final messenger = ScaffoldMessenger.maybeOf(context);
  final router = GoRouter.maybeOf(context);
  final navigator = Navigator.maybeOf(context);

  try {
    final outcome = await container
        .read(cattleRepositoryProvider)
        .removeOwnListing(listing.id);

    invalidateListingMutationProvidersFromContainer(
      container,
      listingId: listing.id,
    );

    if (context.mounted && popOnSuccess) {
      if (router != null) {
        if (router.canPop()) {
          router.pop();
        } else {
          router.go(AppRoutes.sellerDashboard);
        }
      } else if (navigator != null && navigator.canPop()) {
        navigator.pop();
      }
    }

    final message = switch (outcome) {
      ListingRemovalOutcome.deleted =>
        'Removed "${listing.title}" permanently.',
      ListingRemovalOutcome.deactivated =>
        '"${listing.title}" was hidden from the marketplace to preserve transaction records.',
    };

    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));

    return true;
  } on AppError catch (error) {
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(error.message)));
    return false;
  } catch (error) {
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(AppError.userMessage(error))));
    return false;
  }
}
