import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greenride_app/app.dart';
import 'package:greenride_app/controllers/auth_controller.dart';
import 'package:greenride_app/models/auth_mode.dart';
import 'package:greenride_app/views/auth/auth_screen.dart';

void main() {
  void viewport(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Finder button(String label) => find.widgetWithText(FilledButton, label);
  Finder field(String label) => find.byKey(ValueKey(label));

  testWidgets('Welcome and onboarding lead to Sign In and Register', (
    tester,
  ) async {
    viewport(tester, const Size(393, 852));
    await tester.pumpWidget(const GreenRideApp());
    await tap(tester, button('Get Started'));
    await tap(tester, button('Next'));
    await tap(tester, button('Next'));
    await tap(tester, button('Get Started'));
    expect(find.text('Ride for the\nPlanet.'), findsOneWidget);
    expect(find.text('Forgot?'), findsOneWidget);
    expect(find.text('Google'), findsNothing);
    expect(find.text('Apple'), findsNothing);
    await tap(tester, find.widgetWithText(TextButton, 'Register'));
    expect(find.text('Join the Green\nRevolution.'), findsOneWidget);
    expect(field('Full Name'), findsOneWidget);
    expect(field('Confirm Password'), findsOneWidget);
    await tap(tester, find.widgetWithText(TextButton, 'Sign In').last);
    expect(find.text('Ride for the\nPlanet.'), findsOneWidget);
    await tap(tester, find.widgetWithText(TextButton, 'Register'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Ride for the\nPlanet.'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Make an Impact'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Registration validates fields and consent without faking login',
    (tester) async {
      viewport(tester, const Size(393, 852));
      await tester.pumpWidget(const MaterialApp(home: AuthScreen()));
      await tap(tester, find.widgetWithText(TextButton, 'Register'));
      await tap(tester, button('Create Account'));
      expect(find.text('Enter your full name.'), findsOneWidget);
      expect(find.text('Enter your email address.'), findsOneWidget);
      expect(find.text('Please agree to continue.'), findsOneWidget);
      await tester.enterText(field('Full Name'), 'Alex Green');
      await tester.enterText(field('Email Address'), 'alex@example.com');
      await tester.enterText(field('Password'), 'greenride123');
      await tester.enterText(field('Confirm Password'), 'different123');
      await tap(tester, button('Create Account'));
      expect(find.text('Passwords do not match.'), findsOneWidget);
      await tester.enterText(field('Confirm Password'), 'greenride123');
      await tap(tester, find.byType(Checkbox));
      await tap(tester, button('Create Account'));
      expect(
        find.text('Account creation is not available yet.'),
        findsOneWidget,
      );
      expect(find.byType(AuthScreen), findsOneWidget);
      expect(
        tester
            .widget<EditableText>(
              find.descendant(
                of: field('Password'),
                matching: find.byType(EditableText),
              ),
            )
            .obscureText,
        isTrue,
      );
      await tap(tester, find.widgetWithText(TextButton, 'Sign In').last);
      expect(
        tester.widget<TextFormField>(field('Password')).controller!.text,
        isEmpty,
      );
      expect(tester.takeException(), isNull);
    },
  );

  for (final size in [const Size(320, 568), const Size(852, 393)]) {
    testWidgets('Auth remains usable at $size with large text and keyboard', (
      tester,
    ) async {
      viewport(tester, size);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(2),
              viewInsets: const EdgeInsets.only(bottom: 200),
            ),
            child: child!,
          ),
          home: const AuthScreen(),
        ),
      );
      await tap(tester, button('Sign In'));
      expect(find.text('Enter your email address.'), findsOneWidget);
      await tap(tester, find.widgetWithText(TextButton, 'Register'));
      await tap(tester, button('Create Account'));
      expect(find.text('Please agree to continue.'), findsOneWidget);
      await tap(tester, find.widgetWithText(TextButton, 'Sign In').last);
      expect(find.text('Ride for the\nPlanet.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  test('Validation distinguishes login from registration requirements', () {
    final controller = AuthController();
    addTearDown(controller.dispose);
    expect(controller.validateEmail('a@'), isNotNull);
    expect(controller.validateEmail(' alex@example.com '), isNull);
    expect(controller.validatePassword(''), isNotNull);
    expect(controller.validatePassword('short'), isNull);
    expect(controller.validateConsent(), isTrue);
    controller.selectMode(AuthMode.register);
    expect(controller.validatePassword('short'), isNotNull);
    expect(controller.validateConsent(), isFalse);
    controller.acceptTerms(true);
    expect(controller.validateConsent(), isTrue);
    controller.selectMode(AuthMode.signIn);
    expect(controller.acceptedTerms, isFalse);
    expect(controller.showTermsError, isFalse);
  });
}
