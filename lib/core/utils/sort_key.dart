/// Fractional indexing for user-ordered rows (DATABASE.md, "Conventions").
///
/// Keys are strings over a base-62 alphabet that sort the same way in Dart and in SQLite (both
/// compare code units / bytes). [between] returns a key strictly between two neighbours, so moving
/// a row writes only that row.
abstract final class SortKey {
  static const _digits = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz';
  static const _base = 62;

  /// The key for the first row of an empty list.
  static const String first = 'V';

  /// A key that sorts after [last] (or [first] when the list is empty).
  static String after(String? last) => between(last, null);

  /// A key that sorts before [firstKey].
  static String before(String? firstKey) => between(null, firstKey);

  /// A key strictly between [a] and [b]. Null means "open end". Requires a < b when both are given.
  static String between(String? a, String? b) {
    if (a != null && b != null && a.compareTo(b) >= 0) {
      throw ArgumentError('SortKey.between: "$a" must sort before "$b"');
    }
    final lo = a ?? '';
    final buffer = StringBuffer();
    var i = 0;
    var bPrefixOpen = b != null; // still tracking b's prefix
    while (true) {
      final loDigit = i < lo.length ? _digits.indexOf(lo[i]) : 0;
      final hiDigit = bPrefixOpen && i < b!.length ? _digits.indexOf(b[i]) : _base;
      if (hiDigit - loDigit > 1) {
        buffer.write(_digits[(loDigit + hiDigit) ~/ 2]);
        return buffer.toString();
      }
      // No room at this position: copy lo's digit and go one level deeper.
      buffer.write(_digits[loDigit]);
      if (hiDigit > loDigit) bPrefixOpen = false; // anything longer now sorts below b
      i++;
    }
  }

  /// [count] evenly spread keys, for seeding or rebuilding an order in one go.
  static List<String> spread(int count) {
    final keys = <String>[];
    String? last;
    for (var i = 0; i < count; i++) {
      last = after(last);
      keys.add(last);
    }
    return keys;
  }
}
