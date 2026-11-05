/// How a load is measured. `level` is a machine's pin position or stack number: it is never
/// converted to kilograms or mixed into kg totals (D3).
enum LoadUnit {
  kg('kg'),
  lb('lb'),
  level('level');

  const LoadUnit(this.dbValue);

  final String dbValue;

  static LoadUnit fromDb(String value) => values.firstWhere((u) => u.dbValue == value);

  bool get isMass => this != level;
}

const double kgPerLb = 0.45359237;

/// A load as the user entered it.
class Load {
  const Load(this.value, this.unit);

  final double value;
  final LoadUnit unit;

  /// Kilograms, or null for `level` loads.
  double? get kg => switch (unit) {
        LoadUnit.kg => value,
        LoadUnit.lb => value * kgPerLb,
        LoadUnit.level => null,
      };

  /// Converts to [target]. Level loads cannot be converted and are returned unchanged.
  Load convertTo(LoadUnit target) {
    if (unit == target || !unit.isMass || !target.isMass) return this;
    return target == LoadUnit.kg ? Load(value * kgPerLb, LoadUnit.kg) : Load(value / kgPerLb, LoadUnit.lb);
  }

  @override
  bool operator ==(Object other) => other is Load && other.value == value && other.unit == unit;

  @override
  int get hashCode => Object.hash(value, unit);

  @override
  String toString() => '$value ${unit.dbValue}';
}
