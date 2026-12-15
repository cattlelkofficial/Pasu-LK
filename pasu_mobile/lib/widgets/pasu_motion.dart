import 'package:material_ui/material_ui.dart';

/// Shared animation timings and easing curves across Pasu Mobile.
class PasuMotion {
  const PasuMotion._();

  static const Duration fast = Duration(milliseconds: 140);
  static const Duration normal = Duration(milliseconds: 240);
  static const Duration medium = Duration(milliseconds: 320);
  static const Duration shimmer = Duration(milliseconds: 1450);

  static const Curve standardCurve = Curves.easeOutCubic;
  static const Curve emphasizedCurve = Curves.easeOutQuart;
}

/// Subtle tactile scale feedback on pointer down/up without interfering with
/// child ink ripples, button callbacks, or scroll gestures.
class PasuPressable extends StatefulWidget {
  const PasuPressable({
    super.key,
    required this.child,
    this.enabled = true,
    this.pressedScale = 0.975,
  });

  final Widget child;
  final bool enabled;
  final double pressedScale;

  @override
  State<PasuPressable> createState() => _PasuPressableState();
}

class _PasuPressableState extends State<PasuPressable> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (!widget.enabled || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  void didUpdateWidget(covariant PasuPressable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled && _pressed) {
      _pressed = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!widget.enabled || disableAnimations) {
      return widget.child;
    }

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed ? widget.pressedScale : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: PasuMotion.standardCurve,
        child: widget.child,
      ),
    );
  }
}

/// Smooth staggered entrance reveal using a single finite controller so lists
/// and cards animate cleanly without leaving pending timers.
class PasuFadeSlideIn extends StatefulWidget {
  const PasuFadeSlideIn({
    super.key,
    required this.child,
    this.index = 0,
    this.offset = const Offset(0, 0.04),
    this.duration = const Duration(milliseconds: 320),
  });

  final Widget child;
  final int index;
  final Offset offset;
  final Duration duration;

  @override
  State<PasuFadeSlideIn> createState() => _PasuFadeSlideInState();
}

class _PasuFadeSlideInState extends State<PasuFadeSlideIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    final clampedIndex = widget.index.clamp(0, 6);
    final totalMs = widget.duration.inMilliseconds + clampedIndex * 32;
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: totalMs),
    );
    final start = (clampedIndex * 0.08).clamp(0.0, 0.45);
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Interval(start, 1.0, curve: PasuMotion.standardCurve),
    );
    _fade = Tween<double>(begin: 0, end: 1).animate(curved);
    _slide = Tween<Offset>(
      begin: widget.offset,
      end: Offset.zero,
    ).animate(curved);
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableAnimations) {
      return widget.child;
    }

    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(position: _slide, child: widget.child),
    );
  }
}

/// Expandable and collapsible container with smooth height transition and rotating chevron.
class PasuExpandableSection extends StatelessWidget {
  const PasuExpandableSection({
    super.key,
    required this.expanded,
    required this.header,
    required this.child,
    this.onToggle,
  });

  final bool expanded;
  final Widget header;
  final Widget child;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (onToggle != null)
          InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(child: header),
                  AnimatedRotation(
                    turns: expanded ? 0.5 : 0.0,
                    duration: PasuMotion.fast,
                    curve: PasuMotion.standardCurve,
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          header,
        AnimatedSize(
          duration: PasuMotion.normal,
          curve: PasuMotion.standardCurve,
          alignment: Alignment.topCenter,
          child: expanded ? child : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

/// Smooth horizontal shimmer highlight for skeleton loading surfaces.
class PasuShimmer extends StatefulWidget {
  const PasuShimmer({super.key, required this.child});

  final Widget child;

  @override
  State<PasuShimmer> createState() => _PasuShimmerState();
}

class _PasuShimmerState extends State<PasuShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: PasuMotion.shimmer)
      ..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableAnimations) {
      return widget.child;
    }

    final scheme = Theme.of(context).colorScheme;
    final baseColor = scheme.surfaceContainer;
    final highlightColor = scheme.surface;

    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final progress = _controller.value;
        final slide = -1.0 + (progress * 3.0);
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment(slide - 0.8, -0.2),
              end: Alignment(slide + 0.8, 0.2),
              colors: [baseColor, highlightColor, baseColor],
              stops: const [0.15, 0.5, 0.85],
            ).createShader(bounds);
          },
          child: child,
        );
      },
    );
  }
}
