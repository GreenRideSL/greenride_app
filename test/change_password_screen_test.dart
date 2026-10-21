import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greenride_app/features/profile/change_password_screen.dart';
import 'package:greenride_app/services/greenride_api.dart';

class _PasswordApi extends GreenRideApi {
  String? currentPassword;
  String? password;
  String? confirmation;

  @override
  Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String password,
    required String passwordConfirmation,
  }) async {
    this.currentPassword = currentPassword;
    this.password = password;
    confirmation = passwordConfirmation;
    return const {'message': 'Password changed.'};
  }
}

void main() {
  testWidgets('validates and submits a password change', (tester) async {
    final api = _PasswordApi();
    await tester.pumpWidget(MaterialApp(home: ChangePasswordScreen(api: api)));

    await tester.ensureVisible(find.text('Update Password'));
    await tester.tap(find.text('Update Password'));
    await tester.pump();
    expect(find.text('Enter your current password.'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'CurrentPassword12!');
    await tester.enterText(fields.at(1), 'NewPassword12!');
    await tester.enterText(fields.at(2), 'NewPassword12!');
    await tester.ensureVisible(find.text('Update Password'));
    await tester.tap(find.text('Update Password'));
    await tester.pumpAndSettle();

    expect(api.currentPassword, 'CurrentPassword12!');
    expect(api.password, 'NewPassword12!');
    expect(api.confirmation, 'NewPassword12!');
    expect(find.text('Password changed successfully.'), findsOneWidget);
  });
}
