import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../equipment/application/equipment_providers.dart';
import '../../equipment/domain/equipment.dart';
import '../../notes/domain/note.dart';
import '../../notes/presentation/note_widgets.dart';
import '../../organization/presentation/exercise_organization.dart';
import '../../progress/application/progress_providers.dart';
import '../../progress/domain/records.dart';
import '../../workout/application/workout_actions.dart';
import '../../workout/application/workout_providers.dart';
import '../../workout/domain/workout.dart';
import '../../workout/presentation/workout_format.dart';
import '../../../core/time/clock.dart';
import '../application/exercise_providers.dart';
import '../domain/exercise.dart';
import '../domain/tracking_type.dart';
import 'exercise_filters.dart';
import 'exercise_thumb.dart';

/// One exercise: the body it works and what it needs at a glance, last and best as big figures,
/// one button to train it; then machines, notes, tags, variations and how to do it.
class ExerciseDetailScreen extends ConsumerWidget {
  const ExerciseDetailScreen({super.key, required this.exerciseId});

  final String exerciseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final detail = ref.watch(exerciseDetailProvider(exerciseId));
    final back = SwIconButton(icon: SwIcons.arrowLeft, semanticLabel: l.actionBack, onPressed: () => context.pop());
    Widget page(Widget child) => Scaffold(
          body: SwScrollPage(
            title: '',
            leading: back,
            slivers: [SliverToBoxAdapter(child: SwGutter(top: SwSpace.lg, child: child))],
          ),
        );

    return detail.when(
      loading: () => page(Semantics(label: l.loadingLabel, child: const SwSkeleton(width: 220, height: 24))),
      error: (_, _) => page(SwErrorBlock(message: l.genericError)),
      data: (d) => d == null
          ? page(SwCard(child: Text(l.exerciseNotFound, style: context.sw.text.body)))
          : Scaffold(body: _DetailBody(detail: d, back: back)),
    );
  }
}

class _DetailBody extends ConsumerWidget {
  const _DetailBody({required this.detail, required this.back});

  final ExerciseDetail detail;
  final Widget back;

  Exercise get e => detail.exercise;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final taxonomy = ref.watch(exerciseTaxonomyProvider).value;
    final favorite = ref.watch(favoriteIdsProvider).value?.contains(e.id) ?? false;
    final pinned = ref.watch(pinnedIdsProvider).value?.contains(e.id) ?? false;
    final linked = ref.watch(linkedEquipmentProvider(e.id));
    final progress = ref.watch(exerciseProgressProvider(e.id)).value;
    final active = ref.watch(activeSessionProvider).value;
    final org = ref.read(organizationRepositoryProvider);
    final bottom = MediaQuery.paddingOf(context).bottom;

    final primary = {for (final m in detail.muscles.entries) if (m.value == MuscleRole.primary) m.key};
    final secondary = {for (final m in detail.muscles.entries) if (m.value == MuscleRole.secondary) m.key};
    // The 142 dataset entries without muscles still show where they work, from their category.
    final lit = primary.isEmpty ? visibleMuscles(e) : primary;
    String names(Set<String> ids) => [
          for (final (i, id) in ids.indexed)
            if (taxonomy?.muscle(id)?.name case final n?) i == 0 ? n : n.toLowerCase(),
        ].join(', ');

