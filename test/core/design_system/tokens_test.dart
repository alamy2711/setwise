import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/core/design_system/design_system.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  for (final (name, c) in [('light', SwColors.light), ('dark', SwColors.dark)]) {
    group('$name palette meets WCAG AA (4.5:1) for text', () {
      final backgrounds = {'ground': c.ground, 'surface': c.surface, 'raised': c.raised};
      final textRoles = {
        'ink': c.ink,
        'muted': c.muted,
        'faint': c.faint,
        'accent': c.accent,
        'positive': c.positive,
        'negative': c.negative,
      };
      for (final t in textRoles.entries) {
        for (final b in backgrounds.entries) {
          test('${t.key} on ${b.key}', () {
            expect(_contrast(t.value, b.value), greaterThanOrEqualTo(4.5));
          });
        }
      }
      test('labels on filled controls', () {
        expect(_contrast(c.onPrimary, c.primary), greaterThanOrEqualTo(4.5));
        expect(_contrast(c.onAccent, c.accent), greaterThanOrEqualTo(4.5));
        expect(_contrast(c.negative, c.negativeSoft), greaterThanOrEqualTo(4.5));
        expect(_contrast(c.accentOnInverse, c.ink), greaterThanOrEqualTo(4.5));
        expect(_contrast(c.ground, c.ink), greaterThanOrEqualTo(4.5));
      });
      test('completed set row keeps values legible', () {
        expect(_contrast(c.ink, c.accentSoft), greaterThanOrEqualTo(4.5));
        expect(_contrast(c.accent, c.accentSoft), greaterThanOrEqualTo(4.5));
      });
    });
  }

  test('number styles use tabular figures', () {
    for (final s in [SwTypography.base.numberXL, SwTypography.base.numberL, SwTypography.base.numberM, SwTypography.base.numberS]) {
      expect(s.fontFeatures, contains(const FontFeature.tabularFigures()));
    }
  });
}
