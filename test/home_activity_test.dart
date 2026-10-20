import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greenride_app/core/widgets/green_card.dart';
import 'package:greenride_app/features/home/home_screen.dart';
import 'package:greenride_app/services/app_data_store.dart';

void main() {
  for (final values in [<int>[12000, 6000, 0], <int>[0]]) {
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
      if (values.first > 0) {
        expect(bars[1].constraints!.maxHeight,
            closeTo(bars[0].constraints!.maxHeight / 2, 0.01));
      }
      // Missing days must remain empty, rather than repeating the last value.
      expect(bars.last.constraints!.maxHeight, 0);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
