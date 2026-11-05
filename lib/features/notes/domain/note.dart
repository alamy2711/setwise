/// What a note is about (D18).
enum NoteKind {
  general('general'),
  exercise('exercise'),
  equipment('equipment');

  const NoteKind(this.dbValue);

  final String dbValue;

  static NoteKind fromDb(String v) => values.firstWhere((k) => k.dbValue == v);
}

class Note {
  const Note({
    required this.id,
    required this.kind,
    required this.body,
    required this.pinned,
    required this.createdAt,
    required this.updatedAt,
    this.refId,
    this.refName,
  });

  final String id;
  final NoteKind kind;

  /// The exercise or equipment id. Null for general notes.
  final String? refId;

  /// The exercise's or machine's current name, for lists. Null for general notes, or when the
  /// referenced row no longer exists.
  final String? refName;
  final String body;

  /// Pinned notes come first, and pinned exercise and machine notes show while logging.
  final bool pinned;
  final DateTime createdAt;
  final DateTime updatedAt;
}

/// A finished workout's notes, as the notebook lists them. Workout notes stay on the workout row;
/// the notebook only reads them.
class SessionNote {
  const SessionNote({
    required this.sessionId,
    required this.startedAt,
    required this.utcOffsetMinutes,
    required this.notes,
    required this.categoryIds,
    this.title,
  });

  final String sessionId;
  final String? title;
  final DateTime startedAt;
  final int utcOffsetMinutes;
  final String notes;

  /// For titling untitled workouts the way History does.
  final List<String> categoryIds;
}

abstract interface class NotesRepository {
  /// Notes, pinned first and then newest first. [kind] and [refId] narrow the list.
  Stream<List<Note>> watchNotes({NoteKind? kind, String? refId});

  /// Pinned notes to show while logging [exerciseId] on [equipmentId].
  Stream<List<Note>> watchPinnedForLogging(String exerciseId, String? equipmentId);

  /// Finished, non-deleted workouts that have notes, newest first.
  Stream<List<SessionNote>> watchSessionNotes();

  Future<String> addNote(NoteKind kind, {String? refId, required String body, bool pinned = false});
  Future<void> updateNote(String id, {String? body, bool? pinned});

  /// Deletes and returns the note, so the caller can offer Undo with [restoreNote].
  Future<Note> deleteNote(String id);
  Future<void> restoreNote(Note note);
}
