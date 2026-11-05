import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/workout_providers.dart';
import '../domain/workout.dart';
import 'entry_thumb.dart';
import 'workout_sheets.dart';

/// What the exercise list asked for.
sealed class ExerciseListResult {
  const ExerciseListResult();
}

class GoToExercise extends ExerciseListResult {
  const GoToExercise(this.index);

  final int index;
}

class AddExerciseRequest extends ExerciseListResult {
  const AddExerciseRequest();
}

/// The workout's exercises at a glance: thumbnail, name and sets done, with drag to reorder, the
/// exercise menu (superset, remove…) and Add exercise. Tapping a row jumps to it.
Future<ExerciseListResult?> showExerciseListSheet(BuildContext context, String sessionId, int current) {
  final l = AppLocalizations.of(context);
  return showSwSheet<ExerciseListResult>(
    context: context,
    title: l.workoutV2Exercises,
    builder: (_) => _ExerciseList(sessionId: sessionId, current: current),
  );
}

class _ExerciseList extends ConsumerStatefulWidget {
  const _ExerciseList({required this.sessionId, required this.current});

  final String sessionId;
  final int current;

  @override
  ConsumerState<_ExerciseList> createState() => _ExerciseListState();
}

class _ExerciseListState extends ConsumerState<_ExerciseList> {
  /// The order after a drag, shown until the database's order matches it.
  List<String>? _order;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final session = ref.watch(sessionProvider(widget.sessionId)).value;
    if (session == null) return const SizedBox(height: 160);
    final byId = {for (final e in session.exercises) e.id: e};
    final ids = [for (final e in session.exercises) e.id];
    if (_order != null && (const ListEquality<String>().equals(_order, ids) || _order!.length != ids.length)) {
      _order = null;
    }
    final order = _order ?? ids;
    final currentId = widget.current < ids.length ? ids[widget.current] : null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: ReorderableListView.builder(
            shrinkWrap: true,
            buildDefaultDragHandles: false,
            padding: const EdgeInsets.symmetric(horizontal: SwSpace.sm),
            itemCount: order.length,
            proxyDecorator: (child, _, _) => Material(color: const Color(0x00000000), child: child),
            onReorderItem: (from, to) {
              if (to == from) return;
              final next = [...order];
              final id = next.removeAt(from);
              next.insert(to, id);
              setState(() => _order = next);
              ref.read(workoutRepositoryProvider).moveExercise(id, to);
            },
            itemBuilder: (context, i) {
              final e = byId[order[i]]!;
              final prevKey = i > 0 ? byId[order[i - 1]]!.supersetKey : null;
              final nextKey = i < order.length - 1 ? byId[order[i + 1]]!.supersetKey : null;
              return _Row(
                key: ValueKey(e.id),
                session: session,
                entry: e,
                index: i,
                current: e.id == currentId,
                linkedAbove: e.supersetKey != null && e.supersetKey == prevKey,
                linkedBelow: e.supersetKey != null && e.supersetKey == nextKey,
              );
            },
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            SwSpace.gutter,
            SwSpace.md,
            SwSpace.gutter,
            SwSpace.lg + MediaQuery.paddingOf(context).bottom,
          ),
          child: SwButton(
            label: l.workoutAddExercise,
            icon: SwIcons.plus,
            variant: SwButtonVariant.secondary,
            expand: true,
            onPressed: () => Navigator.of(context).pop(const AddExerciseRequest()),
          ),
        ),
      ],
    );
  }
}

class _Row extends ConsumerWidget {
  const _Row({
    super.key,
    required this.session,
    required this.entry,
    required this.index,
    required this.current,
    required this.linkedAbove,
    required this.linkedBelow,
  });

  final WorkoutSession session;
  final SessionExercise entry;
  final int index;
  final bool current;
  final bool linkedAbove;
  final bool linkedBelow;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final c = sw.colors;
    final done = entry.completedSets;
    final total = entry.sets.length;
    final finished = total > 0 && done == total;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: SwSpace.xxs),
      child: Row(
        children: [
          // A rail joins the exercises of a superset.
          SizedBox(
            width: 10,
            height: 72,
            child: entry.supersetKey == null
                ? null
                : Center(
                    child: Container(
                      width: 3,
                      margin: EdgeInsets.only(top: linkedAbove ? 0 : 16, bottom: linkedBelow ? 0 : 16),
                      decoration: BoxDecoration(color: c.accent, borderRadius: SwRadius.fullAll),
                    ),
                  ),
          ),
          Expanded(
            child: SwPressable(
              onTap: () => Navigator.of(context).pop(GoToExercise(index)),
              borderRadius: SwRadius.lgAll,
              semanticLabel: '${entry.exerciseName}. ${l.workoutV2SetsDone(done, total)}',
              selected: current,
              child: Container(
                padding: const EdgeInsets.all(SwSpace.sm),
                decoration: BoxDecoration(color: current ? c.raised : null, borderRadius: SwRadius.lgAll),
                child: Row(
                  children: [
                    EntryThumb(exerciseId: entry.exerciseId, size: 52),
                    const SizedBox(width: SwSpace.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.exerciseName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: sw.text.bodyStrong,
                          ),
                          if (entry.equipmentName != null)
                            Text(
                              entry.equipmentName!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: sw.text.caption.copyWith(color: c.muted),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: SwSpace.sm),
                    if (finished)
                      SwIcon(SwIcons.check, size: 18, color: c.accent, strokeWidth: 2.2)
                    else
                      const SizedBox(width: 18),
                    const SizedBox(width: SwSpace.xs),
                    Text.rich(
                      TextSpan(children: [
                        TextSpan(text: '$done', style: sw.text.numberM.copyWith(color: done > 0 ? c.accent : c.ink)),
                        TextSpan(text: '/$total', style: sw.text.numberM.copyWith(color: c.faint)),
                      ]),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SwIconButton(
            icon: SwIcons.ellipsisVertical,
            semanticLabel: l.exerciseOptions,
            onPressed: () => showExerciseMenu(context, ref, session, entry, index, null),
          ),
          ReorderableDragStartListener(
            index: index,
            child: Semantics(
              label: l.workoutV2Reorder,
              child: SizedBox.square(
                dimension: SwSize.touch,
                child: Center(child: SwIcon(SwIcons.arrowUpDown, size: 20, color: c.faint)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
