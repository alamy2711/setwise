import 'package:fl_chart/fl_chart.dart' show BarChart, LineChart, PieChart;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/core/design_system/design_system.dart';

import '../../helpers/pump.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
String _long(DateTime d) => 'On ${d.day} ${_months[d.month - 1]}';
String _short(DateTime d) => '${d.day}/${d.month}';
String _kg(double v) => '${v.toStringAsFixed(1)} kg';

final _points = [
  for (final (i, v) in [82.5, 85.0, 90.5, 101.0].indexed) SwChartPoint(DateTime(2026, 10, 1 + 7 * i), v),
];

Widget _line({
  List<SwChartSeries>? series,
  ValueChanged<SwChartSelection?>? onSelect,
  String? semanticValue,
}) =>
    SizedBox(
      width: 360,
      child: SwLineChart(
        series: series ?? [SwChartSeries(label: 'Bench press', points: _points)],
        formatX: _long,
        formatXAxis: _short,
        formatY: _kg,
        detail: (s, i) => 'Set detail $s.$i',
        onSelect: onSelect,
        semanticLabel: 'Bench press estimated one-rep max',
        semanticValue: semanticValue,
      ),
    );

const _bars = [
  SwBarDatum(label: 'Week of 5 Oct', axisLabel: '5/10', value: 3),
  SwBarDatum(label: 'Week of 12 Oct', axisLabel: '12/10', value: 1),
  SwBarDatum(label: 'Week of 19 Oct', axisLabel: '19/10', value: 0),
  SwBarDatum(label: 'Week of 26 Oct', axisLabel: '26/10', value: 4),
];

Widget _bar({ValueChanged<int?>? onSelect, List<SwBarDatum> bars = _bars}) => SizedBox(
      width: 360,
      child: SwBarChart(
        bars: bars,
        highlightIndex: bars.isEmpty ? null : bars.length - 1,
        wholeNumbers: true,
        formatY: (v) => '${v.round()} wk',
        detail: (i) => 'Bar detail $i',
        onSelect: onSelect,
        semanticLabel: 'Workouts per week',
      ),
    );

const _segments = [
  SwRingSegment(label: 'Upper', value: 50),
  SwRingSegment(label: 'Lower', value: 30),
  SwRingSegment(label: 'Core', value: 20),
];

Widget _ring({ValueChanged<int?>? onSelect, List<SwRingSegment> segments = _segments}) => SwRingChart(
      segments: segments,
      centerValue: '124',
      centerLabel: 'Sets',
      formatShare: (s) => '${(s * 100).round()} percent',
      detail: (i) => 'Ring detail $i',
      onSelect: onSelect,
      semanticLabel: 'Sets by region',
    );

