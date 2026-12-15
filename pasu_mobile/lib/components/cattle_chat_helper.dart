import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../models/app_error.dart';
import '../models/cattle_listing.dart';
import '../providers/auth_provider.dart';
import '../providers/communication_provider.dart';
import '../providers/service_providers.dart';
import '../routing/app_routes.dart';

/// Opens or creates a private 1:1 buyer-seller conversation for [listing].
Future<void> openCattleConversation({
  required BuildContext context,
  required WidgetRef ref,
  required CattleListing listing,
}) {
  return openCattleConversationWithContainer(
    context: context,
    container: ProviderScope.containerOf(context, listen: false),
    listing: listing,
  );
}

/// Container-safe variant for bottom sheets that pop before navigation completes.
Future<void> openCattleConversationWithContainer({
  required BuildContext context,
  required ProviderContainer container,
  required CattleListing listing,
}) async {
  final auth = container.read(authProvider);
  final listingPath = AppRoutes.listingDetailPath(listing.id);
  final router = GoRouter.maybeOf(context);
  final messenger = ScaffoldMessenger.maybeOf(context);

  if (!auth.isAuthenticated) {
    router?.push(
      Uri(
        path: AppRoutes.login,
        queryParameters: {'from': listingPath},
      ).toString(),
    );
    return;
  }

  if (auth.user?.id == listing.sellerId) {
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'This is your listing. Buyer chats will appear in Messages.',
          ),
        ),
      );
    return;
  }

  try {
    final conversationId = await container
        .read(messagingRepositoryProvider)
        .startConversationForListing(listing.id);
    container.invalidate(conversationsProvider);
    if (!context.mounted) return;
    router?.push(AppRoutes.conversationPath(conversationId));
  } on AppError catch (error) {
    if (!context.mounted) return;
    if (error.code == 'auth_required') {
      router?.push(
        Uri(
          path: AppRoutes.login,
          queryParameters: {'from': listingPath},
        ).toString(),
      );
      return;
    }
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(error.message)));
  } catch (error) {
    if (!context.mounted) return;
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(AppError.userMessage(error))));
  }
}
