import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../controllers/onboarding_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../models/onboarding_page.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, this.onCompleted});

  static const routeName = '/onboarding';

  /// Connect the final Get Started action when its destination is available.
  final VoidCallback? onCompleted;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = OnboardingController(
    pageCount: OnboardingPage.pages.length,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goBack() {
    if (_controller.isFirstPage) {
      Navigator.of(context).maybePop();
    } else {
      _controller.previous();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, child) {
        final page = OnboardingPage.pages[_controller.currentIndex];

        return PopScope(
          canPop: _controller.isFirstPage,
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop) _controller.previous();
          },
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: const SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness: Brightness.dark,
              statusBarBrightness: Brightness.light,
              systemNavigationBarColor: Colors.transparent,
              systemNavigationBarIconBrightness: Brightness.dark,
              systemNavigationBarContrastEnforced: false,
            ),
            child: Scaffold(
              backgroundColor: AppColors.onboardingBackground,
              body: SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final scale = (constraints.maxWidth / 364).clamp(
                          0.85,
                          1.2,
                        );
                        final isIntroduction =
                            page.kind == OnboardingPageKind.introduction;

                        // No fixed-height text boxes: short displays and large
                        // text can scroll without hiding the navigation button.
                        return SingleChildScrollView(
                          key: ValueKey(_controller.currentIndex),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: constraints.maxHeight,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Align(
                                      alignment: Alignment.centerLeft,
                                      child: Padding(
                                        padding: const EdgeInsets.only(left: 4),
                                        child: IconButton(
                                          onPressed: _goBack,
                                          tooltip: 'Back',
                                          color: AppColors.onboardingHeading,
                                          icon: const Icon(
                                            Icons.arrow_back_ios_new_rounded,
                                            size: 19,
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (isIntroduction)
                                      _IntroductionContent(
                                        page: page,
                                        scale: scale,
                                      )
                                    else
                                      _FeatureContent(page: page, scale: scale),
                                    SizedBox(height: 23 * scale),
                                    _ProgressDots(
                                      currentIndex: _controller.currentIndex,
                                      count: _controller.pageCount,
                                    ),
                                    SizedBox(height: 27 * scale),
                                  ],
                                ),
                                Padding(
                                  padding: EdgeInsets.only(
                                    left: 24,
                                    right: 24,
                                    bottom: (constraints.maxHeight * 0.095)
                                        .clamp(24.0, 76.0),
                                  ),
                                  child: FilledButton(
                                    onPressed: _controller.isLastPage
                                        ? widget.onCompleted
                                        : _controller.next,
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppColors.brandGreen,
                                      foregroundColor: AppColors.onBrand,
                                      disabledBackgroundColor:
                                          AppColors.brandGreen,
                                      disabledForegroundColor:
                                          AppColors.onBrand,
                                      minimumSize: const Size(104, 48),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 26,
                                        vertical: 12,
                                      ),
                                      elevation: 5,
                                      shadowColor: AppColors.brandGreen
                                          .withValues(alpha: 0.4),
                                      textStyle: Theme.of(context)
                                          .textTheme
                                          .labelLarge
                                          ?.copyWith(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                    child: Text(
                                      _controller.isLastPage
                                          ? 'Get Started'
                                          : 'Next',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _IntroductionContent extends StatelessWidget {
  const _IntroductionContent({required this.page, required this.scale});

  final OnboardingPage page;
  final double scale;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Image.asset(
          'assets/images/greenride_wordmark.png',
          width: 166 * scale,
          height: 60 * scale,
          fit: BoxFit.contain,
          semanticLabel: 'GreenRide',
        ),
        SizedBox(height: 2 * scale),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            page.title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: AppColors.onboardingTagline,
              fontSize: 16 * scale,
              letterSpacing: 0.4,
            ),
          ),
        ),
        SizedBox(height: 35 * scale),
        Image.asset(
          page.imageAsset,
          width: double.infinity,
          height: 400 * scale,
          fit: BoxFit.cover,
          excludeFromSemantics: true,
        ),
      ],
    );
  }
}

class _FeatureContent extends StatelessWidget {
  const _FeatureContent({required this.page, required this.scale});

  final OnboardingPage page;
  final double scale;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(height: 58 * scale),
        Image.asset(
          page.imageAsset,
          width: double.infinity,
          height: (page.kind == OnboardingPageKind.impact ? 320 : 350) * scale,
          fit: BoxFit.contain,
          excludeFromSemantics: true,
        ),
        SizedBox(
          height: page.kind == OnboardingPageKind.impact ? 0 : 20 * scale,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              Semantics(
                header: true,
                child: Text(
                  page.title,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: AppColors.onboardingHeading,
                    fontSize: 24 * scale,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.8,
                  ),
                ),
              ),
              SizedBox(height: 12 * scale),
              Text(
                page.description!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.onboardingBody,
                  fontSize: 13 * scale,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProgressDots extends StatelessWidget {
  const _ProgressDots({required this.currentIndex, required this.count});

  final int currentIndex;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Page ${currentIndex + 1} of $count',
      liveRegion: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(
          count,
          (index) => Container(
            width: 7,
            height: 7,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: index == currentIndex
                  ? AppColors.progressActive
                  : AppColors.progressInactive,
            ),
          ),
        ),
      ),
    );
  }
}