void main() {
  group('chart palette tokens', () {
    for (final (name, c) in [('light', SwColors.light), ('dark', SwColors.dark)]) {
      test('$name series start with the accent and are distinct', () {
        expect(c.chartSeries, hasLength(6));
        expect(c.chartSeries.first, c.accent);
        expect(c.chartSeries.toSet(), hasLength(c.chartSeries.length));
      });

      // Graphical marks need 3:1 against what they sit on (WCAG 1.4.11).
      for (final (bgName, bg) in [('surface', c.surface), ('ground', c.ground)]) {
        test('$name series marks reach 3:1 on $bgName', () {
          for (final s in c.chartSeries) {
            expect(_contrast(s, bg), greaterThanOrEqualTo(3.0), reason: '$s on $bg');
          }
        });
      }

      test('$name muted bars reach 3:1 on surface', () {
        expect(_contrast(c.chartMuted, c.surface), greaterThanOrEqualTo(3.0));
      });
    }

    test('lerp keeps every series slot', () {
      expect(SwColors.light.lerp(SwColors.dark, 0.5).chartSeries, hasLength(6));
    });
  });

  group('swNiceScale', () {
    test('gives 3 to 5 round ticks that cover the data', () {
      for (final (lo, hi) in [(82.5, 101.0), (0.0, 9690.0), (50.0, 92.5), (0.0, 4.0), (1.0, 1.0), (100.0, 100.0), (0.0, 0.0), (3.2, 3.9)]) {
        final s = swNiceScale(lo, hi);
        expect(s.ticks.length, inInclusiveRange(3, 5), reason: '$lo..$hi -> ${s.ticks}');
        expect(s.min, lessThanOrEqualTo(lo));
        expect(s.max, greaterThanOrEqualTo(hi));
        expect(s.ticks.first, s.min);
        expect(s.ticks.last, s.max);
      }
    });

    test('whole numbers and zero baseline', () {
      final s = swNiceScale(0, 3, includeZero: true, wholeNumbers: true);
      expect(s.min, 0);
      for (final t in s.ticks) {
        expect(t, t.roundToDouble());
      }
      expect(swNiceScale(5, 9, includeZero: true).min, 0);
    });

    test('a flat series stays non-negative', () {
      expect(swNiceScale(0.5, 0.5).min, greaterThanOrEqualTo(0));
    });
  });

  for (final dark in [false, true]) {
    final mode = dark ? 'dark' : 'light';
    testWidgets('all charts render in $mode', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await pumpSw(
        tester,
        SingleChildScrollView(
          child: Column(children: [
            _line(),
            _line(series: [
              SwChartSeries(label: 'Machine A', points: _points),
              SwChartSeries(label: 'Machine B', points: [for (final p in _points) SwChartPoint(p.x, p.y - 10)]),
            ]),
            _bar(),
            _ring(),
          ]),
        ),
        dark: dark,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(LineChart), findsNWidgets(2));
      expect(find.byType(BarChart), findsOneWidget);
      expect(find.byType(PieChart), findsOneWidget);
      // Multi-series charts carry a legend; single-series charts do not.
      expect(find.text('Machine A'), findsOneWidget);
      expect(find.text('Bench press'), findsNothing);
    });
  }

  group('SwLineChart', () {
    testWidgets('renders nothing without data', (tester) async {
      await pumpSw(tester, _line(series: const [SwChartSeries(label: 'Empty', points: [])]));
      expect(find.byType(LineChart), findsNothing);
      expect(tester.getSize(find.byType(SwLineChart)).height, 0);
    });

    testWidgets('a single point renders with its date and a padded axis', (tester) async {
      await pumpSw(
        tester,
        _line(series: [SwChartSeries(label: 'Squat', points: [SwChartPoint(DateTime(2026, 11, 3), 100)])]),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(LineChart), findsOneWidget);
      expect(find.text('3/11'), findsOneWidget);
      expect(find.text('100.0 kg'), findsOneWidget); // the middle tick
      expect(find.text('95.0 kg'), findsOneWidget);
      expect(find.text('105.0 kg'), findsOneWidget);
    });

    testWidgets('axis shows the first and last dates', (tester) async {
      await pumpSw(tester, _line());
      expect(find.text('1/10'), findsOneWidget);
      expect(find.text('22/10'), findsOneWidget);
    });

    testWidgets('tap inspects the nearest point and tapping it again clears', (tester) async {
      final selections = <SwChartSelection?>[];
      await pumpSw(tester, _line(onSelect: selections.add));
      final rect = tester.getRect(find.byType(SwLineChart));
      await tester.tapAt(Offset(rect.right - 2, rect.top + 60));
      await tester.pump();

      expect(find.text('101.0 kg'), findsOneWidget);
      expect(find.text('On 22 Oct'), findsOneWidget);
      expect(find.text('Set detail 0.3'), findsOneWidget);
      expect(selections.single!.anchor.pointIndex, 3);
      expect(selections.single!.x, DateTime(2026, 10, 22));

      await tester.tapAt(Offset(rect.right - 2, rect.top + 60));
      await tester.pump();
      expect(find.text('On 22 Oct'), findsNothing);
      expect(selections.last, isNull);
    });

    testWidgets('drag scrubs across points', (tester) async {
      final selections = <SwChartSelection?>[];
      await pumpSw(tester, _line(onSelect: selections.add));
      final rect = tester.getRect(find.byType(SwLineChart));
      final gesture = await tester.startGesture(Offset(rect.right - 2, rect.top + 80));
      await gesture.moveBy(const Offset(-40, 0));
      await gesture.moveBy(const Offset(-300, 0));
      await gesture.up();
      await tester.pump();
      expect(selections.last!.anchor.pointIndex, 0);
      expect(find.text('On 1 Oct'), findsOneWidget);
    });

    testWidgets('multi-series callout lists every series on that day', (tester) async {
      await pumpSw(
        tester,
        _line(series: [
          SwChartSeries(label: 'Machine A', points: _points),
          SwChartSeries(label: 'Machine B', points: [for (final p in _points) SwChartPoint(p.x, p.y - 10)]),
        ]),
      );
      final rect = tester.getRect(find.byType(SwLineChart));
      await tester.tapAt(Offset(rect.right - 2, rect.bottom - 60));
      await tester.pump();
      expect(find.text('On 22 Oct'), findsOneWidget);
      expect(find.text('101.0 kg'), findsOneWidget);
      expect(find.text('91.0 kg'), findsOneWidget);
      expect(find.text('Machine B · Set detail 1.3'), findsOneWidget);
    });

    testWidgets('has a semantics label and steps with increase', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpSw(tester, _line(semanticValue: 'Rising to 101 kg'));
      final node = tester.getSemantics(find.bySemanticsLabel('Bench press estimated one-rep max'));
      expect(node.value, 'Rising to 101 kg');
      expect(node.increasedValue, contains('On 1 Oct'));

      tester.semantics.increase(find.semantics.byLabel('Bench press estimated one-rep max'));
      await tester.pump();
      expect(find.text('On 1 Oct'), findsOneWidget);
      final after = tester.getSemantics(find.bySemanticsLabel('Bench press estimated one-rep max'));
      expect(after.value, 'On 1 Oct, 82.5 kg, Set detail 0.0');
      handle.dispose();
    });

    testWidgets('arrow keys step through points', (tester) async {
      await pumpSw(tester, _line());
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      expect(find.text('On 22 Oct'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      expect(find.text('On 15 Oct'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(find.text('On 15 Oct'), findsNothing);
    });

    testWidgets('does not animate with reduced motion', (tester) async {
      await pumpSw(tester, MediaQuery(data: const MediaQueryData(disableAnimations: true), child: _line()));
      expect(tester.widget<LineChart>(find.byType(LineChart)).duration, Duration.zero);
    });
  });

  group('SwBarChart', () {
    testWidgets('renders nothing without data', (tester) async {
      await pumpSw(tester, _bar(bars: const []));
      expect(find.byType(BarChart), findsNothing);
    });

    testWidgets('a small chart can drop the y axis and still inspect', (tester) async {
      await pumpSw(
        tester,
        SizedBox(
          width: 200,
          child: SwBarChart(
            bars: _bars,
            showYAxis: false,
            formatY: (v) => '${v.round()} wk',
            semanticLabel: 'Workouts per week',
          ),
        ),
      );
      expect(find.text('4 wk'), findsNothing, reason: 'no tick labels');
      final rect = tester.getRect(find.byType(SwBarChart));
      await tester.tapAt(Offset(rect.right - 4, rect.top + 100));
      await tester.pump();
      expect(find.text('4 wk'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tap shows the bucket in a callout', (tester) async {
      int? selected;
      await pumpSw(tester, _bar(onSelect: (i) => selected = i));
      final rect = tester.getRect(find.byType(SwBarChart));
      await tester.tapAt(Offset(rect.right - 4, rect.top + 100));
      await tester.pump();
      expect(selected, 3);
      expect(find.text('Week of 26 Oct'), findsOneWidget);
      expect(find.text('Bar detail 3'), findsOneWidget);
      expect(find.text('4 wk'), findsWidgets); // the callout value (and the top tick)
    });

    testWidgets('labels the axis and exposes semantics', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpSw(tester, _bar());
      expect(find.text('26/10'), findsOneWidget);
      expect(find.bySemanticsLabel('Workouts per week'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('thins x labels when crowded and keeps the last', (tester) async {
      await pumpSw(
        tester,
        _bar(bars: [for (var i = 0; i < 60; i++) SwBarDatum(label: 'Day $i', axisLabel: 'D$i', value: i.toDouble())]),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('D59'), findsOneWidget);
      expect(find.text('D58'), findsNothing);
    });
  });

  group('SwRingChart', () {
    testWidgets('renders nothing without a positive value', (tester) async {
      await pumpSw(tester, _ring(segments: const [SwRingSegment(label: 'None', value: 0)]));
      expect(find.byType(PieChart), findsNothing);
    });

    testWidgets('selecting a segment updates the centre', (tester) async {
      final selections = <int?>[];
      await pumpSw(tester, _ring(onSelect: selections.add));
      expect(find.text('124'), findsOneWidget);
      expect(find.text('Sets'), findsOneWidget);

      final ring = tester.getRect(find.byType(PieChart));
      // Segments run clockwise from 12 o'clock: Upper covers the right half.
      await tester.tapAt(ring.center + const Offset(88, 0));
      await tester.pump();
      expect(selections.last, 0);
      expect(find.text('50 percent'), findsOneWidget);
      expect(find.text('Ring detail 0'), findsOneWidget);
      expect(find.text('124'), findsNothing);

      // Lower runs from 6 o'clock to about 8.
      await tester.tapAt(ring.center + const Offset(-60, 60));
      await tester.pump();
      expect(selections.last, 1);
      expect(find.text('30 percent'), findsOneWidget);

      // The centre clears the selection.
      await tester.tapAt(ring.center);
      await tester.pump();
      expect(selections.last, isNull);
      expect(find.text('124'), findsOneWidget);
    });

    testWidgets('legend entries select segments too', (tester) async {
      await pumpSw(tester, _ring());
      await tester.tap(find.text('Core'));
      await tester.pump();
      expect(find.text('20 percent'), findsOneWidget);
      expect(tester.getSize(find.ancestor(of: find.text('Core'), matching: find.byType(SwPressable))).height,
          greaterThanOrEqualTo(48));
    });

    testWidgets('semantics label and value follow the selection', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpSw(tester, _ring());
      tester.semantics.increase(find.semantics.byLabel('Sets by region'));
      await tester.pump();
      expect(tester.getSemantics(find.bySemanticsLabel('Sets by region')).value, 'Upper, 50 percent, Ring detail 0');
      handle.dispose();
    });
  });
}
