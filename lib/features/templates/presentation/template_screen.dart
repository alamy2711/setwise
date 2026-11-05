import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../exercises/presentation/exercise_picker_sheet.dart';
import '../../workout/presentation/workout_sheets.dart';
import '../application/template_providers.dart';
import '../domain/template.dart';
import 'template_exercise_card.dart';
import 'template_sheets.dart';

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
      icon: LucideIcons.arrowLeft,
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
    final now = ref.watch(clockProvider).now();
    final summary = ref.watch(templatesProvider(true)).value?.where((s) => s.id == template.id).firstOrNull;
    final folders = ref.watch(templateFoldersProvider).value ?? const [];
    final folderName = folders.where((f) => f.id == template.folderId).firstOrNull?.name ?? l.templateNoFolder;
    final exercises = template.exercises;
    final meta = summary != null
        ? templateMeta(summary, now, l)
        : [
            l.templateExerciseCount(exercises.length),
            if (exercises.isNotEmpty) l.templateSetCount(template.setCount),
          ].join(' · ');

    return SwScrollPage(
      title: template.name,
      subtitle: meta,
      leading: back,
      actions: [
        SwIconButton(
            icon: LucideIcons.ellipsis, semanticLabel: l.templateOptions, onPressed: () => _menu(context, ref)),
        const SizedBox(width: SwSpace.xs),
      ],
      slivers: [
        SliverToBoxAdapter(
          child: SwGutter(
            top: SwSpace.md,
            child: SwButton(
              label: l.startWorkout,
              icon: LucideIcons.play,
              expand: true,
              onPressed: () => startFromTemplate(context, ref, id: template.id, name: template.name),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SwGutter(
            top: SwSpace.md,
            child: SwCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  SwListRow(
                    title: l.templateFolder,
                    subtitle: folderName,
                    trailing: Icon(LucideIcons.chevronRight, size: SwSize.icon, color: sw.colors.faint),
                    onTap: () async {
                      final picked = await pickTemplateFolder(context, ref, current: template.folderId);
                      if (picked != null) await ref.read(templateRepositoryProvider).setFolder(template.id, picked.id);
                    },
                  ),
                  const SwDivider(),
                  SwListRow(
                    title: l.templateNotes,
                    subtitle: template.notes ?? l.templateNotesEmpty,
                    trailing: Icon(LucideIcons.chevronRight, size: SwSize.icon, color: sw.colors.faint),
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
            top: SwSpace.lg,
            child: SwButton(
              label: l.workoutAddExercise,
              icon: LucideIcons.plus,
              variant: SwButtonVariant.secondary,
              expand: true,
              onPressed: () => _addExercise(context, ref),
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
        (value: 'rename', label: l.templateRename, icon: LucideIcons.pencil, destructive: false),
        (value: 'duplicate', label: l.templateDuplicate, icon: LucideIcons.copy, destructive: false),
        template.archived
            ? (value: 'unarchive', label: l.actionUnarchive, icon: LucideIcons.archiveRestore, destructive: false)
            : (value: 'archive', label: l.actionArchive, icon: LucideIcons.archive, destructive: false),
        (value: 'delete', label: l.templateDelete, icon: LucideIcons.trash2, destructive: true),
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
          Icon(LucideIcons.link, size: 14, color: sw.colors.muted),
          const SizedBox(width: SwSpace.xs),
          Text(label, style: sw.text.caption.copyWith(color: sw.colors.muted)),
        ],
      ),
    );
  }
}
