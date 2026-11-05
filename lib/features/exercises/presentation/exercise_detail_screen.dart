import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/l10n/labels.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../equipment/application/equipment_providers.dart';
import '../../equipment/domain/equipment.dart';
import '../../notes/domain/note.dart';
import '../../notes/presentation/note_widgets.dart';
import '../../organization/presentation/exercise_organization.dart';
import '../../progress/application/progress_providers.dart';
import '../../workout/presentation/workout_format.dart';
import '../../../core/time/clock.dart';
import '../application/exercise_providers.dart';
import '../domain/exercise.dart';
import 'exercise_row.dart';

/// One exercise: what it trains, the machines you do it on, variations and how to do it.
class ExerciseDetailScreen extends ConsumerWidget {
  const ExerciseDetailScreen({super.key, required this.exerciseId});

  final String exerciseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final detail = ref.watch(exerciseDetailProvider(exerciseId));
    final back = SwIconButton(icon: LucideIcons.arrowLeft, semanticLabel: l.actionBack, onPressed: () => context.pop());
    Widget page(String title, List<Widget> slivers) =>
        Scaffold(body: SwScrollPage(title: title, leading: back, slivers: slivers));

    return detail.when(
      loading: () => page('', [
        SliverToBoxAdapter(child: SwGutter(top: SwSpace.lg, child: Semantics(label: l.loadingLabel, child: const SwSkeleton(width: 220, height: 24)))),
      ]),
      error: (_, _) => page('', [SliverToBoxAdapter(child: SwGutter(top: SwSpace.lg, child: SwErrorBlock(message: l.genericError)))]),
      data: (d) => d == null
          ? page('', [
              SliverToBoxAdapter(
                child: SwGutter(
                  top: SwSpace.lg,
                  child: SwCard(child: Text(l.exerciseNotFound, style: context.sw.text.body)),
                ),
              ),
            ])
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
    final org = ref.read(organizationRepositoryProvider);

    final subtitle = [
      taxonomy?.category(e.categoryId)?.name,
      taxonomy?.equipmentKind(e.equipmentKindId)?.name,
      e.trackingType.label(l),
    ].whereType<String>().join(' · ');

    String muscleNames(MuscleRole role) => [
          for (final entry in detail.muscles.entries)
            if (entry.value == role) taxonomy?.muscle(entry.key)?.name ?? entry.key,
        ].join(', ');
    final primary = muscleNames(MuscleRole.primary);
    final secondary = muscleNames(MuscleRole.secondary);

    return SwScrollPage(
      title: e.displayName,
      subtitle: subtitle,
      leading: back,
      actions: [
        SwIconButton(icon: LucideIcons.ellipsis, semanticLabel: l.actionMore, onPressed: () => _openMenu(context, ref)),
        const SizedBox(width: SwSpace.xs),
      ],
      slivers: [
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
            top: SwSpace.sm,
            child: Wrap(
              spacing: SwSpace.sm,
              children: [
                SwChip(
                  label: l.exerciseFavorite,
                  icon: LucideIcons.star,
                  selected: favorite,
                  onChanged: (on) => org.setFavorite(e.id, favorite: on),
                ),
                SwChip(
                  label: l.exercisePinned,
                  icon: LucideIcons.pin,
                  selected: pinned,
                  onChanged: (on) => org.setPinned(e.id, pinned: on),
                ),
              ],
            ),
          ),
        ),
        if (progress != null && !progress.isEmpty)
          SliverToBoxAdapter(
            child: SwGutter(
              top: SwSpace.md,
              child: SwCard(
                padding: EdgeInsets.zero,
                child: SwListRow(
                  title: l.exerciseProgressOpen,
                  subtitle: l.exerciseProgressSummary(
                    l.progressWorkoutsCount({for (final s in progress.sessions) s.sessionId}.length),
                    formatShortDate(progress.sessions.last.localStart, ref.watch(clockProvider).now(), l),
                  ),
                  leading: Icon(LucideIcons.chartLine, size: SwSize.icon, color: sw.colors.accent),
                  trailing: Icon(LucideIcons.chevronRight, size: SwSize.icon, color: sw.colors.faint),
                  onTap: () => context.push(Routes.exerciseProgressPath(e.id)),
                ),
              ),
            ),
          ),
        SliverToBoxAdapter(
          child: SwGutter(
            top: SwSpace.md,
            child: SwCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Fact(label: l.exerciseMusclesPrimary, value: primary.isEmpty ? l.exerciseMusclesNone : primary),
                  if (secondary.isNotEmpty) ...[
                    const SizedBox(height: SwSpace.md),
                    _Fact(label: l.exerciseMusclesSecondary, value: secondary),
                  ],
                  if (e.defaultRestSeconds != null) ...[
                    const SizedBox(height: SwSpace.md),
                    _Fact(label: l.exerciseRest, value: l.exerciseRestValue(e.defaultRestSeconds!), numeric: true),
                  ],
                ],
              ),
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
            child: SwCard(
              padding: EdgeInsets.zero,
              child: linked.when(
                loading: () => const Padding(padding: EdgeInsets.all(SwSpace.lg), child: SwSkeleton(width: 160, height: 18)),
                error: (_, _) => SwErrorBlock(message: l.genericError),
                data: (machines) => machines.isEmpty
                    ? SwEmptyState(
                        title: l.exerciseMachines,
                        message: l.exerciseMachinesEmpty,
                        actionLabel: l.exerciseNewMachine,
                        actionIcon: LucideIcons.plus,
                        onAction: () => context.push<String>(Routes.equipmentNew, extra: e.id),
                      )
                    : Column(
                        children: [
                          for (var i = 0; i < machines.length; i++) ...[
                            if (i > 0) const SwDivider(),
                            SwListRow(
                              title: machines[i].equipment.name,
                              subtitle: machines[i].setupNotes,
                              leading: Icon(LucideIcons.pin, size: SwSize.iconSmall, color: sw.colors.faint),
                              trailing: Icon(LucideIcons.chevronRight, size: SwSize.icon, color: sw.colors.faint),
                              onTap: () => _openMachineSheet(context, ref, machines[i]),
                            ),
                          ],
                        ],
                      ),
              ),
            ),
          ),
        ),

        // Variations
        if (detail.variationOf != null || detail.variations.isNotEmpty) ...[
          SliverToBoxAdapter(child: SwSectionHeader(title: l.exerciseVariations)),
          SliverToBoxAdapter(
            child: SwGutter(
              child: SwCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    if (detail.variationOf != null)
                      SwListRow(
                        title: detail.variationOf!.displayName,
                        subtitle: l.exerciseVariationOf,
                        trailing: Icon(LucideIcons.chevronRight, size: SwSize.icon, color: sw.colors.faint),
                        onTap: () => context.push<void>(Routes.exercisePath(detail.variationOf!.id)),
                      ),
                    for (var i = 0; i < detail.variations.length; i++) ...[
                      if (i > 0 || detail.variationOf != null) const SwDivider(),
                      ExerciseRow(
                        exercise: detail.variations[i],
                        taxonomy: taxonomy,
                        onTap: () => context.push<void>(Routes.exercisePath(detail.variations[i].id)),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],

        if (detail.aliases.isNotEmpty) ...[
          SliverToBoxAdapter(child: SwSectionHeader(title: l.exerciseAliases)),
          SliverToBoxAdapter(
            child: SwGutter(child: SwCard(child: Text(detail.aliases.join(', '), style: sw.text.body))),
          ),
        ],

        // Notes, tags and collections
        SliverToBoxAdapter(
          child: NotesSection(kind: NoteKind.exercise, refId: e.id, emptyMessage: l.noteExerciseEmpty),
        ),
        SliverToBoxAdapter(child: ExerciseTagsSection(exerciseId: e.id)),
        SliverToBoxAdapter(child: ExerciseCollectionsSection(exerciseId: e.id)),

        if (detail.instructions.isNotEmpty) ...[
          SliverToBoxAdapter(child: SwSectionHeader(title: l.exerciseInstructions)),
          SliverToBoxAdapter(
            child: SwGutter(
              child: SwCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < detail.instructions.length; i++)
                      Padding(
                        padding: EdgeInsets.only(top: i == 0 ? 0 : SwSpace.md),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: 28,
                              child: Text('${i + 1}', style: sw.text.numberM.copyWith(color: sw.colors.faint)),
                            ),
                            Expanded(child: Text(detail.instructions[i], style: sw.text.body)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],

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
      ],
    );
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
              leading: const Icon(LucideIcons.pencil, size: SwSize.icon),
              onTap: () => Navigator.of(sheet).pop('edit'),
            ),
            SwListRow(
              title: e.archived ? l.actionUnarchive : l.actionArchive,
              leading: Icon(e.archived ? LucideIcons.archiveRestore : LucideIcons.archive, size: SwSize.icon),
              onTap: () => Navigator.of(sheet).pop('archive'),
            ),
            if (e.source == ExerciseSource.custom)
              SwListRow(
                title: l.actionDelete,
                leading: Icon(LucideIcons.trash2, size: SwSize.icon, color: sheet.sw.colors.negative),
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
                for (final m in options) SwListRow(title: m.name, onTap: () => Navigator.of(sheet).pop(m.id)),
                SwGutter(
                  top: SwSpace.sm,
                  child: SwButton(
                    label: l.exerciseNewMachine,
                    icon: LucideIcons.plus,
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

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value, this.numeric = false});

  final String label;
  final String value;
  final bool numeric;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: sw.text.caption.copyWith(color: sw.colors.muted)),
        const SizedBox(height: SwSpace.xxs),
        Text(value, style: numeric ? sw.text.numberM : sw.text.body),
      ],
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
            helper: l.exerciseSetupNoteHelper,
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
                  variant: SwButtonVariant.secondary,
                  onPressed: () => Navigator.of(context).pop(_MachineAction.open),
                ),
              ),
              const SizedBox(width: SwSpace.sm),
              Expanded(
                child: SwButton(
                  label: l.exerciseUnlink,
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
