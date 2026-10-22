import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greenride_app/core/widgets/green_card.dart';
import 'package:greenride_app/features/home/home_screen.dart';
import 'package:greenride_app/features/goals/goals_screen.dart';
import 'package:greenride_app/services/app_data_store.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('Green Index displays the API score and real weekly points', (tester) async {
    AppDataStore.instance.dashboardData = {
      'green_index': {'value': 42.86, 'label': 'Improving', 'weekly_green_points': 15},
    };
    addTearDown(() => AppDataStore.instance.clear());
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.pumpAndSettle();
    expect(find.text('42.9'), findsOneWidget);
    expect(find.text('Improving'), findsOneWidget);
    expect(find.text('15 Green Points earned this week.'), findsOneWidget);
    expect(find.textContaining('top 15%'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final values in [<int>[12000, 6000, 0], <int>[0], <int>[]]) {
    testWidgets('Activity bars fit the chart for API distances $values', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(398, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      AppDataStore.instance.dashboardData = {
        'activity': {
          'days': [for (final value in values) {'value': value}],
        },
      };
      addTearDown(() => AppDataStore.instance.clear());

      await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('My Activity'));
      await tester.pumpAndSettle();

      final chart = find.ancestor(
        of: find.text('My Activity'),
        matching: find.byType(GreenCard),
      );
      final bars = tester.widgetList<Container>(find.descendant(
        of: chart,
        matching: find.byWidgetPredicate(
          (widget) => widget is Container && widget.constraints?.maxWidth == 19,
        ),
      )).toList();
      expect(bars, hasLength(7));
      for (final bar in bars) {
        expect(bar.constraints!.maxHeight, inInclusiveRange(0, 128));
      }
      if (values.isNotEmpty && values.first > 0) {
        expect(bars[1].constraints!.maxHeight,
            closeTo(bars[0].constraints!.maxHeight / 2, 0.01));
      }
      // Missing days must remain empty, rather than repeating the last value.
      expect(bars.last.constraints!.maxHeight, 0);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  for (final (type, unit, current, target, progress, text, remaining, period) in [
    ('distance', 'meters', 12500, 25000, 0.5, '12.5 km / 25 km', '12.5 km left this week', 'weekly'),
    ('duration', 'seconds', 1800, 3600, 0.5, '30 min / 60 min', '30 min left this week', 'weekly'),
    ('rides', 'rides', 8, 5, 1.0, '8 rides / 5 rides', 'Weekly goal completed', 'weekly'),
    ('co2', 'grams', 250, 2000, 0.125, '250 g / 2 kg', '1.8 kg left this week', 'weekly'),
    ('active_days', 'days', 1, 3, 0.33, '1 day / 3 days', '2 days left this week', 'weekly'),
    ('distance', 'meters', 5000, 100000, 0.05, '5 km / 100 km', '95 km left this month', 'monthly'),
  ]) {
    testWidgets('home displays real totals and $period $type goal units', (tester) async {
      AppDataStore.instance.profileData = {'name': 'Riley'};
      AppDataStore.instance.dashboardData = {
        'summary': {'green_points': 37, 'total_rides': 4, 'distance_m': 12500},
        'weekly_goal': {'type': type, 'unit': unit, 'current': current, 'target': target, 'progress': progress, 'period': period, if (type == 'rides') 'system_key': 'weekly_rides'},
        'activity': {'days': <Object>[]},
      };
      addTearDown(AppDataStore.instance.clear);
      await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Welcome Back,\nRiley!'), findsOneWidget);
      expect(find.text('37'), findsOneWidget);
      expect(find.text('12.5 km'), findsOneWidget);
      expect(find.text(text), findsOneWidget);
      expect(find.text(remaining), findsOneWidget);
      expect(find.text('0.0 km this week'), findsOneWidget);
      expect(find.text('2 rides left this week'), findsNothing);
      expect(find.text('Create a Goal'), type == 'rides' ? findsOneWidget : findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('home refreshes its cached totals when returning from another screen', (tester) async {
    AppDataStore.instance.clear();
    AppDataStore.instance.profileData = {'name': 'Riley'};
    AppDataStore.instance.dashboardData = {'summary': {'green_points': 5}};
    FlutterSecureStorage.setMockInitialValues({});
    addTearDown(AppDataStore.instance.clear);
    final paths = <String>[];
    await http.runWithClient(() async {
      await tester.pumpWidget(MaterialApp(navigatorObservers: [homeRouteObserver], home: const HomeScreen()));
      await tester.pumpAndSettle();
      expect(find.text('5'), findsOneWidget);
      expect(find.text('Create a Goal'), findsOneWidget);
      final navigator = Navigator.of(tester.element(find.byType(HomeScreen)));
      await tester.ensureVisible(find.text('Create a Goal'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create a Goal'));
      await tester.pumpAndSettle();
      expect(find.byType(GoalsScreen), findsOneWidget);
      navigator.pop();
      await tester.pumpAndSettle();
      expect(paths, ['/api/v1/goals', '/api/v1/dashboard']);
      expect(find.text('9'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    }, () => MockClient((request) async {
      paths.add(request.url.path);
      if (request.url.path.endsWith('/goals')) return http.Response('{"data": []}', 200);
      return http.Response(jsonEncode({'data': {'summary': {'green_points': 9}}}), 200);
    }));
  });
}