    return Stack(
      children: [
        ColoredBox(
          color: sw.colors.ground,
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(SwSpace.xs, SwSpace.sm, SwSpace.sm, 0),
                    child: Row(
                      children: [
                        back,
                        const Spacer(),
                        _ToggleIcon(
                          icon: SwIcons.star,
                          label: l.exerciseFavorite,
                          on: favorite,
                          onChanged: (on) => org.setFavorite(e.id, favorite: on),
                        ),
                        _ToggleIcon(
                          icon: SwIcons.pin,
                          label: l.exercisePinned,
                          on: pinned,
                          onChanged: (on) => org.setPinned(e.id, pinned: on),
                        ),
                        SwIconButton(
                          icon: SwIcons.ellipsis,
                          semanticLabel: l.actionMore,
                          onPressed: () => _openMenu(context, ref),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SwGutter(
                  top: SwSpace.xs,
                  child: Semantics(header: true, child: Text(e.displayName, style: sw.text.title, maxLines: 3)),
                ),
              ),
              if (e.archived)
                SliverToBoxAdapter(
                  child: SwGutter(
                    top: SwSpace.md,
                    child: SwCard(
                      color: sw.colors.raised,
                      child: Text(l.exerciseArchivedNote, style: sw.text.body.copyWith(color: sw.colors.muted)),
                    ),
                  ),
                ),
              SliverToBoxAdapter(
                child: SwGutter(
                  top: SwSpace.md,
                  child: _Hero(
                    exercise: e,
                    primary: lit,
                    secondary: secondary,
                    primaryNames: lit.isEmpty ? l.exerciseMusclesNone : names(lit),
                    secondaryNames: names(secondary),
                    equipmentName: taxonomy?.equipmentKind(e.equipmentKindId)?.name,
                  ),
                ),
              ),
              if (progress != null && !progress.isEmpty)
                SliverToBoxAdapter(
                  child: SwGutter(
                    top: SwSpace.md,
                    child: _Stats(
                      sessions: progress.sessions,
                      type: progress.trackingType ?? e.trackingType,
                      onTap: () => context.push(Routes.exerciseProgressPath(e.id)),
                    ),
                  ),
                ),

              // Machines
              SliverToBoxAdapter(
                child: SwSectionHeader(
                  title: l.exerciseMachines,
                  actionLabel: l.exerciseLinkMachine,
                  onAction: () => _openLinkSheet(context, ref, linked.value ?? const []),
                ),
              ),
              SliverToBoxAdapter(
                child: SwGutter(
                  child: linked.when(
                    loading: () => const SwSkeleton(width: 160, height: 18),
                    error: (_, _) => SwErrorBlock(message: l.genericError),
                    data: (machines) => machines.isEmpty
                        ? Row(
                            children: [
                              SwButton(
                                label: l.exerciseNewMachine,
                                icon: SwIcons.plus,
                                variant: SwButtonVariant.secondary,
                                size: SwButtonSize.compact,
                                onPressed: () => context.push<String>(Routes.equipmentNew, extra: e.id),
                              ),
                            ],
                          )
                        : SwCard(
                            padding: const EdgeInsets.symmetric(vertical: SwSpace.xs),
                            child: Column(
                              children: [
                                for (var i = 0; i < machines.length; i++) ...[
                                  if (i > 0) const SwDivider(indent: 72),
                                  SwListRow(
                                    title: machines[i].equipment.name,
                                    subtitle: machines[i].setupNotes,
                                    leading: _IconTile(
                                      icon: SwIcons.forEquipmentKind(machines[i].equipment.equipmentKindId),
                                    ),
                                    onTap: () => _openMachineSheet(context, ref, machines[i]),
                                  ),
                                ],
                              ],
                            ),
                          ),
                  ),
                ),
              ),

              SliverToBoxAdapter(
                child: NotesSection(kind: NoteKind.exercise, refId: e.id, emptyMessage: l.noteExerciseEmpty),
              ),
              SliverToBoxAdapter(child: ExerciseTagsSection(exerciseId: e.id)),
              SliverToBoxAdapter(child: ExerciseCollectionsSection(exerciseId: e.id)),

              // Variations
              if (detail.variationOf != null || detail.variations.isNotEmpty) ...[
                SliverToBoxAdapter(child: SwSectionHeader(title: l.exerciseVariations)),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: _VariationCard.height,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: SwSpace.gutter),
                      children: [
                        for (final (v, parent) in [
                          if (detail.variationOf != null) (detail.variationOf!, true),
                          for (final v in detail.variations) (v, false),
                        ])
                          Padding(
                            padding: const EdgeInsets.only(right: SwSpace.sm),
                            child: _VariationCard(
                              exercise: v,
                              label: exerciseThumbLabel(l, taxonomy, v),
                              note: parent ? l.exerciseVariationOf : null,
                              onTap: () => context.push<void>(Routes.exercisePath(v.id)),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],

              if (detail.aliases.isNotEmpty) ...[
                SliverToBoxAdapter(child: SwSectionHeader(title: l.exerciseAliases)),
                SliverToBoxAdapter(
                  child: SwGutter(
                    child: Text(detail.aliases.join(', '), style: sw.text.body.copyWith(color: sw.colors.muted)),
                  ),
                ),
              ],

              if (detail.instructions.isNotEmpty)
                SliverToBoxAdapter(child: SwGutter(top: SwSpace.xxl, child: _Instructions(steps: detail.instructions))),

              if (e.source == ExerciseSource.bundled && detail.licenseCode != null)
                SliverToBoxAdapter(
                  child: SwGutter(
                    top: SwSpace.lg,
                    child: Text(
                      detail.licenseAuthor == null
                          ? l.exerciseAttribution(detail.licenseCode!)
                          : l.exerciseAttributionAuthor(detail.licenseCode!, detail.licenseAuthor!),
                      style: sw.text.caption.copyWith(color: sw.colors.faint),
                    ),
                  ),
                ),
              SliverToBoxAdapter(child: SizedBox(height: SwSize.button + SwSpace.x4 + bottom)),
            ],
          ),
        ),
        // The status bar stays legible over scrolled content.
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: MediaQuery.paddingOf(context).top,
          child: ColoredBox(color: sw.colors.ground),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [sw.colors.ground.withValues(alpha: 0), sw.colors.ground, sw.colors.ground],
                stops: const [0, 0.3, 1],
              ),
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(SwSpace.gutter, SwSpace.xl, SwSpace.gutter, SwSpace.md + bottom),
              child: SwButton(
                label: active == null ? l.startWorkout : l.libraryV2AddToWorkout,
                icon: active == null ? SwIcons.play : SwIcons.plus,
                variant: SwButtonVariant.accent,
                expand: true,
                onPressed: e.archived ? null : () => _train(context, ref, active),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Adds the exercise to the workout in progress, or starts one with it and opens it.
  Future<void> _train(BuildContext context, WidgetRef ref, WorkoutSession? active) async {
    final l = AppLocalizations.of(context);
    final actions = ref.read(workoutActionsProvider);
    if (active != null) {
      await actions.addExercise(active.id, e.id);
      if (!context.mounted) return;
      SwToast.show(
        context,
        message: l.libraryV2AddedToWorkout,
        actionLabel: l.libraryV2OpenWorkout,
        onAction: () => GoRouter.of(context).push(Routes.workout),
      );
      return;
    }
    final id = await actions.startOrResume();
    await actions.addExercise(id, e.id);
    if (context.mounted) await context.push(Routes.workout);
  }

  Future<void> _openMenu(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final action = await showSwSheet<String>(
      context: context,
      builder: (sheet) => Padding(
        padding: EdgeInsets.only(bottom: SwSpace.lg + MediaQuery.paddingOf(sheet).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SwListRow(
              title: l.actionEdit,
              leading: const SwIcon(SwIcons.pencil, size: SwSize.icon),
              onTap: () => Navigator.of(sheet).pop('edit'),
            ),
            SwListRow(
              title: e.archived ? l.actionUnarchive : l.actionArchive,
              leading: SwIcon(e.archived ? SwIcons.archiveRestore : SwIcons.archive, size: SwSize.icon),
              onTap: () => Navigator.of(sheet).pop('archive'),
            ),
            if (e.source == ExerciseSource.custom)
              SwListRow(
                title: l.actionDelete,
                leading: SwIcon(SwIcons.trash2, size: SwSize.icon, color: sheet.sw.colors.negative),
                onTap: () => Navigator.of(sheet).pop('delete'),
              ),
          ],
        ),
      ),
    );
    if (!context.mounted || action == null) return;
    final repo = ref.read(exerciseRepositoryProvider);
    switch (action) {
      case 'edit':
        await context.push<void>(Routes.exerciseEditPath(e.id));
      case 'archive':
        await repo.setArchived(e.id, archived: !e.archived);
        if (context.mounted) SwToast.show(context, message: e.archived ? l.exerciseUnarchivedToast : l.exerciseArchivedToast);
      case 'delete':
        await _delete(context, ref);
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final repo = ref.read(exerciseRepositoryProvider);
    final confirmed = await showSwConfirm(
      context: context,
      title: l.exerciseDeleteTitle,
      message: l.exerciseDeleteMessage,
      confirmLabel: l.actionDelete,
      cancelLabel: l.actionCancel,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    if (await repo.deleteIfUnused(e.id)) {
      if (!context.mounted) return;
      SwToast.show(context, message: l.exerciseDeletedToast);
      context.pop();
      return;
    }
    if (!context.mounted) return;
    final archive = await showSwConfirm(
      context: context,
      title: l.exerciseDeleteBlockedTitle,
      message: l.exerciseDeleteBlockedMessage,
      confirmLabel: l.actionArchive,
      cancelLabel: l.actionCancel,
    );
    if (archive && !e.archived) {
      await repo.setArchived(e.id, archived: true);
      if (context.mounted) SwToast.show(context, message: l.exerciseArchivedToast);
    }
  }

  Future<void> _openLinkSheet(BuildContext context, WidgetRef ref, List<LinkedEquipment> linked) async {
    final l = AppLocalizations.of(context);
    final linkedIds = {for (final m in linked) m.equipment.id};
    final choice = await showSwSheet<String>(
      context: context,
      title: l.exerciseLinkMachine,
      builder: (sheet) => Consumer(
        builder: (sheet, ref, _) {
          final all = ref.watch(equipmentListProvider(false)).value ?? const <EquipmentItem>[];
          final options = [for (final m in all) if (!linkedIds.contains(m.id)) m];
          return SingleChildScrollView(
            padding: EdgeInsets.only(bottom: SwSpace.lg + MediaQuery.paddingOf(sheet).bottom),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (options.isEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(SwSpace.gutter, 0, SwSpace.gutter, SwSpace.md),
                    child: Text(l.exerciseLinkPickerEmpty, style: sheet.sw.text.body.copyWith(color: sheet.sw.colors.muted)),
                  ),
                for (final m in options)
                  SwListRow(
                    title: m.name,
                    padding: const EdgeInsets.symmetric(horizontal: SwSpace.gutter, vertical: SwSpace.sm),
                    leading: _IconTile(icon: SwIcons.forEquipmentKind(m.equipmentKindId)),
                    onTap: () => Navigator.of(sheet).pop(m.id),
                  ),
                SwGutter(
                  top: SwSpace.sm,
                  child: SwButton(
                    label: l.exerciseNewMachine,
                    icon: SwIcons.plus,
                    variant: SwButtonVariant.secondary,
                    expand: true,
                    onPressed: () => Navigator.of(sheet).pop(''),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
    if (choice == null || !context.mounted) return;
    if (choice.isEmpty) {
      await context.push<String>(Routes.equipmentNew, extra: e.id);
    } else {
      await ref.read(equipmentRepositoryProvider).link(e.id, choice);
    }
  }

  Future<void> _openMachineSheet(BuildContext context, WidgetRef ref, LinkedEquipment m) async {
    final l = AppLocalizations.of(context);
    final action = await showSwSheet<_MachineAction>(
      context: context,
      title: m.equipment.name,
      builder: (_) => _MachineSheet(exerciseId: e.id, machine: m),
    );
    if (!context.mounted || action == null) return;
    final repo = ref.read(equipmentRepositoryProvider);
    switch (action) {
      case _MachineAction.open:
        await context.push<String>(Routes.equipmentPath(m.equipment.id));
      case _MachineAction.unlink:
        await repo.unlink(e.id, m.equipment.id);
        if (!context.mounted) return;
        SwToast.show(
          context,
          message: l.exerciseUnlinked,
          actionLabel: l.actionUndo,
          onAction: () => repo.link(e.id, m.equipment.id, setupNotes: m.setupNotes),
        );
    }
  }
}

enum _MachineAction { open, unlink }

/// The figure front and back with the worked muscles lit, the equipment in the corner, and the
/// muscles named under it as a colour key. The rest time sits opposite the equipment when set.
class _Hero extends StatelessWidget {
  const _Hero({
    required this.exercise,
    required this.primary,
    required this.secondary,
    required this.primaryNames,
    required this.secondaryNames,
    required this.equipmentName,
  });

  final Exercise exercise;
  final Set<String> primary;
  final Set<String> secondary;
  final String primaryNames;
  final String secondaryNames;
  final String? equipmentName;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final c = sw.colors;
    final rest = exercise.defaultRestSeconds;
    Widget pill(SwIconData icon, Widget label, String semantics) => Semantics(
          label: semantics,
          container: true,
          child: Container(
            height: 40,
            padding: const EdgeInsets.only(left: SwSpace.xs + 2, right: SwSpace.md),
            decoration: BoxDecoration(color: c.raised, borderRadius: SwRadius.fullAll),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(color: c.surface, shape: BoxShape.circle),
                  alignment: Alignment.center,
                  child: SwIcon(icon, size: 19, color: c.ink),
                ),
                const SizedBox(width: SwSpace.sm),
                label,
              ],
            ),
          ),
        );
    return Container(
      decoration: BoxDecoration(color: c.surface, borderRadius: SwRadius.lgAll),
      padding: const EdgeInsets.all(SwSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (equipmentName != null)
                Flexible(
                  child: pill(
                    SwIcons.forEquipmentKind(exercise.equipmentKindId),
                    Flexible(child: Text(equipmentName!, style: sw.text.label, overflow: TextOverflow.ellipsis)),
                    l.exerciseFormEquipment,
                  ),
                ),
              const Spacer(),
              if (rest != null)
                pill(SwIcons.restTimer, Text(l.exerciseRestValue(rest), style: sw.text.numberS), l.exerciseRest),
            ],
          ),
          SizedBox(
            height: 260,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: SwSpace.sm),
              child: SwBodyMap(
                view: BodyMapView.both,
                primary: primary,
                secondary: secondary,
                semanticLabel: [primaryNames, if (secondaryNames.isNotEmpty) secondaryNames].join('; '),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(SwSpace.xs, 0, SwSpace.xs, SwSpace.xs),
            child: MuscleLegend(primary: primaryNames, secondary: secondaryNames),
          ),
        ],
      ),
    );
  }
}

/// A variation as a card in a sideways list: its picture over its name.
class _VariationCard extends StatelessWidget {
  const _VariationCard({required this.exercise, required this.label, required this.onTap, this.note});

  static const double height = 184;

  final Exercise exercise;
  final String label;
  final String? note;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    return SwPressable(
      onTap: onTap,
      borderRadius: SwRadius.lgAll,
      child: Container(
        width: 120,
        padding: const EdgeInsets.all(SwSpace.sm),
        decoration: BoxDecoration(color: sw.colors.surface, borderRadius: SwRadius.lgAll),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExerciseThumb(exercise: exercise, size: 104, semanticLabel: label),
            const SizedBox(height: SwSpace.sm),
            if (note != null)
              Text(note!, style: sw.text.caption.copyWith(color: sw.colors.accent), maxLines: 1),
            Text(
              exercise.displayName,
              style: sw.text.label,
              maxLines: note == null ? 3 : 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

/// Last time's top set and the best ever, as big figures. Opens the exercise's progress.
class _Stats extends ConsumerWidget {
  const _Stats({required this.sessions, required this.type, required this.onTap});

  /// Oldest first.
  final List<ScopeSession> sessions;
  final TrackingType type;
  final VoidCallback onTap;

  /// Heavier first, then more reps, longer, further. Level loads rank below any mass.
  static int _compare(WorkoutSet a, WorkoutSet b) {
    double load(WorkoutSet s) => s.load == null ? -1 : (s.load!.kg ?? s.load!.value - 100000);
    for (final c in [
      load(a).compareTo(load(b)),
      (a.reps ?? 0).compareTo(b.reps ?? 0),
      (a.duration?.inSeconds ?? 0).compareTo(b.duration?.inSeconds ?? 0),
      (a.distanceM ?? 0).compareTo(b.distanceM ?? 0),
    ]) {
      if (c != 0) return c;
    }
    return 0;
  }

  static WorkoutSet? _top(Iterable<WorkoutSet> sets) =>
      sets.isEmpty ? null : sets.reduce((a, b) => _compare(b, a) > 0 ? b : a);

  String _format(WorkoutSet s, AppLocalizations l) {
    final text = formatSetNotation(s, type, l);
    return !type.usesLoad && type.usesReps ? '$text ${l.metricReps.toLowerCase()}' : text;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final last = _top(sessions.last.workSets);
    final best = _top(sessions.expand((s) => s.workSets));
    final now = ref.watch(clockProvider).now();
    Widget figure(String label, WorkoutSet? s, {bool accent = false}) => Expanded(
          child: MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: sw.text.label.copyWith(color: sw.colors.muted)),
                const SizedBox(height: SwSpace.xxs),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    s == null ? '–' : _format(s, l),
                    style: sw.text.numberL.copyWith(color: accent ? sw.colors.accent : sw.colors.ink),
                  ),
                ),
              ],
            ),
          ),
        );
    return SwCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(SwSpace.lg, SwSpace.md, SwSpace.md, SwSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              figure(l.libraryV2Last, last),
              const SizedBox(width: SwSpace.md),
              figure(l.libraryV2Best, best, accent: true),
            ],
          ),
          const SizedBox(height: SwSpace.sm),
          Row(
            children: [
              SwIcon(SwIcons.chartLine, size: SwSize.iconSmall, color: sw.colors.accent),
              const SizedBox(width: SwSpace.sm),
              Expanded(
                child: Text(
                  l.exerciseProgressSummary(
                    l.progressWorkoutsCount({for (final s in sessions) s.sessionId}.length),
                    formatShortDate(sessions.last.localStart, now, l),
                  ),
                  style: sw.text.caption.copyWith(color: sw.colors.muted),
                ),
              ),
              SwIcon(SwIcons.chevronRight, size: SwSize.icon, color: sw.colors.faint),
            ],
          ),
        ],
      ),
    );
  }
}

