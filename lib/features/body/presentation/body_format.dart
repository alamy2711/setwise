import '../../../core/units/load.dart';
import '../../../core/units/number_format.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/body.dart';

/// Decimals shown for [kind] in [units]: two for inches (quarter steps), one otherwise.
int measurementDecimals(MeasurementKind kind, MeasurementUnits units) =>
    kind == MeasurementKind.length && units.length == LengthUnit.inch ? 2 : 1;

/// A display value as a number without its unit: "81.6", "180", "33.25".
String formatMeasurementNumber(double display, MeasurementKind kind, MeasurementUnits units) {
  final d = measurementDecimals(kind, units);
  return formatLogNumber(double.parse(display.toStringAsFixed(d)), maxDecimals: d);
}

/// A stored (canonical) value in the user's units: "81.6 kg", "180 lb", "33.5 in", "18.2 %".
String formatMeasurement(double canonical, MeasurementKind kind, MeasurementUnits units) =>
    '${formatMeasurementNumber(units.toDisplay(kind, canonical), kind, units)} ${units.symbol(kind)}';

/// A change between two stored values, signed, in the user's units: "+0.4 kg", "−1.25 in". Null
/// when there is nothing to compare; [AppLocalizations.bodyNoChange] when it rounds to zero.
String? formatMeasurementChange(double? change, MeasurementKind kind, MeasurementUnits units, AppLocalizations l) {
  if (change == null) return null;
  final d = measurementDecimals(kind, units);
  final display = double.parse(units.toDisplay(kind, change).toStringAsFixed(d));
  if (display == 0) return l.bodyNoChange;
  return '${display > 0 ? '+' : '−'}${formatLogNumber(display.abs(), maxDecimals: d)} ${units.symbol(kind)}';
}

/// The largest value the entry pad accepts for [kind], in display units.
double measurementMax(MeasurementKind kind, MeasurementUnits units) => switch (kind) {
      MeasurementKind.mass => units.mass == LoadUnit.lb ? 1000 : 500,
      MeasurementKind.length => units.length == LengthUnit.inch ? 120 : 300,
      MeasurementKind.percent => 100,
    };
