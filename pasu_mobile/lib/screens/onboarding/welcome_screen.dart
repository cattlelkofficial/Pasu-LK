import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers/service_providers.dart';
import '../../routing/app_routes.dart';
import '../../theme/pasu_colors.dart';
import '../../theme/pasu_spacing.dart';
import '../../widgets/pasu_badge.dart';
import '../../widgets/pasu_button.dart';
import '../../widgets/pasu_card.dart';
import '../../widgets/pasu_motion.dart';

/// Branded launch screen that routes first-time users through Welcome onboarding.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _routeNext());
  }

  Future<void> _routeNext() async {
    final completed = await ref
        .read(localStorageServiceProvider)
        .hasCompletedOnboarding();
    if (!mounted) return;
    final router = GoRouter.maybeOf(context);
    if (router == null) return;
    router.go(completed ? AppRoutes.home : AppRoutes.welcome);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: Center(
        child: PasuFadeSlideIn(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const _PasuEmblem(size: 64),
              const SizedBox(height: PasuSpacing.md),
              Text('Pasu', style: Theme.of(context).textTheme.displaySmall),
              const SizedBox(height: PasuSpacing.xxs),
              Text(
                'Sri Lanka Dairy & Cattle Marketplace',
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PasuEmblem extends StatelessWidget {
  const _PasuEmblem({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [PasuColors.primary, PasuColors.secondary],
        ),
        borderRadius: BorderRadius.circular(size * 0.3),
        boxShadow: PasuShadows.card,
      ),
      child: Icon(
        Icons.eco_rounded,
        size: size * 0.52,
        color: PasuColors.surface,
      ),
    );
  }
}

class _OnboardingSlide {
  const _OnboardingSlide({
    required this.badge,
    required this.icon,
    required this.title,
    required this.description,
  });

  final String badge;
  final IconData icon;
  final String title;
  final String description;
}

/// Three-step marketplace introduction screen.
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  static const List<_OnboardingSlide> _slides = [
    _OnboardingSlide(
      badge: 'Verified Livestock',
      icon: Icons.verified_outlined,
      title: 'Browse trusted dairy cattle across Sri Lanka',
      description: 'Compare daily milk yield, vaccination status, breed details, and district pricing clearly.',
    ),
    _OnboardingSlide(
      badge: 'Direct Messaging',
      icon: Icons.chat_bubble_outline_rounded,
      title: 'Speak directly with verified farmers',
      description: 'Ask questions privately, share photos in real time, and enable offline assistant auto-replies.',
    ),
    _OnboardingSlide(
      badge: 'Seller Tools',
      icon: Icons.storefront_outlined,
      title: 'Manage your herd & buyer enquiries',
      description: 'Publish listings, track inspection status, and respond to serious buyers from one place.',
    ),
  ];

  final PageController _pageController = PageController();
  int _pageIndex = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _completeOnboarding() async {
    await ref.read(localStorageServiceProvider).setOnboardingCompleted(true);
    if (!mounted) return;
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go(AppRoutes.home);
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  void _nextPage() {
    if (_pageIndex >= _slides.length - 1) {
      _completeOnboarding();
      return;
    }
    _pageController.nextPage(
      duration: const Duration(milliseconds: 240),
      curve: PasuMotion.standardCurve,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isLast = _pageIndex == _slides.length - 1;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: PasuSpacing.screenPadding,
          child: Column(
            children: [
              Row(
                children: [
                  const _PasuEmblem(size: 36),
                  const SizedBox(width: PasuSpacing.xs + 2),
                  Expanded(child: Text('Pasu', style: textTheme.titleLarge)),
                  TextButton(
                    onPressed: _completeOnboarding,
                    child: const Text('Skip'),
                  ),
                ],
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _slides.length,
                  onPageChanged: (idx) => setState(() => _pageIndex = idx),
                  itemBuilder: (context, index) {
                    final slide = _slides[index];
                    return LayoutBuilder(
                      builder: (context, constraints) => SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          vertical: PasuSpacing.sm,
                        ),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: (constraints.maxHeight - PasuSpacing.md)
                                .clamp(0, double.infinity),
                          ),
                          child: Center(
                            child: PasuFadeSlideIn(
                              index: 0,
                              child: PasuCard(
                                padding: const EdgeInsets.all(PasuSpacing.xl),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      width: 68,
                                      height: 68,
                                      decoration: BoxDecoration(
                                        color: PasuColors.primarySoft
                                            .withValues(alpha: 0.7),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Center(
                                        child: Container(
                                          width: 52,
                                          height: 52,
                                          decoration: BoxDecoration(
                                            color: PasuColors.primarySoft,
                                            borderRadius: BorderRadius.circular(
                                              PasuSpacing.radiusLg,
                                            ),
                                          ),
                                          child: Icon(
                                            slide.icon,
                                            size: 26,
                                            color: scheme.primary,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: PasuSpacing.lg),
                                    PasuBadge(
                                      label: slide.badge,
                                      tone: PasuBadgeTone.primary,
                                    ),
                                    const SizedBox(height: PasuSpacing.md),
                                    Text(
                                      slide.title,
                                      style: textTheme.headlineSmall,
                                    ),
                                    const SizedBox(height: PasuSpacing.xs + 2),
                                    Text(
                                      slide.description,
                                      style: textTheme.bodyLarge?.copyWith(
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_slides.length, (index) {
                  final active = index == _pageIndex;
                  return AnimatedContainer(
                    duration: PasuMotion.fast,
                    curve: PasuMotion.standardCurve,
                    width: active ? 26 : 8,
                    height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: active ? scheme.primary : PasuColors.borderLight,
                      borderRadius: BorderRadius.circular(
                        PasuSpacing.radiusPill,
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: PasuSpacing.lg),
              PasuButton(
                label: isLast ? 'Get Started' : 'Continue',
                icon: isLast
                    ? Icons.check_rounded
                    : Icons.arrow_forward_rounded,
                fullWidth: true,
                onPressed: _nextPage,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
