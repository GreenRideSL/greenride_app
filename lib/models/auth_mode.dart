/// Static content for the two authentication form designs.
enum AuthMode {
  signIn,
  register;

  bool get isRegister => this == register;

  String get heading =>
      isRegister ? 'Join the Green\nRevolution.' : 'Ride for the\nPlanet.';

  String get description => isRegister
      ? 'Start pedaling towards a zero-carbon future today. Track your impact, '
            'earn eco-rewards, and join thousands of mindful riders.'
      : 'Join the movement. Every mile you pedal reduces carbon emissions. '
            'Start your sustainable journey today.';
}
