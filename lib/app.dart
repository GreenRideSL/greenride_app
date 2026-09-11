import 'package:flutter/material.dart';

import 'controllers/session_controller.dart';
import 'core/config/app_config.dart';
import 'core/theme/app_theme.dart';
import 'features/home/home_screen.dart';
import 'views/auth/auth_screen.dart';
import 'views/auth/session_screen.dart';
import 'views/onboarding/onboarding_screen.dart';
import 'views/welcome/welcome_screen.dart';

class GreenRideApp extends StatefulWidget {
  const GreenRideApp({super.key});

  @override
  State<GreenRideApp> createState() => _GreenRideAppState();
}

class _GreenRideAppState extends State<GreenRideApp> {
  final _session = SessionController();
  bool _hasAuthenticated = false;

  void _onSessionChanged() {
    if (_session.status == SessionStatus.signedIn) _hasAuthenticated = true;
  }

  @override
  void initState() {
    super.initState();
    _session.addListener(_onSessionChanged);
    _session.restore();
  }

  @override
  void dispose() {
    _session.removeListener(_onSessionChanged);
    _session.dispose();
    super.dispose();
  }

  Widget _auth() => switch (_session.status) {
    SessionStatus.signedOut => AuthScreen(
      onAuthenticate: _session.authenticate,
    ),
    SessionStatus.signedIn => HomeScreen(onLogout: _session.logout),
    SessionStatus.restoring ||
    SessionStatus.retry => SessionScreen(session: _session),
  };

  Widget _welcome(BuildContext context) => WelcomeScreen(
    onGetStarted: () =>
        Navigator.of(context).pushNamed(OnboardingScreen.routeName),
  );

  // Signed-out launches start the introduction. Logout still returns directly
  // to Sign In, without requiring the user to repeat onboarding in this run.
  Widget _home() =>
      _session.status == SessionStatus.signedOut && !_hasAuthenticated
      ? Builder(builder: _welcome)
      : _auth();

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _session,
    builder: (context, _) => MaterialApp(
      // Session transitions replace the Navigator, clearing submitted forms
      // and protected routes from back navigation history.
      key: ValueKey(_session.status),
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      initialRoute: Navigator.defaultRouteName,
      home: _home(),
      routes: {
        '/welcome': _welcome,
        OnboardingScreen.routeName: (context) => OnboardingScreen(
          onCompleted: () =>
              Navigator.of(context).pushNamed(AuthScreen.routeName),
        ),
        AuthScreen.routeName: (context) => _auth(),
      },
    ),
  );
}
