import 'package:flutter/material.dart';

import 'controllers/session_controller.dart';
import 'core/config/app_config.dart';
import 'core/navigation/app_routes.dart';
import 'core/navigation/role_guard.dart';
import 'core/navigation/session_scope.dart';
import 'core/theme/app_theme.dart';
import 'features/goals/goals_screen.dart';
import 'features/goals/set_new_goal_screen.dart';
import 'features/home/home_screen.dart';
import 'features/shops/edit_shop_screen.dart';
import 'features/shops/my_shop_screen.dart';
import 'features/user/user_management_screen.dart';
import 'features/rides/active_ride_tracking_screen.dart';
import 'features/rides/ready_to_ride_screen.dart';
import 'features/rides/ride_details_screen.dart';
import 'features/rides/ride_history_screen.dart';
import 'features/rides/start_ride_screen.dart';
import 'features/rides/trip_summary_screen.dart';
import 'models/auth_user.dart';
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
      navigatorObservers: [homeRouteObserver],
      builder: (context, child) =>
          SessionScope(session: _session, child: child!),
      initialRoute: Navigator.defaultRouteName,
      home: _home(),
      routes: {
        '/welcome': _welcome,
        OnboardingScreen.routeName: (context) => OnboardingScreen(
          onCompleted: () =>
              Navigator.of(context).pushNamed(AuthScreen.routeName),
        ),
        AuthScreen.routeName: (context) => _auth(),
        AppRoutes.startRide: (context) => const StartRideScreen(),
        AppRoutes.readyToRide: (context) => const ReadyToRideScreen(),
        AppRoutes.activeRideTracking: (context) =>
            const ActiveRideTrackingScreen(),
        AppRoutes.tripSummary: (context) => const TripSummaryScreen(),
        AppRoutes.rideHistory: (context) => const RideHistoryScreen(),
        AppRoutes.rideDetails: (context) => const RideDetailsScreen(),
        AppRoutes.goals: (context) => const GoalsScreen(),
        AppRoutes.setNewGoal: (context) => const SetNewGoalScreen(),
        AppRoutes.userManagement: (context) => const RoleGuard(
          allowedRoles: {UserRole.admin},
          child: UserManagementScreen(),
        ),
        AppRoutes.myShop: (context) => const RoleGuard(
          allowedRoles: {UserRole.provider, UserRole.admin},
          child: MyShopScreen(),
        ),
        AppRoutes.editShop: (context) => const RoleGuard(
          allowedRoles: {UserRole.provider, UserRole.admin},
          child: EditShopScreen(),
        ),
      },
    ),
  );
}
