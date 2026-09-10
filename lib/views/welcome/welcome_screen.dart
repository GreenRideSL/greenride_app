import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';

/// Presentation only (the V in MVC). The next flow supplies the button action.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key, this.onGetStarted});

  final VoidCallback? onGetStarted;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.light,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            const _WelcomeBackground(),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  // The reference's content area is 329 logical units wide.
                  final scale = (constraints.maxWidth / 329).clamp(0.85, 1.25);
                  final topSpace = (constraints.maxHeight * 0.225).clamp(
                    24.0,
                    220.0,
                  );
                  final bottomSpace = (constraints.maxHeight * 0.075).clamp(
                    24.0,
                    80.0,
                  );

                  // A short display or large accessibility text can scroll.
                  return SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 15 * scale),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(height: topSpace),
                                _WelcomeCard(scale: scale),
                                SizedBox(height: 32 * scale),
                              ],
                            ),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _GetStartedButton(
                                  scale: scale,
                                  onPressed: onGetStarted,
                                ),
                                SizedBox(height: bottomSpace),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GetStartedButton extends StatelessWidget {
  const _GetStartedButton({required this.scale, this.onPressed});

  final double scale;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: onPressed,
          style: FilledButton.styleFrom(
            // Preserve the reference while the next-screen action is unwired.
            disabledBackgroundColor: AppColors.brandGreen,
            disabledForegroundColor: AppColors.onBrand,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontSize: 11 * scale,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
            ),
          ),
          child: const Text('Get Started'),
        ),
      ),
    );
  }
}

class _WelcomeBackground extends StatelessWidget {
  const _WelcomeBackground();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Stack(
        fit: StackFit.expand,
        children: [
          ImageFiltered(
            imageFilter: ImageFilter.blur(
              sigmaX: 1.2,
              sigmaY: 1.2,
              tileMode: TileMode.clamp,
            ),
            child: Image.asset(
              'assets/images/welcome_background.png',
              fit: BoxFit.cover,
              excludeFromSemantics: true,
            ),
          ),
          ColoredBox(color: AppColors.photoScrim.withValues(alpha: 0.36)),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.photoScrim.withValues(alpha: 0.04),
                  AppColors.photoScrim.withValues(alpha: 0.10),
                  AppColors.photoScrim.withValues(alpha: 0.64),
                ],
                stops: const [0, 0.45, 1],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WelcomeCard extends StatelessWidget {
  const _WelcomeCard({required this.scale});

  final double scale;

  @override
  Widget build(BuildContext context) {
    final typography = Theme.of(context).textTheme;

    return SizedBox(
      width: 204 * scale,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10 * scale),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 9, sigmaY: 9),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10 * scale),
              border: Border.all(
                color: AppColors.onBrand.withValues(alpha: 0.15),
              ),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.glassTint.withValues(alpha: 0.16),
                  AppColors.onBrand.withValues(alpha: 0.10),
                ],
              ),
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 16 * scale,
                vertical: 24 * scale,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      'WELCOME',
                      textAlign: TextAlign.center,
                      style: typography.labelMedium?.copyWith(
                        color: AppColors.welcomeAccent,
                        fontSize: 11 * scale,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 3.5 * scale,
                        height: 1.2,
                      ),
                    ),
                  ),
                  SizedBox(height: 24 * scale),
                  _GreenRideLogo(size: 120 * scale),
                  SizedBox(height: 18 * scale),
                  Text(
                    'Prepare for your next\neco-adventure.',
                    textAlign: TextAlign.center,
                    style: typography.bodyMedium?.copyWith(
                      color: AppColors.onBrand,
                      fontSize: 12.5 * scale,
                      height: 1.45,
                      letterSpacing: 0.15,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GreenRideLogo extends StatelessWidget {
  const _GreenRideLogo({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: 'GreenRide. Ride green. Track your impact.',
      child: Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.lightSurface,
          boxShadow: [
            BoxShadow(
              color: AppColors.welcomeAccent.withValues(alpha: 0.28),
              blurRadius: 12,
              spreadRadius: 1,
            ),
          ],
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.logoOutline, width: 1.5),
          ),
          child: Padding(
            padding: const EdgeInsets.all(2),
            child: ClipOval(
              child: Image.asset(
                'assets/images/greenride_logo.png',
                excludeFromSemantics: true,
                fit: BoxFit.cover,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