/// "How to do it", folded to one row until opened.
class _Instructions extends StatefulWidget {
  const _Instructions({required this.steps});

  final List<String> steps;

  @override
  State<_Instructions> createState() => _InstructionsState();
}

class _InstructionsState extends State<_Instructions> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    return SwCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwPressable(
            onTap: () => setState(() => _open = !_open),
            borderRadius: SwRadius.lgAll,
            semanticLabel: l.exerciseInstructions,
            selected: _open,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(SwSpace.lg, SwSpace.md, SwSpace.md, SwSpace.md),
              child: Row(
                children: [
                  SwIcon(SwIcons.info, size: SwSize.icon, color: sw.colors.muted),
                  const SizedBox(width: SwSpace.md),
                  Expanded(child: Text(l.exerciseInstructions, style: sw.text.subheading)),
                  Text(l.libraryV2Steps(widget.steps.length), style: sw.text.caption.copyWith(color: sw.colors.muted)),
                  const SizedBox(width: SwSpace.sm),
                  AnimatedRotation(
                    turns: _open ? 0.5 : 0,
                    duration: SwMotion.duration(context, SwMotion.base),
                    child: SwIcon(SwIcons.chevronDown, size: SwSize.icon, color: sw.colors.faint),
                  ),
                ],
              ),
            ),
          ),
          if (_open)
            Padding(
              padding: const EdgeInsets.fromLTRB(SwSpace.lg, 0, SwSpace.lg, SwSpace.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < widget.steps.length; i++)
                    Padding(
                      padding: EdgeInsets.only(top: i == 0 ? 0 : SwSpace.md),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 28,
                            child: Text('${i + 1}', style: sw.text.numberM.copyWith(color: sw.colors.accent)),
                          ),
                          Expanded(child: Text(widget.steps[i], style: sw.text.body)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// A top-bar toggle drawn as an icon: lit with the accent when on.
class _ToggleIcon extends StatelessWidget {
  const _ToggleIcon({required this.icon, required this.label, required this.on, required this.onChanged});

  final SwIconData icon;
  final String label;
  final bool on;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.sw.colors;
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: SwPressable(
        onTap: () => onChanged(!on),
        haptic: SwHaptic.selection,
        borderRadius: SwRadius.fullAll,
        semanticLabel: label,
        selected: on,
        pressedScale: 0.9,
        child: SizedBox.square(
          dimension: SwSize.touch,
          child: Center(
            child: AnimatedContainer(
              duration: SwMotion.duration(context, SwMotion.fast),
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: on ? c.accentSoft : null, shape: BoxShape.circle),
              alignment: Alignment.center,
              child: SwIcon(icon, size: SwSize.icon, color: on ? c.accent : c.ink, strokeWidth: on ? 2 : null),
            ),
          ),
        ),
      ),
    );
  }
}

