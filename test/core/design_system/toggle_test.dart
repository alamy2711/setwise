import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/core/design_system/design_system.dart';

import '../../helpers/pump.dart';

/// Holds the value so taps round-trip like a real screen.
class _Host extends StatefulWidget {
  const _Host({required this.row, this.enabled = true});

  final bool row;
  final bool enabled;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  bool value = false;

  @override
  Widget build(BuildContext context) {
    final onChanged = widget.enabled ? (bool v) => setState(() => value = v) : null;
    return widget.row
        ? SwSwitchRow(title: 'Start after each set', subtitle: 'When you tick a set', value: value, onChanged: onChanged)
        : SwSwitch(value: value, semanticLabel: 'Keep screen on', onChanged: onChanged);
  }
}

bool _toggled(WidgetTester tester, String label) =>
    tester.getSemantics(find.bySemanticsLabel(label)).getSemanticsData().flagsCollection.isToggled == Tristate.isTrue;

void main() {
  group('SwSwitch', () {
    testWidgets('toggles on tap and reports toggled semantics with its label', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpSw(tester, const _Host(row: false));
      expect(_toggled(tester, 'Keep screen on'), isFalse);
      await tester.tap(find.byType(SwSwitch));
      await tester.pumpAndSettle();
      expect(_toggled(tester, 'Keep screen on'), isTrue);
      handle.dispose();
    });

    testWidgets('has a 48dp touch target', (tester) async {
      await pumpSw(tester, const _Host(row: false));
      final size = tester.getSize(find.byType(SwSwitch));
      expect(size.height, greaterThanOrEqualTo(48));
      expect(size.width, greaterThanOrEqualTo(48));
    });

    testWidgets('toggles from the keyboard', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpSw(tester, const _Host(row: false));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(_toggled(tester, 'Keep screen on'), isTrue);
      handle.dispose();
    });

    testWidgets('is disabled without onChanged', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpSw(tester, const _Host(row: false, enabled: false));
      await tester.tap(find.byType(SwSwitch), warnIfMissed: false);
      await tester.pumpAndSettle();
      final data = tester.getSemantics(find.bySemanticsLabel('Keep screen on')).getSemanticsData();
      expect(data.flagsCollection.isToggled, Tristate.isFalse);
      expect(data.flagsCollection.isEnabled, Tristate.isFalse);
      handle.dispose();
    });

    testWidgets('does not animate when the platform asks for reduced motion', (tester) async {
      await pumpSw(
        tester,
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: const _Host(row: false),
          ),
        ),
      );
      await tester.tap(find.byType(SwSwitch));
      await tester.pump();
      final align = tester.widget<AnimatedAlign>(find.byType(AnimatedAlign));
      expect(align.duration, Duration.zero);
      expect(align.alignment, Alignment.centerRight);
    });
  });

  group('SwSwitchRow', () {
    testWidgets('the whole row toggles and reads as one control', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpSw(tester, const SizedBox(width: 360, child: _Host(row: true)));
      await tester.tap(find.text('Start after each set'));
      await tester.pumpAndSettle();
      expect(_toggled(tester, 'Start after each set'), isTrue);
      final data = tester.getSemantics(find.bySemanticsLabel('Start after each set')).getSemanticsData();
      expect(data.hint, 'When you tick a set');
      handle.dispose();
    });

    testWidgets('both states contrast at least 3:1 with the surface (WCAG 1.4.11)', (tester) async {
      for (final theme in [SetwiseTheme.light, SetwiseTheme.dark]) {
        final c = theme.colors;
        // Off: faint outline and thumb; on: ink track.
        expect(_contrast(c.faint, c.surface), greaterThanOrEqualTo(3), reason: '${c.brightness} off');
        expect(_contrast(c.primary, c.surface), greaterThanOrEqualTo(3), reason: '${c.brightness} on');
        expect(_contrast(c.onPrimary, c.primary), greaterThanOrEqualTo(3), reason: '${c.brightness} thumb');
      }
    });
  });
}

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}
