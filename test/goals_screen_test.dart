import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greenride_app/features/goals/goals_screen.dart';
import 'package:greenride_app/services/app_data_store.dart';

void main() {
  final completedGoals = <Map<String, dynamic>>[
    {
      'type': 'rides',
      'unit': 'rides',
      'target': 10,
      'current': 10,
      'progress': 1,
      'status': 'completed',
      'completed_at': '2026-10-18T12:00:00Z',
    },
    {
      'type': 'distance',
      'unit': 'meters',
      'target': 100000,
      'current': 100000,
      'progress': 1,
      'status': 'completed',
      'completed_at': '2026-10-19T12:00:00Z',
    },
    {
      'type': 'co2',
      'unit': 'grams',
      'target': 25000,
      'current': 25000,
      'progress': 1,
      'status': 'completed',
      'completed_at': '2026-10-20T12:00:00Z',
    },
  ];

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    AppDataStore.instance.clear();
  });

  tearDown(() => AppDataStore.instance.clear());

  for (final count in [0, 1, 2, 3]) {
    testWidgets('Completed goals preview and See All with $count goals', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      AppDataStore.instance.goalsData = completedGoals.take(count).toList();

      await tester.pumpWidget(const MaterialApp(home: GoalsScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Goals from GreenRide'), findsNothing);
      expect(find.text('Goal summaries'), findsNothing);
      expect(find.text('Completed!'), findsNWidgets(count > 2 ? 2 : count));
      expect(find.text('See All'), count > 2 ? findsOneWidget : findsNothing);

      if (count == 0) {
        expect(find.text('Completed goals will appear here.'), findsOneWidget);
      }
      if (count == 3) {
        // Newest completions appear first; the third stays off the preview.
        expect(find.text('10 rides completed'), findsNothing);
        expect(find.text('100 km milestone'), findsOneWidget);
        expect(find.text('25.0 kg CO₂ saved'), findsOneWidget);
        final distance = tester.getTopLeft(find.text('100 km milestone'));
        final co2 = tester.getTopLeft(find.text('25.0 kg CO₂ saved'));
        expect(distance.dy, co2.dy);
        expect(distance.dx, greaterThan(co2.dx));

        await tester.ensureVisible(find.text('See All'));
        await tester.tap(find.text('See All'));
        await tester.pumpAndSettle();
        expect(find.text('Completed!'), findsNWidgets(3));
        expect(find.text('10 rides completed'), findsOneWidget);

        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('Completed!'), findsNWidgets(2));
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