/// An icon on a raised rounded square, leading a row.
class _IconTile extends StatelessWidget {
  const _IconTile({required this.icon});

  final SwIconData icon;

  @override
  Widget build(BuildContext context) {
    final c = context.sw.colors;
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(color: c.raised, borderRadius: SwRadius.mdAll),
      alignment: Alignment.center,
      child: SwIcon(icon, size: SwSize.icon, color: c.ink),
    );
  }
}

/// Edit a linked machine's setup note here; opening or unlinking is returned to the caller, which
/// still has a live context for navigation and the undo toast.
class _MachineSheet extends ConsumerStatefulWidget {
  const _MachineSheet({required this.exerciseId, required this.machine});

  final String exerciseId;
  final LinkedEquipment machine;

  @override
  ConsumerState<_MachineSheet> createState() => _MachineSheetState();
}

class _MachineSheetState extends ConsumerState<_MachineSheet> {
  late final _note = TextEditingController(text: widget.machine.setupNotes ?? '');

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final repo = ref.read(equipmentRepositoryProvider);
    final id = widget.machine.equipment.id;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(SwSpace.gutter, 0, SwSpace.gutter, SwSpace.lg + MediaQuery.paddingOf(context).bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwTextField(
            label: l.exerciseSetupNote,
            controller: _note,
            hint: l.exerciseSetupNoteHint,
            maxLines: 3,
          ),
          const SizedBox(height: SwSpace.lg),
          SwButton(
            label: l.actionSave,
            expand: true,
            onPressed: () async {
              await repo.setSetupNotes(widget.exerciseId, id, _note.text);
              if (context.mounted) Navigator.of(context).pop();
            },
          ),
          const SizedBox(height: SwSpace.sm),
          Row(
            children: [
              Expanded(
                child: SwButton(
                  label: l.exerciseOpenMachine,
                  icon: SwIcons.chevronRight,
                  variant: SwButtonVariant.secondary,
                  onPressed: () => Navigator.of(context).pop(_MachineAction.open),
                ),
              ),
              const SizedBox(width: SwSpace.sm),
              Expanded(
                child: SwButton(
                  label: l.exerciseUnlink,
                  icon: SwIcons.unlink,
                  variant: SwButtonVariant.ghost,
                  onPressed: () => Navigator.of(context).pop(_MachineAction.unlink),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
