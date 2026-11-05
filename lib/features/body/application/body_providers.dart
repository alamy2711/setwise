import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/time/clock.dart';
import '../../settings/domain/settings.dart';
import '../data/image_picker_photo_picker.dart';
import '../data/photo_store.dart';
import '../domain/body.dart';
import '../domain/photo_picker.dart';

/// How measurements are shown: mass in the default load unit, length in the length setting.
final measurementUnitsProvider = Provider<MeasurementUnits>(
  (ref) => (ref.watch(settingsProvider).value ?? const Settings()).measurementUnits,
);

/// Every visible type with its latest two readings, in the user's order.
final measurementSummariesProvider =
    StreamProvider<List<MeasurementSummary>>((ref) => ref.watch(bodyRepositoryProvider).watchSummaries());

/// Types in order. `true` includes archived ones (the types screen).
final measurementTypesProvider = StreamProvider.autoDispose.family<List<MeasurementType>, bool>(
  (ref, includeArchived) => ref.watch(bodyRepositoryProvider).watchTypes(includeArchived: includeArchived),
);

/// One type's readings, oldest first.
final measurementsProvider = StreamProvider.autoDispose.family<List<BodyMeasurement>, String>(
  (ref, typeId) => ref.watch(bodyRepositoryProvider).watchMeasurements(typeId),
);

/// Progress photos, newest first.
final progressPhotosProvider =
    StreamProvider<List<ProgressPhoto>>((ref) => ref.watch(bodyRepositoryProvider).watchPhotos());

/// The camera and gallery. Tests override it with a picker that returns a file of their own.
final photoPickerProvider = Provider<PhotoPicker>((ref) => ImagePickerPhotoPicker());

final photoActionsProvider = Provider<PhotoActions>(
  (ref) => PhotoActions(
    picker: ref.watch(photoPickerProvider),
    store: ref.watch(photoStoreProvider),
    repository: ref.watch(bodyRepositoryProvider),
    clock: ref.watch(clockProvider),
  ),
);

/// Adding and deleting progress photos keeps the row and the file together (D17).
class PhotoActions {
  PhotoActions({required this.picker, required this.store, required this.repository, required this.clock});

  final PhotoPicker picker;

  /// Null where the app has no photo folder (tests that don't use photos).
  final PhotoStore? store;
  final BodyRepository repository;
  final Clock clock;

  bool get available => store != null;

  /// Picks an image, copies it into the photo folder and adds its row, taken now. Returns the new
  /// photo's id, or null when the user cancelled. If the row can't be written, the copied file
  /// is removed again so no orphan is left behind.
  Future<String?> add(PhotoSource source) async {
    final store = this.store;
    if (store == null) throw StateError('No photo store');
    final path = await picker.pick(source);
    if (path == null) return null;
    final fileName = await store.importFile(path);
    try {
      return await repository.addPhoto(fileName: fileName, takenAt: clock.now());
    } catch (_) {
      await store.delete(fileName);
      rethrow;
    }
  }

  /// Removes the row first, then the file: a crash in between leaves an orphaned file (which data
  /// health reports), never a row pointing at nothing.
  Future<void> delete(String id) async {
    final photo = await repository.deletePhoto(id);
    await store?.delete(photo.fileName);
  }
}
