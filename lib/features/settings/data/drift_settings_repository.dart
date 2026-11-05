import 'dart:convert';


import '../../../core/database/app_database.dart';
import '../domain/settings.dart';

class DriftSettingsRepository implements SettingsRepository {
  DriftSettingsRepository(this._db);

  final AppDatabase _db;

  Settings _parse(List<AppSettingRow> rows) =>
      Settings.fromMap({for (final r in rows) r.key: jsonDecode(r.value)});

  @override
  Stream<Settings> watch() => _db.select(_db.appSettings).watch().map(_parse);

  @override
  Future<Settings> get() async => _parse(await _db.select(_db.appSettings).get());

  @override
  Future<void> set(String key, Object value) => _db
      .into(_db.appSettings)
      .insertOnConflictUpdate(AppSettingsCompanion.insert(key: key, value: jsonEncode(value)));
}
