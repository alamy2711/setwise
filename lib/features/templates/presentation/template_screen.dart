import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design_system/components/home_components.dart';
import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../exercises/presentation/exercise_picker_sheet.dart';
import '../../train/application/glance_providers.dart';
import '../../workout/presentation/workout_sheets.dart';
import '../application/template_providers.dart';
import '../domain/template.dart';
import 'template_exercise_card.dart';
import 'template_sheets.dart';
import 'train_templates_section.dart' show templateHeat;

/// One template: the editor, and the place to start a workout from it. Edits save as they are
/// made; a started workout is a copy, so nothing done in it comes back here (D15).
class TemplateScreen extends ConsumerWidget {
  const TemplateScreen({super.key, required this.templateId});

  final String templateId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final template = ref.watch(templateProvider(templateId));
    final back = SwIconButton(
      icon: SwIcons.arrowLeft,
      semanticLabel: l.actionBack,
      onPressed: () => context.canPop() ? context.pop() : context.go(Routes.templates),
    );
    Widget message(Widget child) => SwScrollPage(
          title: l.templatesTitle,
          leading: back,
          slivers: [SliverToBoxAdapter(child: SwGutter(top: SwSpace.lg, child: SwCard(child: child)))],
        );

    return Scaffold(
      backgroundColor: sw.colors.ground,
      body: template.when(
        loading: () => const SizedBox.shrink(),
        error: (e, _) => message(SwErrorBlock(message: l.genericError)),
        data: (t) =>
            t == null ? message(Text(l.templateNotFound, style: sw.text.body)) : _TemplateBody(template: t, back: back),
      ),
    );
  }
}

class _TemplateBody extends ConsumerWidget {
  const _TemplateBody({required this.template, required this.back});

  final WorkoutTemplate template;
  final Widget back;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final c = sw.colors;
    final folders = ref.watch(templateFoldersProvider).value ?? const [];
    final folderName = folders.where((f) => f.id == template.folderId).firstOrNull?.name ?? l.templateNoFolder;
    final planned = ref.watch(templateExercisesProvider).value?[template.id] ?? const [];
    final exercises = template.exercises;

