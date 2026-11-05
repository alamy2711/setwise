import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/services.dart';

import '../../time/clock.dart';
import '../../utils/text_normalize.dart';
import '../app_database.dart';

const datasetAssetPath = 'assets/dataset/exercises.json';

/// Loads the bundled dataset and upserts it (DATABASE.md, "Migrations and integrity").
///
/// Idempotent: runs only when the bundled `datasetVersion` differs from the stored one. Writes
/// dataset-owned columns only, so the user's renames, aliases, rest defaults and archive choices
/// survive. Bundled exercises that disappear upstream are archived, never deleted.
class DatasetSeeder {
  DatasetSeeder(this.db, {Clock clock = const SystemClock()}) : _clock = clock; // ignore: prefer_initializing_formals

  final AppDatabase db;
  final Clock _clock;

  static Future<Map<String, Object?>> loadBundled(AssetBundle bundle) async =>
      jsonDecode(await bundle.loadString(datasetAssetPath)) as Map<String, Object?>;

  Future<String?> storedVersion() async {
    final row = await (db.select(db.datasetMeta)..where((t) => t.key.equals('version'))).getSingleOrNull();
    return row?.value;
  }

  /// Seeds [data] if its version is new. Returns true when anything was written.
  Future<bool> seedIfNeeded(Map<String, Object?> data) async {
    final version = data['datasetVersion']! as String;
    if (await storedVersion() == version) return false;
    await seed(data);
    return true;
  }

  Future<void> seed(Map<String, Object?> data) async {
    final now = _clock.now().ms;
    final muscles = (data['muscles']! as List).cast<Map<String, Object?>>();
    final kinds = (data['equipmentKinds']! as List).cast<Map<String, Object?>>();
    final categories = (data['categories']! as List).cast<Map<String, Object?>>();
    final exercises = (data['exercises']! as List).cast<Map<String, Object?>>();
    final source = data['source']! as Map<String, Object?>;

    await db.transaction(() async {
      await db.batch((b) {
        b.insertAllOnConflictUpdate(db.muscleGroups, [
          for (final m in muscles)
            MuscleGroupsCompanion.insert(
              id: m['id']! as String,
              name: m['name']! as String,
              region: m['region']! as String,
              sortKey: m['sortKey']! as String,
            ),
        ]);
        b.insertAllOnConflictUpdate(db.equipmentKinds, [
          for (final k in kinds)
            EquipmentKindsCompanion.insert(
              id: k['id']! as String,
              name: k['name']! as String,
              defaultLoadMode: k['defaultLoadMode']! as String,
            ),
        ]);
        b.insertAllOnConflictUpdate(db.categories, [
          for (final c in categories)
            CategoriesCompanion.insert(
              id: c['id']! as String,
              name: c['name']! as String,
              sortKey: c['sortKey']! as String,
            ),
        ]);
      });

      // Existing custom names and user aliases feed the search text.
      final customNames = {
        for (final r in await (db.select(db.exercises)..where((t) => t.source.equals('bundled'))).get())
          r.id: r.customName,
      };
      final userAliases = <String, List<String>>{};
      for (final a in await (db.select(db.exerciseAliases)..where((t) => t.isCustom.equals(true))).get()) {
        userAliases.putIfAbsent(a.exerciseId, () => []).add(a.alias);
      }

      final keys = <String>{};
      await db.batch((b) {
        for (final e in exercises) {
          final key = e['key']! as String;
          keys.add(key);
          final name = e['name']! as String;
          final aliases = (e['aliases']! as List).cast<String>();
          final instructions = (e['instructions']! as List).cast<String>();
          final search = buildSearchText(name, customNames[key], [...aliases, ...?userAliases[key]]);
          // Dataset-owned columns only. variation_of_id is set in a second pass, once every row
          // it may point at exists.
          final owned = ExercisesCompanion(
            name: Value(name),
            searchText: Value(search),
            categoryId: Value(e['category']! as String),
            equipmentKindId: Value(e['equipmentKind'] as String?),
            trackingType: Value(e['trackingType']! as String),
            mechanic: Value(e['mechanic'] as String?),
            force: Value(e['force'] as String?),
            level: Value(e['level'] as String?),
            instructions: Value(instructions.isEmpty ? null : jsonEncode(instructions)),
            licenseCode: Value(e['license'] as String?),
            licenseAuthor: Value(e['licenseAuthor'] as String?),
            updatedAt: Value(now),
          );
          b.insert(
            db.exercises,
            owned.copyWith(
              id: Value(key),
              source: const Value('bundled'),
              sourceKey: Value(key),
              createdAt: Value(now),
            ),
            onConflict: DoUpdate((_) => owned, target: [db.exercises.id]),
          );
          b.deleteWhere(db.exerciseMuscles, (t) => t.exerciseId.equals(key));
          b.insertAll(db.exerciseMuscles, [
            for (final m in (e['primaryMuscles']! as List).cast<String>())
              ExerciseMusclesCompanion.insert(exerciseId: key, muscleId: m, role: 'primary'),
            for (final m in (e['secondaryMuscles']! as List).cast<String>())
              if (!(e['primaryMuscles']! as List).contains(m))
                ExerciseMusclesCompanion.insert(exerciseId: key, muscleId: m, role: 'secondary'),
          ]);
          b.deleteWhere(db.exerciseAliases, (t) => t.exerciseId.equals(key) & t.isCustom.equals(false));
          b.insertAll(db.exerciseAliases, [
            for (var i = 0; i < aliases.length; i++)
              ExerciseAliasesCompanion.insert(id: '$key#$i', exerciseId: key, alias: aliases[i]),
          ]);
        }
        for (final e in exercises) {
          b.update(
            db.exercises,
            ExercisesCompanion(variationOfId: Value(e['variationOf'] as String?)),
            where: ($ExercisesTable t) => t.id.equals(e['key']! as String),
          );
        }
      });

      // Removed upstream: archive (history may reference them), never delete.
      await (db.update(db.exercises)
            ..where((t) => t.source.equals('bundled') & t.id.isNotIn(keys) & t.archivedAt.isNull()))
          .write(ExercisesCompanion(archivedAt: Value(now), updatedAt: Value(now)));

      await db.batch((b) {
        b.insertAllOnConflictUpdate(db.datasetMeta, [
          DatasetMetaCompanion.insert(key: 'version', value: data['datasetVersion']! as String),
          DatasetMetaCompanion.insert(key: 'source_name', value: source['name']! as String),
          DatasetMetaCompanion.insert(key: 'source_url', value: source['url']! as String),
          DatasetMetaCompanion.insert(key: 'notice', value: source['notice']! as String),
        ]);
      });
    });
  }
}

/// The one column search matches against: name, custom name and aliases, normalized.
String buildSearchText(String name, String? customName, Iterable<String> aliases) {
  final parts = <String>{
    normalizeForSearch(name),
    if (customName != null) normalizeForSearch(customName),
    for (final a in aliases) normalizeForSearch(a),
  }..removeWhere((s) => s.isEmpty);
  return parts.join(' | ');
}
