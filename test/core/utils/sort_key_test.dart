import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/core/utils/sort_key.dart';

void main() {
  group('SortKey', () {
    test('first key and appending sort in order', () {
      final keys = SortKey.spread(200);
      expect(keys.first, SortKey.first);
      expect([...keys]..sort(), keys);
      expect(keys.toSet().length, keys.length);
    });

    test('between is strictly between, including adjacent and prefix keys', () {
      const pairs = [
        ['V', 'W'],
        ['V', 'VV'],
        ['V1', 'W'],
        ['Vz', 'W'],
        ['VV', 'VW'],
        ['0V', '1'],
        ['y', 'z'],
      ];
      for (final p in pairs) {
        final k = SortKey.between(p[0], p[1]);
        expect(k.compareTo(p[0]) > 0 && k.compareTo(p[1]) < 0, isTrue, reason: '$p → $k');
      }
    });

    test('before always finds room, even before the smallest key', () {
      var key = SortKey.first;
      for (var i = 0; i < 100; i++) {
        final next = SortKey.before(key);
        expect(next.compareTo(key) < 0, isTrue);
        expect(next.endsWith('0'), isFalse);
        key = next;
      }
    });

    test('random insertions keep a consistent order', () {
      final rnd = Random(7);
      final list = <String>[SortKey.first];
      for (var i = 0; i < 2000; i++) {
        final at = rnd.nextInt(list.length + 1);
        final key = SortKey.between(at == 0 ? null : list[at - 1], at == list.length ? null : list[at]);
        list.insert(at, key);
      }
      expect([...list]..sort(), list);
      expect(list.every((k) => k.length < 40), isTrue);
    });

    test('rejects reversed bounds', () {
      expect(() => SortKey.between('W', 'V'), throwsArgumentError);
    });
  });
}