    return Stack(
      children: [
        SwScrollPage(
          title: template.name,
          leading: back,
          bottomPadding: SwSize.button + SwSpace.x4 + SwSpace.lg,
          actions: [
            SwIconButton(
                icon: SwIcons.ellipsis, semanticLabel: l.templateOptions, onPressed: () => _menu(context, ref)),
            const SizedBox(width: SwSpace.xs),
          ],
          slivers: [
            SliverToBoxAdapter(
              child: SwGutter(
                top: SwSpace.md,
                child: SwCard(
                  padding: const EdgeInsets.all(SwSpace.md),
                  child: Row(
                    children: [
                      HomeHeatThumb(heat: templateHeat(planned), size: 128, width: 128),
                      const SizedBox(width: SwSpace.lg),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            HomeStat(
                              value: '${exercises.length}',
                              unit: l.homeV2ExercisesWord(exercises.length),
                              large: true,
                            ),
                            const SizedBox(height: SwSpace.sm),
                            HomeStat(
                              value: '${template.setCount}',
                              unit: l.homeV2SetsWord(template.setCount),
                              large: true,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SwGutter(
                top: SwSpace.sm,
                child: Wrap(
                  spacing: SwSpace.sm,
                  children: [
                    _InfoChip(
                      icon: SwIcons.folderInput,
                      label: folderName,
                      semanticLabel: '${l.templateFolder}: $folderName',
                      onTap: () async {
                        final picked = await pickTemplateFolder(context, ref, current: template.folderId);
                        if (picked == null) return;
                        await ref.read(templateRepositoryProvider).setFolder(template.id, picked.id);
                      },
                    ),
                    _InfoChip(
                      icon: SwIcons.stickyNote,
                      label: template.notes ?? l.templateNotes,
                      semanticLabel: '${l.templateNotes}: ${template.notes ?? l.templateNotesEmpty}',
                      onTap: () async {
                        final text = await templateTextSheet(
                          context,
                          title: l.templateNotesTitle,
                          label: l.templateNotes,
                          initial: template.notes,
                        );
                        if (text == null) return;
                        await ref.read(templateRepositoryProvider).updateTemplateInfo(template.id, notes: text);
                      },
                    ),
                  ],
                ),
              ),
            ),
            if (exercises.isEmpty)
              SliverToBoxAdapter(
                child: SwGutter(
                  top: SwSpace.md,
                  child: SwCard(
                    padding: EdgeInsets.zero,
                    child: SwEmptyState(title: l.templateNoExercisesTitle, message: l.templateNoExercisesMessage),
                  ),
                ),
              ),
            SliverList.builder(
              itemCount: exercises.length,
              itemBuilder: (context, i) {
                final e = exercises[i];
                final groupStart = e.supersetKey != null && (i == 0 || exercises[i - 1].supersetKey != e.supersetKey);
                final inGroupAfterFirst = e.supersetKey != null && !groupStart;
                return SwGutter(
                  top: inGroupAfterFirst ? SwSpace.xs : SwSpace.md,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (groupStart) _SupersetLabel(label: l.supersetLabel),
                      TemplateExerciseCard(key: ValueKey(e.id), template: template, entry: e, index: i),
                    ],
                  ),
                );
              },
            ),
            SliverToBoxAdapter(
              child: SwGutter(
                top: SwSpace.md,
                child: HomeActionButton(
                  label: l.workoutAddExercise,
                  icon: SwIcons.plus,
                  tone: HomeActionTone.raised,
                  onPressed: () => _addExercise(context, ref),
                ),
              ),
            ),
          ],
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
                colors: [c.ground.withValues(alpha: 0), c.ground, c.ground],
                stops: const [0, 0.35, 1],
              ),
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                SwSpace.gutter,
                SwSpace.xxl,
                SwSpace.gutter,
                SwSpace.md + MediaQuery.paddingOf(context).bottom,
              ),
              child: HomeActionButton(
                label: l.startWorkout,
                icon: SwIcons.play,
                onPressed: () => startFromTemplate(context, ref, id: template.id, name: template.name),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Adds the picked exercise on the machine used for it last time, else its first linked one.
  Future<void> _addExercise(BuildContext context, WidgetRef ref) async {
    final result = await showExercisePicker(context);
    if (result == null || !context.mounted) return;
    final String? exerciseId = switch (result) {
      PickedExercise(:final exerciseId) => exerciseId,
      CreateExerciseRequest(:final name) => await context.push<String>(Routes.exerciseNew, extra: name),
    };
    if (exerciseId == null) return;
    var equipmentId = await ref.read(workoutRepositoryProvider).lastUsedEquipment(exerciseId);
    equipmentId ??= (await ref.read(equipmentRepositoryProvider).getLinked(exerciseId)).firstOrNull?.equipment.id;
    await ref.read(templateRepositoryProvider).addExercise(template.id, exerciseId, equipmentId: equipmentId);
  }

  Future<void> _menu(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final repo = ref.read(templateRepositoryProvider);
    final action = await showActionSheet<String>(
      context,
      title: l.templateOptions,
      actions: [
        (value: 'rename', label: l.templateRename, icon: SwIcons.pencil, destructive: false),
        (value: 'duplicate', label: l.templateDuplicate, icon: SwIcons.copy, destructive: false),
        template.archived
            ? (value: 'unarchive', label: l.actionUnarchive, icon: SwIcons.archiveRestore, destructive: false)
            : (value: 'archive', label: l.actionArchive, icon: SwIcons.archive, destructive: false),
        (value: 'delete', label: l.templateDelete, icon: SwIcons.trash2, destructive: true),
      ],
    );
    if (action == null || !context.mounted) return;
    switch (action) {
      case 'rename':
        final name = await templateTextSheet(
          context,
          title: l.templateRename,
          label: l.templateNameLabel,
          initial: template.name,
          maxLines: 1,
        );
        if (name != null && name.trim().isNotEmpty) await repo.updateTemplateInfo(template.id, name: name);
      case 'duplicate':
        final id = await repo.duplicate(template.id, name: l.templateCopyName(template.name));
        if (!context.mounted) return;
        SwToast.show(context, message: l.templateDuplicated);
        context.pushReplacement(Routes.templatePath(id));
      case 'archive' || 'unarchive':
        await repo.setArchived(template.id, archived: action == 'archive');
        if (context.mounted) {
          SwToast.show(context, message: action == 'archive' ? l.templateArchivedToast : l.templateUnarchivedToast);
        }
      case 'delete':
        final ok = await showSwConfirm(
          context: context,
          title: l.templateDeleteTitle(template.name),
          message: l.templateDeleteMessage,
          confirmLabel: l.actionDelete,
          cancelLabel: l.actionCancel,
          destructive: true,
        );
        if (!ok || !context.mounted) return;
        final router = GoRouter.of(context);
        SwToast.show(context, message: l.templateDeleted);
        router.canPop() ? router.pop() : router.go(Routes.templates);
        await repo.deleteTemplate(template.id);
    }
  }
}

class _SupersetLabel extends StatelessWidget {
  const _SupersetLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    return Padding(
      padding: const EdgeInsets.only(left: SwSpace.sm, bottom: SwSpace.xs),
      child: Row(
        children: [
          SwIcon(SwIcons.link, size: 14, color: sw.colors.muted),
          const SizedBox(width: SwSpace.xs),
          Text(label, style: sw.text.caption.copyWith(color: sw.colors.muted)),
        ],
      ),
    );
  }
}

/// Folder or notes of a template, as a tappable pill.
class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label, required this.semanticLabel, required this.onTap});

  final SwIconData icon;
  final String label;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final c = sw.colors;
    return SwPressable(
      onTap: onTap,
      borderRadius: SwRadius.fullAll,
      semanticLabel: semanticLabel,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: SwSize.touch),
        child: Align(
          widthFactor: 1,
          child: Container(
            height: SwSize.chip,
            padding: const EdgeInsets.symmetric(horizontal: SwSpace.md),
            decoration: BoxDecoration(color: c.surface, borderRadius: SwRadius.fullAll),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SwIcon(icon, size: SwSize.iconSmall, color: c.muted),
                const SizedBox(width: SwSpace.xs + 2),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 200),
                  child: Text(label, style: sw.text.label, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
