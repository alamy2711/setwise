/// Formats a logged number without trailing zeros: 32.5 → "32.5", 40.0 → "40", 12.25 → "12.25".
///
/// Uses a period as decimal separator; locale-aware formatting arrives with the units module.
String formatLogNumber(num value, {int maxDecimals = 2}) {
  if (value == value.roundToDouble()) return value.toInt().toString();
  var s = value.toStringAsFixed(maxDecimals);
  while (s.contains('.') && (s.endsWith('0') || s.endsWith('.'))) {
    s = s.substring(0, s.length - 1);
  }
  return s;
}

/// Parses user input; accepts both "." and "," as decimal separators. Returns null when invalid.
double? parseLogNumber(String input) {
  final cleaned = input.trim().replaceAll(',', '.');
  if (cleaned.isEmpty) return null;
  return double.tryParse(cleaned);
}

/// Steps [value] by [step] and snaps to the step grid so 0.1 drift never accumulates
/// (e.g. 2.5 kg steps from 32.5 give exactly 35, not 34.999999).
double stepValue(double value, double step, {required int direction, double min = 0, double? max}) {
  // From an off-grid value, step to the nearest grid point in the requested direction:
  // 33 with 2.5 steps goes up to 35 and down to 32.5.
  final q = value / step;
  final index = direction > 0 ? (q + 1e-9).floor() + 1 : (q - 1e-9).ceil() - 1;
  final next = index * step;
  final rounded = double.parse(next.toStringAsFixed(4));
  if (rounded < min) return min;
  if (max != null && rounded > max) return max;
  return rounded;
}
