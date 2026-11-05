import 'package:setwise/features/health/domain/health.dart';

/// Health Connect in memory. Records other apps wrote are in [records]; what Setwise wrote is in
/// [written] and comes back from [readWeights] under Setwise's own package name, as on a phone.
class FakeHealthGateway implements HealthGateway {
  FakeHealthGateway({
    this.availabilityValue = HealthAvailability.available,
    this.permitted = true,
    this.grantOnRequest = true,
    this.steps,
  });

  HealthAvailability availabilityValue;
  bool permitted;
  bool grantOnRequest;
  List<int>? steps;

  /// Thrown by every read, write and delete while set.
  Object? failWith;

  List<HealthWeightRecord> records = [];
  final Map<String, HealthWeightWrite> written = {};
  final List<String> deleted = [];
  int upserts = 0;
  int reads = 0;
  int requests = 0;
  int installs = 0;
  int calls = 0;

  void _maybeFail() {
    if (failWith case final e?) throw e;
  }

  @override
  Future<HealthAvailability> availability() async {
    calls++;
    return availabilityValue;
  }

  @override
  Future<bool> hasPermissions() async {
    calls++;
    return permitted;
  }

  @override
  Future<bool> requestPermissions() async {
    calls++;
    requests++;
    if (grantOnRequest) permitted = true;
    return permitted;
  }

  @override
  Future<List<HealthWeightRecord>> readWeights(DateTime start, DateTime end) async {
    calls++;
    reads++;
    _maybeFail();
    bool inside(DateTime t) => !t.isBefore(start) && t.isBefore(end);
    return [
      for (final r in records)
        if (inside(r.time)) r,
      for (final w in written.values)
        if (inside(w.time))
          HealthWeightRecord(id: 'hc-${w.clientRecordId}', time: w.time, kg: w.kg, sourcePackage: setwisePackageName),
    ];
  }

  @override
  Future<void> upsertWeight(HealthWeightWrite weight) async {
    calls++;
    _maybeFail();
    upserts++;
    final old = written[weight.clientRecordId];
    if (old == null || old.version < weight.version) written[weight.clientRecordId] = weight;
  }

  @override
  Future<void> deleteWeight(String clientRecordId) async {
    calls++;
    _maybeFail();
    deleted.add(clientRecordId);
    written.remove(clientRecordId);
  }

  @override
  Future<List<int>> dailySteps(List<DateTime> days) async {
    calls++;
    _maybeFail();
    final s = steps ?? const [];
    // The last values belong to the last days; earlier days have none.
    final skip = days.length - s.length;
    return [for (var i = 0; i < days.length; i++) i >= skip ? s[i - skip] : 0];
  }

  @override
  Future<void> install() async => installs++;
}
