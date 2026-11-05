import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../domain/note.dart';

/// Which notes a list shows. Records have value equality, so equal filters share a stream.
typedef NotesFilter = ({NoteKind? kind, String? refId});

/// Notes, pinned first and then newest first.
final notesProvider = StreamProvider.family<List<Note>, NotesFilter>(
  (ref, f) => ref.watch(notesRepositoryProvider).watchNotes(kind: f.kind, refId: f.refId),
);

/// The exercise and machine of one workout entry.
typedef LoggingNotesKey = ({String exerciseId, String? equipmentId});

/// Pinned exercise and machine notes to show while logging that pair.
final pinnedNotesForLoggingProvider = StreamProvider.family<List<Note>, LoggingNotesKey>(
  (ref, k) => ref.watch(notesRepositoryProvider).watchPinnedForLogging(k.exerciseId, k.equipmentId),
);

/// Finished workouts that have notes, newest first.
final sessionNotesProvider =
    StreamProvider<List<SessionNote>>((ref) => ref.watch(notesRepositoryProvider).watchSessionNotes());
