import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greenride_app/app.dart';

void main() {
  testWidgets('Application starts without feature screens', (tester) async {
    await tester.pumpWidget(const GreenRideApp());
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.byType(Scaffold), findsNothing);
  });
}
