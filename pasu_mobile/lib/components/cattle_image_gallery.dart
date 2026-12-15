import 'package:material_ui/material_ui.dart';

import '../models/cattle_listing.dart';
import '../theme/pasu_colors.dart';
import '../theme/pasu_spacing.dart';
import '../theme/pasu_typography.dart';
import '../widgets/pasu_motion.dart';
import '../widgets/pasu_state_views.dart';

/// Swipeable cattle photo gallery with animated page indicator and fullscreen viewer.
class CattleImageGallery extends StatefulWidget {
  const CattleImageGallery({
    super.key,
    required this.images,
    this.height = 290,
    this.borderRadius = BorderRadius.zero,
    this.fallbackBreed,
    this.enableFullscreen = true,
  });

  final List<CattleImage> images;
  final double height;
  final BorderRadius borderRadius;
  final String? fallbackBreed;
  final bool enableFullscreen;

  @override
  State<CattleImageGallery> createState() => _CattleImageGalleryState();
}

class _CattleImageGalleryState extends State<CattleImageGallery> {
  final PageController _controller = PageController();
  int _activeIndex = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _openViewer() {
    if (!widget.enableFullscreen || widget.images.isEmpty) return;
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: PasuMotion.normal,
        reverseTransitionDuration: const Duration(milliseconds: 190),
        pageBuilder: (_, _, _) => CattleFullscreenImageViewer(
          images: widget.images,
          initialIndex: _activeIndex,
        ),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: CurvedAnimation(
            parent: animation,
            curve: PasuMotion.standardCurve,
          ),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    if (widget.images.isEmpty) {
      return ClipRRect(
        borderRadius: widget.borderRadius,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [PasuColors.primarySoft, PasuColors.surfaceMuted],
            ),
          ),
          child: SizedBox(
            height: widget.height,
            width: double.infinity,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: scheme.outlineVariant),
                    boxShadow: PasuShadows.soft,
                  ),
                  child: const Icon(
                    Icons.pets_rounded,
                    size: 30,
                    color: PasuColors.primary,
                  ),
                ),
                const SizedBox(height: PasuSpacing.sm),
                Padding(
                  padding: PasuSpacing.horizontalPadding,
                  child: Text(
                    widget.fallbackBreed?.isNotEmpty == true
                        ? '${widget.fallbackBreed} livestock photo'
                        : 'No cattle photograph attached yet',
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: PasuColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return ClipRRect(
      borderRadius: widget.borderRadius,
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: Stack(
          alignment: Alignment.bottomCenter,
          children: [
            PageView.builder(
              controller: _controller,
              itemCount: widget.images.length,
              onPageChanged: (index) => setState(() => _activeIndex = index),
              itemBuilder: (context, index) {
                final imageUrl = widget.images[index].imageUrl;
                return GestureDetector(
                  onTap: _openViewer,
                  child: Image.network(
                    imageUrl,
                    fit: BoxFit.cover,
                    cacheWidth: 1200,
                    gaplessPlayback: true,
                    width: double.infinity,
                    height: widget.height,
                    loadingBuilder: (context, child, progress) {
                      if (progress == null) return child;
                      return const PasuSkeletonBox(
                        width: double.infinity,
                        height: double.infinity,
                        borderRadius: 0,
                      );
                    },
                    errorBuilder: (context, error, stackTrace) => ColoredBox(
                      color: PasuColors.primarySoft,
                      child: const Center(
                        child: Icon(
                          Icons.broken_image_outlined,
                          size: 34,
                          color: PasuColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 68,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.36),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 12,
              right: 12,
              bottom: 12,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (widget.images.length > 1) ...[
                    const SizedBox(width: 56),
                    Expanded(
                      child: Center(
                        child: _GalleryDotsIndicator(
                          count: widget.images.length,
                          activeIndex: _activeIndex,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ] else
                    const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.54),
                      borderRadius: BorderRadius.circular(
                        PasuSpacing.radiusPill,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.photo_library_outlined,
                          size: 13,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '${_activeIndex + 1} / ${widget.images.length}',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: Colors.white,
                                fontFamily: PasuTypography.displayFontFamily,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GalleryDotsIndicator extends StatelessWidget {
  const _GalleryDotsIndicator({required this.count, required this.activeIndex});

  final int count;
  final int activeIndex;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.42),
        borderRadius: BorderRadius.circular(PasuSpacing.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(count, (index) {
          final isActive = index == activeIndex;
          return AnimatedContainer(
            duration: PasuMotion.fast,
            curve: PasuMotion.standardCurve,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: isActive ? 18 : 6,
            height: 6,
            decoration: BoxDecoration(
              color: isActive
                  ? PasuColors.surface
                  : Colors.white.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(PasuSpacing.radiusPill),
            ),
          );
        }),
      ),
    );
  }
}

/// Fullscreen livestock photo inspector supporting pinch-to-zoom.
class CattleFullscreenImageViewer extends StatefulWidget {
  const CattleFullscreenImageViewer({
    super.key,
    required this.images,
    this.initialIndex = 0,
  });

  final List<CattleImage> images;
  final int initialIndex;

  @override
  State<CattleFullscreenImageViewer> createState() =>
      _CattleFullscreenImageViewerState();
}

class _CattleFullscreenImageViewerState
    extends State<CattleFullscreenImageViewer> {
  late final PageController _controller;
  late int _activeIndex;

  @override
  void initState() {
    super.initState();
    _activeIndex = widget.initialIndex;
    _controller = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text('${_activeIndex + 1} of ${widget.images.length}'),
      ),
      body: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          PageView.builder(
            controller: _controller,
            itemCount: widget.images.length,
            onPageChanged: (index) => setState(() => _activeIndex = index),
            itemBuilder: (context, index) => InteractiveViewer(
              minScale: 0.8,
              maxScale: 4,
              child: Center(
                child: Image.network(
                  widget.images[index].imageUrl,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => const Icon(
                    Icons.broken_image_outlined,
                    size: 48,
                    color: Colors.white54,
                  ),
                ),
              ),
            ),
          ),
          if (widget.images.length > 1)
            Padding(
              padding: const EdgeInsets.only(bottom: PasuSpacing.xl),
              child: _GalleryDotsIndicator(
                count: widget.images.length,
                activeIndex: _activeIndex,
              ),
            ),
        ],
      ),
    );
  }
}
