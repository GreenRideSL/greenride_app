import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greenride_app/features/profile/help_support_screen.dart';

void main() {
  testWidgets('help form validates and accepts completed details', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: HelpSupportScreen()));

    expect(find.text('How We Can Help You?'), findsOneWidget);
    expect(find.text('Your Name'), findsOneWidget);
    expect(find.text('Contact Number'), findsOneWidget);
    expect(find.text('Description'), findsOneWidget);

    await tester.ensureVisible(find.text('Submit'));
    await tester.tap(find.text('Submit'));
    await tester.pump();
    expect(find.text('Enter your name.'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Alex Rider');
    await tester.enterText(fields.at(1), '011 123 4567');
    await tester.enterText(fields.at(2), 'I need help with my ride.');
    await tester.ensureVisible(find.text('Submit'));
    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();

    expect(
      find.text('Your support request details are ready.'),
      findsOneWidget,
    );
  });
}
