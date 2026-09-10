/// Local presentation content; this model does not depend on the Laravel API.
enum OnboardingPageKind { introduction, tracking, impact }

class OnboardingPage {
  const OnboardingPage({
    required this.kind,
    required this.imageAsset,
    required this.title,
    this.description,
  });

  final OnboardingPageKind kind;
  final String imageAsset;
  final String title;
  final String? description;

  static const pages = [
    OnboardingPage(
      kind: OnboardingPageKind.introduction,
      imageAsset: 'assets/images/onboarding_cycling.png',
      title: 'Ride Green. Live Clean.',
    ),
    OnboardingPage(
      kind: OnboardingPageKind.tracking,
      imageAsset: 'assets/images/onboarding_tracking.png',
      title: 'Track Your Rides',
      description:
          'GPS ride tracking with route, distance,\n'
          'duration, and speed. Every ride counts.',
    ),
    OnboardingPage(
      kind: OnboardingPageKind.impact,
      imageAsset: 'assets/images/onboarding_impact.png',
      title: 'Make an Impact',
      description:
          'Earn green points, improve your\n'
          'Green Index, and help build\n'
          'a cleaner, better planet.',
    ),
  ];
}
