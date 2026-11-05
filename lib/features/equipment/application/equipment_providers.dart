import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../domain/equipment.dart';

/// Equipment, alphabetically. The family key says whether archived items are included.
final equipmentListProvider = StreamProvider.family<List<EquipmentItem>, bool>(
  (ref, includeArchived) => ref.watch(equipmentRepositoryProvider).watchEquipment(includeArchived: includeArchived),
);

final equipmentItemProvider = StreamProvider.family<EquipmentItem?, String>(
  (ref, id) => ref.watch(equipmentRepositoryProvider).watchEquipmentItem(id),
);

final gymsProvider = StreamProvider<List<Gym>>((ref) => ref.watch(equipmentRepositoryProvider).watchGyms());

/// Machines linked to an exercise, in the user's order, with their setup notes.
final linkedEquipmentProvider = StreamProvider.family<List<LinkedEquipment>, String>(
  (ref, exerciseId) => ref.watch(equipmentRepositoryProvider).watchLinked(exerciseId),
);

/// Exercise ids linked to a piece of equipment.
final linkedExerciseIdsProvider = StreamProvider.family<List<String>, String>(
  (ref, equipmentId) => ref.watch(equipmentRepositoryProvider).watchLinkedExerciseIds(equipmentId),
);
