import '../../../core/units/load.dart';

class Gym {
  const Gym({required this.id, required this.name, this.notes, this.archived = false});

  final String id;
  final String name;
  final String? notes;
  final bool archived;
}

/// A specific machine or implement. History and records are kept per piece of equipment (D4).
class EquipmentItem {
  const EquipmentItem({
    required this.id,
    required this.name,
    required this.equipmentKindId,
    this.brand,
    this.model,
    this.gymId,
    this.loadUnit,
    this.baseLoad,
    this.increment,
    this.notes,
    this.archived = false,
  });

  final String id;
  final String name;
  final String equipmentKindId;
  final String? brand;
  final String? model;
  final String? gymId;

  /// Null means the app's default unit.
  final LoadUnit? loadUnit;

  /// Bar, sled or carriage weight in [loadUnit].
  final double? baseLoad;

  /// Step for the +/− controls. Null means the global default.
  final double? increment;
  final String? notes;
  final bool archived;
}

/// A machine linked to an exercise, with the setup note shown while logging.
class LinkedEquipment {
  const LinkedEquipment({required this.equipment, this.setupNotes});

  final EquipmentItem equipment;
  final String? setupNotes;
}

class EquipmentDraft {
  const EquipmentDraft({
    required this.name,
    required this.equipmentKindId,
    this.brand,
    this.model,
    this.gymId,
    this.loadUnit,
    this.baseLoad,
    this.increment,
    this.notes,
  });

  final String name;
  final String equipmentKindId;
  final String? brand;
  final String? model;
  final String? gymId;
  final LoadUnit? loadUnit;
  final double? baseLoad;
  final double? increment;
  final String? notes;
}

abstract interface class EquipmentRepository {
  Stream<List<Gym>> watchGyms();
  Future<String> createGym(String name, {String? notes});
  Future<void> updateGym(String id, String name, {String? notes});
  Future<void> setGymArchived(String id, {required bool archived});

  Stream<List<EquipmentItem>> watchEquipment({bool includeArchived = false});
  Stream<EquipmentItem?> watchEquipmentItem(String id);
  Future<EquipmentItem?> getEquipment(String id);
  Future<String> createEquipment(EquipmentDraft draft);
  Future<void> updateEquipment(String id, EquipmentDraft draft);
  Future<void> setEquipmentArchived(String id, {required bool archived});

  /// Machines linked to [exerciseId], in the user's order.
  Stream<List<LinkedEquipment>> watchLinked(String exerciseId);
  Future<List<LinkedEquipment>> getLinked(String exerciseId);

  /// Exercise ids linked to [equipmentId].
  Stream<List<String>> watchLinkedExerciseIds(String equipmentId);
  Future<void> link(String exerciseId, String equipmentId, {String? setupNotes});
  Future<void> unlink(String exerciseId, String equipmentId);
  Future<void> setSetupNotes(String exerciseId, String equipmentId, String? notes);
}
