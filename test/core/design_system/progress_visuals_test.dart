import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/core/design_system/components/progress_visuals.dart';
import 'package:setwise/core/design_system/design_system.dart';

import '../../helpers/pump.dart';

void main() {
  group('SwDeltaBadge', () {
    testWidgets('draws the sign as an arrow', (tester) async {
      await pumpSw(tester, const SwDeltaBadge(text: '−1.4 kg', trend: SwTrend.neutral));
      expect(find.text('1.4 kg'), findsOneWidget);
      expect(findSwIcon(SwIcons.arrowDown), findsOneWidget);

      await pumpSw(tester, const SwDeltaBadge(text: '+3', trend: SwTrend.up));
      expect(find.text('3'), findsOneWidget);
      expect(findSwIcon(SwIcons.arrowUp), findsOneWidget);
    });

    testWidgets('no arrow for a change without a sign', (tester) async {
      await pumpSw(tester, const SwDeltaBadge(text: 'No change', trend: SwTrend.neutral));
      expect(find.text('No change'), findsOneWidget);
      expect(find.byType(SwIcon), findsNothing);
    });
  });

  testWidgets('SwStatTile reads as one node with its change, and can be tapped', (tester) async {
    var taps = 0;
    await pumpSw(
      tester,
      SizedBox(
        width: 180,
        child: SwStatTile(
          label: 'Volume',
          value: '12,450',
          unit: 'kg',
          icon: SwIcons.dumbbell,
          delta: '+1,200',
          trend: SwTrend.up,
          semanticDelta: '+1,200 from the previous period',
          onTap: () => taps++,
        ),
      ),
    );
    expect(find.bySemanticsLabel('Volume: 12,450 kg, +1,200 from the previous period'), findsOneWidget);
    await tester.tap(find.byType(SwStatTile));
    expect(taps, 1);
  });

  testWidgets('tiles, sparkline, week grid and meter render in both themes at 320 dp', (tester) async {
    for (final dark in [false, true]) {
      await pumpSw(
        tester,
        SizedBox(
          width: 288,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SwTileGrid(
                children: [
                  SwStatTile(label: 'Workouts', value: '14', delta: '+3', trend: SwTrend.up),
                  SwStatTile(label: 'Volume', value: '124,500', unit: 'kg'),
                  SwStatTile(label: 'Sets', value: '212', delta: '−8', trend: SwTrend.down),
                ],
              ),
              const SwSparkline(values: [82, 81.6, 81.9, 81.2, 81]),
              const SwWeekGrid(counts: [0, 2, 3, 9, 1], highlight: {3, 4}, labels: ('1 Jan', '29 Jan')),
              const SwMeterRow(label: 'Chest', value: '24', fraction: 1),
              const SwMeterRow(label: 'Hamstrings and more', value: '3', fraction: 0.1),
              const SwIconBadge(icon: SwIcons.record),
            ],
          ),
        ),
        dark: dark,
      );
      expect(tester.takeException(), isNull);
      expect(find.bySemanticsLabel('Chest: 24'), findsOneWidget);
    }
  });
}
