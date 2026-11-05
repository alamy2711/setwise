import 'dart:io';

import 'package:health/health.dart' hide HealthException;

import '../domain/health.dart';

/// [HealthGateway] over the `health` plugin (Health Connect on Android). Weight is in kilograms
/// both ways, the plugin's unit for WEIGHT. Only bootstrap creates it; tests never load the plugin.
class PluginHealthGateway implements HealthGateway {
  PluginHealthGateway([Health? health]) : _health = health ?? Health();

  final Health _health;
  bool _configured = false;

  static const _types = [HealthDataType.WEIGHT, HealthDataType.STEPS];
  static const _access = [HealthDataAccess.READ_WRITE, HealthDataAccess.READ];

  Future<void> _ready() async {
    if (_configured) return;
    await _health.configure();
    _configured = true;
  }

  /// Runs a plugin call, turning its errors into [HealthException]s.
  Future<T> _call<T>(Future<T> Function() body) async {
    try {
      await _ready();
      return await body();
    } on HealthException {
      rethrow;
    } on UnsupportedError catch (e) {
      // The plugin's "Health Connect is not available" check.
      throw HealthException(HealthProblem.notInstalled, e.message);
    } catch (e) {
      throw HealthException(HealthProblem.failed, '$e');
    }
  }

  @override
  Future<HealthAvailability> availability() async {
    if (!Platform.isAndroid) return HealthAvailability.unsupported;
    // The plugin catches its own errors and returns null.
    return switch (await _health.getHealthConnectSdkStatus()) {
      HealthConnectSdkStatus.sdkAvailable => HealthAvailability.available,
      // Android reports "not installed" and "too old" the same way.
      HealthConnectSdkStatus.sdkUnavailableProviderUpdateRequired => HealthAvailability.needsUpdate,
      HealthConnectSdkStatus.sdkUnavailable || null => HealthAvailability.unsupported,
    };
  }

  @override
  Future<bool> hasPermissions() =>
      _call(() async => await _health.hasPermissions(_types, permissions: _access) ?? false);

  @override
  Future<bool> requestPermissions() => _call(() async {
        await _health.requestAuthorization(_types, permissions: _access);
        // The dialog may grant some of the three; check all of them.
        return await _health.hasPermissions(_types, permissions: _access) ?? false;
      });

  @override
  Future<List<HealthWeightRecord>> readWeights(DateTime start, DateTime end) => _call(() async {
        final points = await _health.getHealthDataFromTypes(
          types: const [HealthDataType.WEIGHT],
          startTime: start,
          endTime: end,
        );
        return [
          for (final p in points)
            if (p.value case NumericHealthValue(:final numericValue))
              HealthWeightRecord(
                id: p.uuid,
                time: p.dateFrom,
                kg: numericValue.toDouble(),
                sourcePackage: p.sourceName,
              ),
        ];
      });

  @override
  Future<void> upsertWeight(HealthWeightWrite weight) => _call(() async {
        final ok = await _health.writeHealthData(
          value: weight.kg,
          type: HealthDataType.WEIGHT,
          startTime: weight.time,
          clientRecordId: weight.clientRecordId,
          // Epoch ms fit a double exactly; the plugin turns it back into a Long.
          clientRecordVersion: weight.version.toDouble(),
          recordingMethod: RecordingMethod.manual,
        );
        if (!ok) throw const HealthException(HealthProblem.failed, 'Writing weight failed');
      });

  @override
  Future<void> deleteWeight(String clientRecordId) => _call(() async {
        final ok = await _health.deleteByClientRecordId(
          dataTypeKey: HealthDataType.WEIGHT,
          clientRecordId: clientRecordId,
        );
        if (!ok) throw const HealthException(HealthProblem.failed, 'Deleting weight failed');
      });

  @override
  Future<List<int>> dailySteps(List<DateTime> days) => _call(() async {
        final totals = await Future.wait([
          for (final d in days) _health.getTotalStepsInInterval(d, DateTime(d.year, d.month, d.day + 1)),
        ]);
        if (totals.any((t) => t == null)) throw const HealthException(HealthProblem.failed, 'Reading steps failed');
        return [for (final t in totals) t!];
      });

  @override
  Future<void> install() => _health.installHealthConnect();
}
