import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/core/design_system/design_system.dart';

import '../../helpers/pump.dart';

void main() {
  group('SwButton', () {
    testWidgets('calls onPressed and exposes a button with its label', (tester) async {
      var taps = 0;
      await pumpSw(tester, SwButton(label: 'Start workout', onPressed: () => taps++));
      await tester.tap(find.text('Start workout'));
      expect(taps, 1);
      expect(
        tester.getSemantics(find.byType(SwButton)),
        matchesSemantics(label: 'Start workout', isButton: true, hasEnabledState: true, isEnabled: true, hasTapAction: true, isFocusable: true),
      );
    });

    testWidgets('is disabled without onPressed and while loading', (tester) async {
      var taps = 0;
      await pumpSw(tester, Column(children: [
        const SwButton(label: 'Disabled', onPressed: null),
        SwButton(label: 'Saving', loading: true, onPressed: () => taps++),
      ]));
      await tester.tap(find.text('Saving'), warnIfMissed: false);
      expect(taps, 0);
    });

    testWidgets('compact buttons keep a 48dp touch target', (tester) async {
      await pumpSw(tester, SwButton(label: 'Add set', size: SwButtonSize.compact, onPressed: () {}));
      expect(tester.getSize(find.byType(SwButton)).height, greaterThanOrEqualTo(48));
    });

    testWidgets('activates with the keyboard', (tester) async {
      var taps = 0;
      await pumpSw(tester, SwButton(label: 'Go', onPressed: () => taps++));
      final focus = tester.widget<FocusableActionDetector>(find.byType(FocusableActionDetector));
      expect(focus.enabled, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(taps, 1);
    });
  });

  testWidgets('SwIconButton is 48dp and named', (tester) async {
    await pumpSw(tester, SwIconButton(icon: Icons.add, semanticLabel: 'Add', onPressed: () {}));
    expect(tester.getSize(find.byType(SwIconButton)), const Size(48, 48));
    expect(find.bySemanticsLabel('Add'), findsOneWidget);
  });

  group('SwNumberStepper', () {
    testWidgets('steps by the increment and reports values', (tester) async {
      double? last;
      await pumpSw(
        tester,
        SwNumberStepper(
          value: 30,
          step: 2.5,
          unit: 'kg',
          label: 'Weight',
          decreaseLabel: 'Decrease',
          increaseLabel: 'Increase',
          onChanged: (v) => last = v,
        ),
      );
      await tester.tap(find.byIcon(LucideIcons.plus));
      await tester.pump();
      expect(last, 32.5);
      expect(find.textContaining('32.5', findRichText: true), findsOneWidget);
    });

    testWidgets('is adjustable for screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      double? last;
      await pumpSw(
        tester,
        SwNumberStepper(
          value: 10,
          label: 'Reps',
          decreaseLabel: 'Decrease',
          increaseLabel: 'Increase',
          onChanged: (v) => last = v,
        ),
      );
      final node = tester.getSemantics(find.bySemanticsLabel('Reps'));
      expect(node.value, '10');
      expect(node.increasedValue, '11');
      tester.semantics.increase(find.semantics.byLabel('Reps'));
      await tester.pump();
      expect(last, 11);
      handle.dispose();
    });

    testWidgets('cannot go below its minimum', (tester) async {
      double? last;
      await pumpSw(
        tester,
        SwNumberStepper(value: 0, label: 'Reps', decreaseLabel: 'Decrease', increaseLabel: 'Increase', onChanged: (v) => last = v),
      );
      await tester.tap(find.byIcon(LucideIcons.minus));
      await tester.pump();
      expect(last, isNull);
    });
  });

  group('SwSetRow', () {
    Widget row({required bool completed, required VoidCallback onToggle, SwSetValue? load}) => SizedBox(
          width: 400,
          child: SwSetRow(
            badge: '1',
            tone: SwSetTone.working,
            previous: '60 × 8',
            load: load ?? const SwSetValue(text: '60', isSuggestion: true),
            reps: const SwSetValue(text: '8', isSuggestion: true),
            completed: completed,
            completeLabel: 'Complete set',
            semanticSummary: 'Set 1. Last time 60 kg × 8.',
            onToggleComplete: onToggle,
          ),
        );

    testWidgets('complete toggle fires and reports selected state', (tester) async {
      var toggled = 0;
      await pumpSw(tester, row(completed: true, onToggle: () => toggled++));
      await tester.tap(find.bySemanticsLabel('Complete set'));
      expect(toggled, 1);
      final node = tester.getSemantics(find.bySemanticsLabel('Complete set'));
      expect(node.getSemanticsData().flagsCollection.isSelected, Tristate.isTrue);
    });

    testWidgets('shows a delta only for confirmed values', (tester) async {
      await pumpSw(
        tester,
        row(completed: false, onToggle: () {}, load: const SwSetValue(text: '62.5', delta: '+2.5', deltaIsBetter: true)),
      );
      expect(find.text('+2.5'), findsOneWidget);
      await pumpSw(
        tester,
        row(completed: false, onToggle: () {}, load: const SwSetValue(text: '60', isSuggestion: true, delta: '+2.5')),
      );
      expect(find.text('+2.5'), findsNothing);
    });

    testWidgets('renders in both themes without overflow at 360dp', (tester) async {
      tester.view.physicalSize = const Size(360 * 3, 800 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      for (final dark in [false, true]) {
        await pumpSw(tester, row(completed: true, onToggle: () {}), dark: dark);
        expect(tester.takeException(), isNull);
      }
    });
  });

  testWidgets('SwChip toggles and reports selection', (tester) async {
    bool? value;
    await pumpSw(tester, SwChip(label: 'Chest', selected: false, onChanged: (v) => value = v));
    await tester.tap(find.text('Chest'));
    expect(value, isTrue);
  });

  testWidgets('SwSegmented selects a segment', (tester) async {
    String? value;
    await pumpSw(
      tester,
      SizedBox(
        width: 320,
        child: SwSegmented<String>(
          segments: const [('w', 'Week'), ('m', 'Month')],
          value: 'w',
          onChanged: (v) => value = v,
        ),
      ),
    );
    await tester.tap(find.text('Month'));
    expect(value, 'm');
  });

  testWidgets('SwToast shows, runs Undo once and disappears', (tester) async {
    var undone = 0;
    await pumpSw(
      tester,
      Builder(
        builder: (context) => SwButton(
          label: 'Remove',
          onPressed: () => SwToast.show(context, message: 'Set removed', actionLabel: 'Undo', onAction: () => undone++),
        ),
      ),
    );
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(find.text('Set removed'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(undone, 1);
    expect(find.text('Set removed'), findsNothing);
  });

  testWidgets('showSwConfirm returns true only on confirm', (tester) async {
    bool? result;
    await pumpSw(
      tester,
      Builder(
        builder: (context) => SwButton(
          label: 'Delete workout',
          onPressed: () async => result = await showSwConfirm(
            context: context,
            title: 'Delete this workout?',
            message: 'It moves to the trash.',
            confirmLabel: 'Delete',
            cancelLabel: 'Cancel',
            destructive: true,
          ),
        ),
      ),
    );
    await tester.tap(find.text('Delete workout'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(result, isFalse);
    await tester.tap(find.text('Delete workout'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
  });

  testWidgets('number pad replaces the prefilled value, then appends', (tester) async {
    double? result;
    await pumpSw(
      tester,
      Builder(
        builder: (context) => SwButton(
          label: 'Edit',
          onPressed: () async => result = await showSwNumberPad(
            context: context,
            title: 'Weight',
            initial: 60,
            unit: 'kg',
            step: 2.5,
            labels: const SwNumberPadLabels(done: 'Done', backspace: 'Delete digit', decrease: 'Decrease', increase: 'Increase'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    for (final k in ['6', '2', '.', '5']) {
      await tester.tap(find.bySemanticsLabel(k));
      await tester.pump();
    }
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(result, 62.5);
  });
}
