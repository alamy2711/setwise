import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/core/units/number_format.dart';

void main() {
  group('formatLogNumber', () {
    test('drops trailing zeros', () {
      expect(formatLogNumber(40.0), '40');
      expect(formatLogNumber(32.5), '32.5');
      expect(formatLogNumber(12.25), '12.25');
      expect(formatLogNumber(20.10), '20.1');
    });
  });

  group('parseLogNumber', () {
    test('accepts comma and dot decimals', () {
      expect(parseLogNumber('32,5'), 32.5);
      expect(parseLogNumber(' 32.5 '), 32.5);
    });
    test('rejects empty and garbage', () {
      expect(parseLogNumber(''), isNull);
      expect(parseLogNumber('abc'), isNull);
    });
  });

  group('stepValue', () {
    test('steps on the grid without float drift', () {
      var v = 0.0;
      for (var i = 0; i < 40; i++) {
        v = stepValue(v, 2.5, direction: 1);
      }
      expect(v, 100);
      expect(stepValue(0.3, 0.1, direction: 1), 0.4);
    });
    test('snaps off-grid values to the nearest step in the requested direction', () {
      expect(stepValue(33, 2.5, direction: 1), 35);
      expect(stepValue(33, 2.5, direction: -1), 32.5);
      expect(stepValue(32.5, 2.5, direction: -1), 30);
    });
    test('clamps to min and max', () {
      expect(stepValue(0, 2.5, direction: -1), 0);
      expect(stepValue(99, 5, direction: 1, max: 100), 100);
      expect(stepValue(100, 5, direction: 1, max: 100), 100);
    });
  });
}
