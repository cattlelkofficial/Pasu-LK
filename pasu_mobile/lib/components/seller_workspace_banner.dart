import 'package:material_ui/material_ui.dart';

import '../models/user_profile.dart';
import '../theme/pasu_colors.dart';
import '../theme/pasu_spacing.dart';
import '../widgets/pasu_badge.dart';
import '../widgets/pasu_button.dart';

/// Unified buyer/seller call-to-action banner giving quick access to seller tools
/// while preserving single-account readiness checks.
class SellerWorkspaceBanner extends StatelessWidget {
  const SellerWorkspaceBanner({
    super.key,
    required this.isAuthenticated,
    required this.profile,
    required this.onPrimaryAction,
    this.onManageListings,
  });

  final bool isAuthenticated;
  final UserProfile? profile;
  final VoidCallback onPrimaryAction;
  final VoidCallback? onManageListings;

  @override
  Widget build(BuildContext context) {
    final isSellerReady = profile?.isSellerReady ?? false;

    final (badgeText, headline, body, ctaLabel, ctaIcon) = !isAuthenticated
        ? (
            'Buy & Sell · One Account',
            'Sell dairy & breeding cattle directly',
            'Sign in once to shortlist cattle as a buyer or list your own herd with zero middlemen.',
            'Sign in to get started',
            Icons.login_rounded,
          )
        : !isSellerReady
        ? (
            'Seller Setup Needed',
            'Complete your farming profile',
            'Add your farm name, herd size, and primary cattle breeds to publish listings.',
            'Set up farming profile',
            Icons.agriculture_outlined,
          )
        : (
            'Seller Ready',
            'List cattle from ${profile?.district ?? 'your farm'}',
            'Upload livestock photos, set your asking LKR price, and respond to direct buyer enquiries.',
            'Create cattle listing',
            Icons.add_circle_outline_rounded,
          );

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [PasuColors.primary, PasuColors.secondary],
        ),
        borderRadius: BorderRadius.circular(PasuSpacing.radiusLg + 2),
        boxShadow: PasuShadows.card,
      ),
      child: Padding(
        padding: const EdgeInsets.all(PasuSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PasuBadge(
              label: badgeText,
              tone: PasuBadgeTone.accent,
              icon: Icons.workspace_premium_outlined,
              compact: true,
            ),
            const SizedBox(height: PasuSpacing.sm + 2),
            Text(
              headline,
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(color: Colors.white),
            ),
            const SizedBox(height: PasuSpacing.xxs + 2),
            Text(
              body,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: Colors.white.withValues(alpha: 0.88)),
            ),
            const SizedBox(height: PasuSpacing.md + 2),
            Wrap(
              spacing: PasuSpacing.xs,
              runSpacing: PasuSpacing.xs,
              children: [
                PasuButton(
                  label: ctaLabel,
                  icon: ctaIcon,
                  variant: PasuButtonVariant.accent,
                  onPressed: onPrimaryAction,
                ),
                if (onManageListings != null)
                  OutlinedButton.icon(
                    onPressed: onManageListings,
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.08),
                      foregroundColor: Colors.white,
                      side: BorderSide(
                        color: Colors.white.withValues(alpha: 0.45),
                      ),
                    ),
                    icon: const Icon(Icons.inventory_2_outlined, size: 18),
                    label: const Text('Seller Hub'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
