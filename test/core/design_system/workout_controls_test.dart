import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/core/design_system/components/workout_controls.dart';
import 'package:setwise/core/design_system/design_system.dart';

import '../../helpers/pump.dart';

void main() {
  group('SwBigValue', () {
    testWidgets('steps by the increment, shows the new value at once and follows the data after', (tester) async {
      final changes = <double>[];
      Widget build(double? value) => SizedBox(
            width: 170,
            child: SwBigValue(
              value: value,
              unit: 'kg',
              label: 'Weight',
              decreaseLabel: 'Decrease',
              increaseLabel: 'Increase',
              step: 2.5,
              onChanged: changes.add,
            ),
          );
      await pumpSw(tester, build(60));
      await tester.tap(findSwIcon(SwIcons.plus));
      await tester.pump();
      await tester.tap(findSwIcon(SwIcons.plus));
      await tester.pump();
      expect(changes, [62.5, 65]);
      expect(find.text('65'), findsOneWidget, reason: 'two quick taps before the data catches up');

      await pumpSw(tester, build(62.5));
      expect(find.text('65'), findsOneWidget, reason: 'the first write echoing back does not undo the second');
      await pumpSw(tester, build(65));
      await pumpSw(tester, build(70));
      expect(find.text('70'), findsOneWidget, reason: 'an outside change shows once the steps have landed');
    });

    testWidgets('is one adjustable value for screen readers', (tester) async {
      final changes = <double>[];
      await pumpSw(
        tester,
        SizedBox(
          width: 170,
          child: SwBigValue(
            value: 8,
            unit: 'reps',
            label: 'Reps',
            decreaseLabel: 'Decrease',
            increaseLabel: 'Increase',
            onChanged: changes.add,
            onTapValue: () {},
          ),
        ),
      );
      final node = tester.getSemantics(find.bySemanticsLabel('Reps'));
      expect(node.value, '8 reps');
      expect(node.increasedValue, '9 reps');
      node.owner!.performAction(node.id, ui.SemanticsAction.increase);
      await tester.pump();
      expect(changes, [9]);
    });
  });

  testWidgets('SwSetDots: kinds by shape and icon, records marked, current selected', (tester) async {
    int? tapped;
    await pumpSw(
      tester,
      SwSetDots(
        dots: const [
          SwSetDot(done: true, current: false, kind: SwDotKind.warmup, semanticLabel: 'Set W'),
          SwSetDot(done: true, current: false, kind: SwDotKind.working, number: 1, record: true, semanticLabel: 'Set 1'),
          SwSetDot(done: false, current: true, kind: SwDotKind.working, number: 2, semanticLabel: 'Set 2'),
          SwSetDot(done: false, current: false, kind: SwDotKind.drop, semanticLabel: 'Set D'),
        ],
        onTap: (i) => tapped = i,
        onAdd: () {},
        addLabel: 'Add set',
      ),
    );
    expect(findSwIcon(SwIcons.check), findsOneWidget);
    expect(findSwIcon(SwIcons.record), findsOneWidget);
    expect(findSwIcon(SwIcons.dropSet), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(tester.getSemantics(find.bySemanticsLabel('Set 2')).flagsCollection.isSelected, ui.Tristate.isTrue);
    await tester.tap(find.bySemanticsLabel('Set D'));
    expect(tapped, 3);
  });
}
