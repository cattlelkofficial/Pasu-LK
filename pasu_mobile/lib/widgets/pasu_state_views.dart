import 'package:material_ui/material_ui.dart';

import '../theme/pasu_spacing.dart';
import 'pasu_button.dart';
import 'pasu_card.dart';

/// Standard loading indicator view for async marketplace sections.
class PasuLoadingView extends StatelessWidget {
  const PasuLoadingView({super.key, this.message = 'Loading...'});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(PasuSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: PasuSpacing.md),
            Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// Standard empty state card with icon, explanation, and optional CTA.
class PasuEmptyView extends StatelessWidget {
  const PasuEmptyView({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String description;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return PasuCard(
      padding: const EdgeInsets.all(PasuSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: BorderRadius.circular(PasuSpacing.radiusMd),
            ),
            child: Icon(icon, size: 26, color: scheme.onPrimaryContainer),
          ),
          const SizedBox(height: PasuSpacing.md),
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: PasuSpacing.xs),
          Text(
            description,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: scheme.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: PasuSpacing.md),
            PasuButton(
              label: actionLabel!,
              onPressed: onAction,
              variant: PasuButtonVariant.tonal,
            ),
          ],
        ],
      ),
    );
  }
}

/// Standard error card with optional retry action.
class PasuErrorView extends StatelessWidget {
  const PasuErrorView({
    super.key,
    required this.title,
    required this.message,
    this.onRetry,
    this.retryLabel = 'Try again',
  });

  final String title;
  final String message;
  final VoidCallback? onRetry;
  final String retryLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return PasuCard(
      backgroundColor: scheme.errorContainer.withValues(alpha: 0.45),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(Icons.error_outline_rounded, color: scheme.error),
              const SizedBox(width: PasuSpacing.xs),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(color: scheme.error),
                ),
              ),
            ],
          ),
          const SizedBox(height: PasuSpacing.xs),
          Text(
            message,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: scheme.onSurface),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: PasuSpacing.sm),
            PasuButton(
              label: retryLabel,
              icon: Icons.refresh_rounded,
              onPressed: onRetry,
              variant: PasuButtonVariant.outlined,
            ),
          ],
        ],
      ),
    );
  }
}

/// Restrained rectangular skeleton placeholder box for loading layouts.
class PasuSkeletonBox extends StatelessWidget {
  const PasuSkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.borderRadius = PasuSpacing.radiusSm,
  });

  final double? width;
  final double height;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }
}

/// Skeleton cattle listing card shown while remote Supabase listings load.
class PasuSkeletonCard extends StatelessWidget {
  const PasuSkeletonCard({super.key});

  @override
  Widget build(BuildContext context) {
    return const PasuCard(
      padding: EdgeInsets.all(PasuSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PasuSkeletonBox(
            width: double.infinity,
            height: 132,
            borderRadius: PasuSpacing.radiusMd,
          ),
          SizedBox(height: PasuSpacing.sm),
          PasuSkeletonBox(width: 90, height: 12),
          SizedBox(height: PasuSpacing.xs),
          PasuSkeletonBox(width: double.infinity, height: 16),
          SizedBox(height: PasuSpacing.xs),
          PasuSkeletonBox(width: 110, height: 18),
        ],
      ),
    );
  }
}
