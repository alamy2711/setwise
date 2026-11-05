import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/time/clock.dart';
import '../../../core/units/load.dart';
import '../../../core/utils/ids.dart';
import '../../../core/utils/sort_key.dart';
import '../domain/equipment.dart';

EquipmentItem equipmentFromRow(EquipmentRow r) => EquipmentItem(
      id: r.id,
      name: r.name,
      equipmentKindId: r.equipmentKindId,
      brand: r.brand,
      model: r.model,
      gymId: r.gymId,
      loadUnit: r.loadUnit == null ? null : LoadUnit.fromDb(r.loadUnit!),
      baseLoad: r.baseLoad,
      increment: r.increment,
      notes: r.notes,
      archived: r.archivedAt != null,
    );

class DriftEquipmentRepository implements EquipmentRepository {
  DriftEquipmentRepository(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  String? _clean(String? s) => s == null || s.trim().isEmpty ? null : s.trim();

  @override
  Stream<List<Gym>> watchGyms() => (_db.select(_db.gyms)
        ..where((t) => t.archivedAt.isNull())
        ..orderBy([(t) => OrderingTerm(expression: t.name)]))
      .watch()
      .map((rows) => [for (final r in rows) Gym(id: r.id, name: r.name, notes: r.notes)]);

  @override
  Future<String> createGym(String name, {String? notes}) async {
    final id = newId();
    final now = _clock.now().ms;
    await _db.into(_db.gyms).insert(GymsCompanion.insert(
          id: id,
          name: name.trim(),
          notes: Value(_clean(notes)),
          createdAt: now,
          updatedAt: now,
        ));
    return id;
  }

  @override
  Future<void> updateGym(String id, String name, {String? notes}) =>
      (_db.update(_db.gyms)..where((t) => t.id.equals(id))).write(GymsCompanion(
        name: Value(name.trim()),
        notes: Value(_clean(notes)),
        updatedAt: Value(_clock.now().ms),
      ));

  @override
  Future<void> setGymArchived(String id, {required bool archived}) {
    final now = _clock.now().ms;
    return (_db.update(_db.gyms)..where((t) => t.id.equals(id)))
        .write(GymsCompanion(archivedAt: Value(archived ? now : null), updatedAt: Value(now)));
  }

  @override
  Stream<List<EquipmentItem>> watchEquipment({bool includeArchived = false}) {
    final q = _db.select(_db.equipment)..orderBy([(t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc)]);
    if (!includeArchived) q.where((t) => t.archivedAt.isNull());
    return q.watch().map((rows) => rows.map(equipmentFromRow).toList());
  }

  @override
  Stream<EquipmentItem?> watchEquipmentItem(String id) =>
      (_db.select(_db.equipment)..where((t) => t.id.equals(id))).watchSingleOrNull().map((r) => r == null ? null : equipmentFromRow(r));

  @override
  Future<EquipmentItem?> getEquipment(String id) async {
    final r = await (_db.select(_db.equipment)..where((t) => t.id.equals(id))).getSingleOrNull();
    return r == null ? null : equipmentFromRow(r);
  }

  EquipmentCompanion _fields(EquipmentDraft d, int now) => EquipmentCompanion(
        name: Value(d.name.trim()),
        equipmentKindId: Value(d.equipmentKindId),
        brand: Value(_clean(d.brand)),
        model: Value(_clean(d.model)),
        gymId: Value(d.gymId),
        loadUnit: Value(d.loadUnit?.dbValue),
        baseLoad: Value(d.baseLoad),
        increment: Value(d.increment),
        notes: Value(_clean(d.notes)),
        updatedAt: Value(now),
      );

  @override
  Future<String> createEquipment(EquipmentDraft draft) async {
    final id = newId();
    final now = _clock.now().ms;
    await _db.into(_db.equipment).insert(_fields(draft, now).copyWith(id: Value(id), createdAt: Value(now)));
    return id;
  }

  @override
  Future<void> updateEquipment(String id, EquipmentDraft draft) =>
      (_db.update(_db.equipment)..where((t) => t.id.equals(id))).write(_fields(draft, _clock.now().ms));

  @override
  Future<void> setEquipmentArchived(String id, {required bool archived}) {
    final now = _clock.now().ms;
    return (_db.update(_db.equipment)..where((t) => t.id.equals(id)))
        .write(EquipmentCompanion(archivedAt: Value(archived ? now : null), updatedAt: Value(now)));
  }

  @override
  Stream<List<LinkedEquipment>> watchLinked(String exerciseId) => _linkedQuery(exerciseId).watch().map(_mapLinked);

  @override
  Future<List<LinkedEquipment>> getLinked(String exerciseId) async => _mapLinked(await _linkedQuery(exerciseId).get());

  List<LinkedEquipment> _mapLinked(List<TypedResult> rows) => [
        for (final r in rows)
          LinkedEquipment(
            equipment: equipmentFromRow(r.readTable(_db.equipment)),
            setupNotes: r.readTable(_db.exerciseEquipment).setupNotes,
          ),
      ];

  JoinedSelectStatement<HasResultSet, dynamic> _linkedQuery(String exerciseId) {
    final q = _db.select(_db.exerciseEquipment).join([
      innerJoin(_db.equipment, _db.equipment.id.equalsExp(_db.exerciseEquipment.equipmentId)),
    ])
      ..where(_db.exerciseEquipment.exerciseId.equals(exerciseId) & _db.equipment.archivedAt.isNull())
      ..orderBy([OrderingTerm(expression: _db.exerciseEquipment.sortKey)]);
    return q;
  }

  @override
  Stream<List<String>> watchLinkedExerciseIds(String equipmentId) =>
      (_db.select(_db.exerciseEquipment)..where((t) => t.equipmentId.equals(equipmentId)))
          .watch()
          .map((rows) => [for (final r in rows) r.exerciseId]);

  @override
  Future<void> link(String exerciseId, String equipmentId, {String? setupNotes}) => _db.transaction(() async {
        final last = await (_db.select(_db.exerciseEquipment)
              ..where((t) => t.exerciseId.equals(exerciseId))
              ..orderBy([(t) => OrderingTerm(expression: t.sortKey, mode: OrderingMode.desc)])
              ..limit(1))
            .getSingleOrNull();
        await _db.into(_db.exerciseEquipment).insert(
              ExerciseEquipmentCompanion.insert(
                exerciseId: exerciseId,
                equipmentId: equipmentId,
                setupNotes: Value(_clean(setupNotes)),
                sortKey: SortKey.after(last?.sortKey),
              ),
              mode: InsertMode.insertOrIgnore,
            );
      });

  @override
  Future<void> unlink(String exerciseId, String equipmentId) => (_db.delete(_db.exerciseEquipment)
        ..where((t) => t.exerciseId.equals(exerciseId) & t.equipmentId.equals(equipmentId)))
      .go();

  @override
  Future<void> setSetupNotes(String exerciseId, String equipmentId, String? notes) => (_db.update(_db.exerciseEquipment)
        ..where((t) => t.exerciseId.equals(exerciseId) & t.equipmentId.equals(equipmentId)))
      .write(ExerciseEquipmentCompanion(setupNotes: Value(_clean(notes))));
}
