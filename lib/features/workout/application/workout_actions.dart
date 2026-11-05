import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/notifications/rest_notifications.dart';
import '../../../core/time/clock.dart';
import '../domain/ledger.dart';
import '../domain/workout.dart';

/// Use cases behind the workout screens. Every call writes to the database immediately (D7);
/// screens re-render from the database streams, never from local copies.
class WorkoutActions {
  WorkoutActions(this._ref);

  final Ref _ref;

  /// Starts a workout, or returns the one already in progress (D12: never two at once).
  Future<String> startOrResume() async {
    final repo = _ref.read(workoutRepositoryProvider);
    try {
      return await repo.startSession();
    } on ActiveSessionExists catch (e) {
      return e.sessionId;
    }
  }

  /// Adds an exercise on the machine used for it last time, else its first linked machine.
  Future<String> addExercise(String sessionId, String exerciseId) async {
    final repo = _ref.read(workoutRepositoryProvider);
    var equipmentId = await repo.lastUsedEquipment(exerciseId);
    if (equipmentId == null) {
      final linked = await _ref.read(equipmentRepositoryProvider).getLinked(exerciseId);
      equipmentId = linked.firstOrNull?.equipment.id;
    }
    return repo.addExercise(sessionId, exerciseId, equipmentId: equipmentId);
  }

  /// Ticks a set, accepting suggested values in the same tap, and starts the rest timer when
  /// that is switched on. In a superset, rest starts after the last exercise of the round.
  Future<void> completeSet({
    required WorkoutSession session,
    required SessionExercise entry,
    required LedgerRow row,
    required RestNotificationText text,
  }) async {
    unawaited(HapticFeedback.mediumImpact());
    await _ref.read(workoutRepositoryProvider).completeSet(row.set.id, patch: row.acceptPatch());
    if (!session.isActive) return;
    final settings = await _ref.read(settingsRepositoryProvider).get();
    if (!settings.restAutoStart) return;
    if (entry.supersetKey != null) {
      final group = session.exercises.where((e) => e.supersetKey == entry.supersetKey).toList();
      if (group.isNotEmpty && group.last.id != entry.id) return;
    }
    await startRest(session.id, await restSecondsFor(entry), entry.exerciseName, text);
  }

  /// Rest for this entry: its own setting, else the exercise's default, else the global default.
  Future<int> restSecondsFor(SessionExercise entry) async {
    if (entry.restSeconds != null) return entry.restSeconds!;
    final exercise = await _ref.read(exerciseRepositoryProvider).getExercise(entry.exerciseId);
    return exercise?.defaultRestSeconds ?? (await _ref.read(settingsRepositoryProvider).get()).restSeconds;
  }

  Future<void> startRest(String sessionId, int seconds, String exerciseName, RestNotificationText text) async {
    final total = Duration(seconds: seconds);
    final endsAt = _ref.read(clockProvider).now().add(total);
    await _ref.read(workoutRepositoryProvider).setRestTimer(sessionId, endsAt: endsAt, total: total);
    await _notify(endsAt, exerciseName, text);
  }

  /// Moves the end of a running rest by [delta] (the −15 / +15 buttons).
  Future<void> adjustRest(WorkoutSession session, Duration delta, RestNotificationText text) async {
    final ends = session.restTimerEndsAt;
    if (ends == null) return;
    final now = _ref.read(clockProvider).now();
    var next = ends.add(delta);
    if (!next.isAfter(now)) return skipRest(session.id);
    final total = (session.restTimerTotal ?? Duration.zero) + delta;
    if (next.difference(now) > const Duration(minutes: 30)) next = now.add(const Duration(minutes: 30));
    await _ref.read(workoutRepositoryProvider).setRestTimer(session.id, endsAt: next, total: total);
    await _notify(next, null, text);
  }

  Future<void> skipRest(String sessionId) async {
    await _ref.read(workoutRepositoryProvider).clearRestTimer(sessionId);
    await _ref.read(restNotificationsProvider).cancel();
  }

  Future<void> _notify(DateTime endsAt, String? exerciseName, RestNotificationText text) async {
    final settings = await _ref.read(settingsRepositoryProvider).get();
    if (!settings.restNotify) return;
    await _ref.read(restNotificationsProvider).show(endsAt: endsAt, exerciseName: exerciseName ?? '', text: text);
  }

  Future<void> finish(String sessionId) async {
    await _ref.read(restNotificationsProvider).cancel();
    await _ref.read(workoutRepositoryProvider).finishSession(sessionId);
  }

  Future<void> discard(String sessionId) async {
    await _ref.read(restNotificationsProvider).cancel();
    await _ref.read(workoutRepositoryProvider).discardActive(sessionId);
  }
}

final workoutActionsProvider = Provider<WorkoutActions>(WorkoutActions.new);
