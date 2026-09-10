import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../controllers/session_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';

/// Temporary authenticated landing, also used for startup loading/retry states.
class SessionScreen extends StatelessWidget {
  const SessionScreen({super.key, required this.session});

  final SessionController session;

  @override
  Widget build(BuildContext context) {
    final user = session.user;
    final signedIn = session.status == SessionStatus.signedIn && user != null;
    final restoring = session.status == SessionStatus.restoring;
    final countdown = session.retrySeconds;
    return Theme(
      data: AppTheme.light,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: AppColors.authBackground,
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      decoration: const BoxDecoration(
                        image: DecorationImage(
                          image: AssetImage(
                            'assets/images/auth_background.png',
                          ),
                          fit: BoxFit.cover,
                        ),
                      ),
                      child: Container(
                        color: AppColors.photoScrim.withValues(alpha: .3),
                        padding: EdgeInsets.fromLTRB(
                          24,
                          MediaQuery.paddingOf(context).top + 64,
                          24,
                          40,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'GreenRide',
                              style: TextStyle(
                                color: AppColors.onBrand,
                                fontSize: 23,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 18),
                            Text(
                              signedIn
                                  ? 'Your greener\njourney starts here.'
                                  : 'Ride Green.\nLive Clean.',
                              style: const TextStyle(
                                color: AppColors.onBrand,
                                fontSize: 34,
                                height: 1.15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        20,
                        16,
                        MediaQuery.paddingOf(context).bottom + 24,
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(28),
                        decoration: BoxDecoration(
                          color: AppColors.authCard,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Icon(
                              signedIn
                                  ? Icons.check_circle_outline
                                  : Icons.eco_outlined,
                              color: AppColors.brandGreen,
                              size: 52,
                            ),
                            const SizedBox(height: 18),
                            Text(
                              signedIn
                                  ? 'You’re logged in'
                                  : restoring
                                  ? 'Restoring your session'
                                  : 'Let’s reconnect',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 25,
                                fontWeight: FontWeight.w700,
                                color: AppColors.authHeading,
                              ),
                            ),
                            const SizedBox(height: 12),
                            if (signedIn) ...[
                              Text(
                                user.name,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.authBody,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                user.email,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: AppColors.authHint,
                                ),
                              ),
                            ],
                            if (session.error != null) ...[
                              const SizedBox(height: 12),
                              Semantics(
                                liveRegion: true,
                                child: Text(
                                  countdown > 0
                                      ? 'Too many attempts. Please try again in $countdown seconds.'
                                      : session.error!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: AppColors.authError,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 28),
                            if (restoring)
                              const Center(
                                child: CircularProgressIndicator(
                                  color: AppColors.brandGreen,
                                ),
                              )
                            else
                              FilledButton(
                                onPressed: session.busy || countdown > 0
                                    ? null
                                    : signedIn
                                    ? session.logout
                                    : session.restore,
                                child: session.busy
                                    ? const SizedBox.square(
                                        dimension: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Text(
                                        countdown > 0
                                            ? 'Try again in ${countdown}s'
                                            : signedIn
                                            ? 'Log Out'
                                            : 'Try Again',
                                      ),
                              ),
                          ],
                        ),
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
  }
}
