import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/router.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../exercises/application/exercise_providers.dart';
import '../../workout/presentation/workout_format.dart';
import '../application/notes_providers.dart';
import '../domain/note.dart';
import 'note_widgets.dart';

enum _Filter { all, general, exercises, machines, workouts }

/// Every note in one place. Workout notes live on their workouts and are listed only under
/// their own filter (D18).
class NotebookScreen extends ConsumerStatefulWidget {
  const NotebookScreen({super.key});

  @override
  ConsumerState<NotebookScreen> createState() => _NotebookScreenState();
}

class _NotebookScreenState extends ConsumerState<NotebookScreen> {
  _Filter _filter = _Filter.all;

  String _label(AppLocalizations l, _Filter f) => switch (f) {
        _Filter.all => l.noteFilterAll,
        _Filter.general => l.noteFilterGeneral,
        _Filter.exercises => l.noteFilterExercises,
        _Filter.machines => l.noteFilterMachines,
        _Filter.workouts => l.noteFilterWorkouts,
      };

  NoteKind? get _kind => switch (_filter) {
        _Filter.general => NoteKind.general,
        _Filter.exercises => NoteKind.exercise,
        _Filter.machines => NoteKind.equipment,
        _Filter.all || _Filter.workouts => null,
      };

  void _newNote() => showNoteSheet(context, ref);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      body: SwScrollPage(
        title: l.noteNotebook,
        leading: SwIconButton(icon: LucideIcons.arrowLeft, semanticLabel: l.actionBack, onPressed: () => context.pop()),
        actions: [
          SwIconButton(icon: LucideIcons.plus, semanticLabel: l.noteNew, onPressed: _newNote),
          const SizedBox(width: SwSpace.xs),
        ],
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: SwSpace.sm, bottom: SwSpace.xs),
              child: SizedBox(
                height: SwSize.touch,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: SwSpace.gutter),
                  children: [
                    for (final f in _Filter.values)
                      Padding(
                        padding: const EdgeInsets.only(right: SwSpace.sm),
                        child: SwChip(
                          label: _label(l, f),
                          selected: _filter == f,
                          onChanged: (_) => setState(() => _filter = f),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (_filter == _Filter.workouts) ..._workoutSlivers(l) else ..._noteSlivers(l),
        ],
      ),
    );
  }

  List<Widget> _noteSlivers(AppLocalizations l) {
    final notes = ref.watch(notesProvider((kind: _kind, refId: null)));
    final now = ref.watch(clockProvider).now();
    return notes.when(
      loading: () => [_loading(l)],
      error: (_, _) => [SliverToBoxAdapter(child: SwGutter(child: SwErrorBlock(message: l.genericError)))],
      data: (list) {
        if (list.isEmpty) {
          return [
            switch (_filter) {
              _Filter.exercises => _empty(l.noteExercisesEmpty, l.noteOpenLibrary, () => context.go(Routes.library)),
              _Filter.machines => _empty(l.noteMachinesEmpty, l.noteOpenLibrary, () => context.go(Routes.library)),
              _ => _empty(l.noteEmptyMessage, l.noteNew, _newNote, icon: LucideIcons.plus),
            },
          ];
        }
        return [
          _CardSliver(
            child: SliverList.separated(
              itemCount: list.length,
              separatorBuilder: (_, _) => const SwDivider(),
              itemBuilder: (context, i) => NoteRow(
                body: list[i].body,
                meta: noteMeta(list[i], now, l),
                pinned: list[i].pinned,
                onTap: () => showNoteSheet(context, ref, note: list[i]),
              ),
            ),
          ),
        ];
      },
    );
  }

  List<Widget> _workoutSlivers(AppLocalizations l) {
    final sessions = ref.watch(sessionNotesProvider);
    final taxonomy = ref.watch(exerciseTaxonomyProvider).value;
    final now = ref.watch(clockProvider).now();
    return sessions.when(
      loading: () => [_loading(l)],
      error: (_, _) => [SliverToBoxAdapter(child: SwGutter(child: SwErrorBlock(message: l.genericError)))],
      data: (list) => list.isEmpty
          ? [_empty(l.noteWorkoutsEmpty, l.noteOpenHistory, () => context.go(Routes.history))]
          : [
              _CardSliver(
                child: SliverList.separated(
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SwDivider(),
                  itemBuilder: (context, i) {
                    final s = list[i];
                    return NoteRow(
                      title: sessionTitle(s.title, s.categoryIds, taxonomy, l),
                      body: s.notes,
                      meta: formatShortDate(sessionLocalStart(s.startedAt, s.utcOffsetMinutes), now, l),
                      onTap: () => context.push<void>(Routes.sessionPath(s.sessionId)),
                    );
                  },
                ),
              ),
            ],
    );
  }

  Widget _loading(AppLocalizations l) => SliverToBoxAdapter(
        child: SwGutter(
            child: Semantics(label: l.loadingLabel, child: const SwSkeleton(width: double.infinity, height: 72))),
      );

  Widget _empty(String message, String action, VoidCallback onAction, {IconData? icon}) => SliverToBoxAdapter(
        child: SwGutter(
          child: SwCard(
            padding: EdgeInsets.zero,
            child: SwEmptyState(
              title: AppLocalizations.of(context).noteEmptyTitle,
              message: message,
              actionLabel: action,
              actionIcon: icon,
              onAction: onAction,
            ),
          ),
        ),
      );
}

/// A run of rows on one surface, inset to the gutter, built lazily.
class _CardSliver extends StatelessWidget {
  const _CardSliver({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: SwSpace.gutter),
        sliver: DecoratedSliver(
          decoration: BoxDecoration(color: context.sw.colors.surface, borderRadius: SwRadius.lgAll),
          sliver: SliverPadding(padding: const EdgeInsets.symmetric(vertical: SwSpace.xs), sliver: child),
        ),
      );
}
