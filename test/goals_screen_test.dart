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

  for (final textScale in [1.0, 1.5]) {
    testWidgets(
      'Active goal summaries wrap at 320px with text scale $textScale',
      (tester) async {
        tester.view.physicalSize = const Size(320, 700);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        AppDataStore.instance.goalsData = [
          {
            ...completedGoals[1],
            'period': 'weekly',
            'period_start': '2026-10-19',
            'period_end': '2026-10-25',
          },
          {
            'type': 'distance',
            'unit': 'meters',
            'period': 'weekly',
            'current': 800,
            'target': 20000,
            'progress': 0.04,
            'status': 'active',
            'period_start': '2026-10-19',
            'period_end': '2026-10-25',
          },
          {
            'type': 'rides',
            'unit': 'rides',
            'period': 'weekly',
            'current': 1,
            'target': 5,
            'progress': 0.2,
            'status': 'active',
            'period_start': '2026-10-20',
            'period_end': '2026-10-25',
          },
          {
            'type': 'duration',
            'unit': 'seconds',
            'period': 'monthly',
            'current': 1800,
            'target': 7200,
            'progress': 0.25,
            'status': 'active',
            'period_start': '2026-10-01',
            'period_end': '2026-10-31',
          },
        ];
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(textScale)),
              child: child!,
            ),
            home: const GoalsScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // An older completed distance goal must not displace the active one.
        expect(find.text('0.8 km / 20 km'), findsOneWidget);
        expect(find.text('Weekly Rides'), findsOneWidget);
        expect(find.text('1 rides / 5 rides'), findsOneWidget);
        expect(find.text('Monthly Active Time'), findsOneWidget);
        expect(find.text('30 min / 120 min'), findsOneWidget);
        expect(find.text('Create a monthly ride goal.'), findsNothing);
        expect(find.text('Create a CO₂ goal.'), findsNothing);

        final title = find.text('Number of Rides • weekly');
        final titleWidget = tester.widget<Text>(title);
        expect(titleWidget.maxLines, isNull);
        expect(titleWidget.overflow, isNot(TextOverflow.ellipsis));
        final row = find.ancestor(of: title, matching: find.byType(Row)).first;
        final progress = find.descendant(
          of: row,
          matching: find.byType(LinearProgressIndicator),
        );
        await tester.ensureVisible(title);
        await tester.pumpAndSettle();
        expect(
          tester.getTopLeft(progress).dy,
          greaterThan(tester.getBottomLeft(title).dy),
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }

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
