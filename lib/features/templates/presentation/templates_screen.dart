import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design_system/components/home_components.dart';
import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../exercises/presentation/exercise_thumb.dart';
import '../../train/application/glance_providers.dart';
import '../../train/domain/glance.dart';
import '../../workout/presentation/workout_sheets.dart';
import '../application/template_providers.dart';
import '../domain/template.dart';
import 'template_sheets.dart';
import 'train_templates_section.dart' show templateHeat;

/// All templates, grouped by folder in the user's order, with templates outside any folder first.
class TemplatesScreen extends ConsumerStatefulWidget {
  const TemplatesScreen({super.key});

  @override
  ConsumerState<TemplatesScreen> createState() => _TemplatesScreenState();
}

class _TemplatesScreenState extends ConsumerState<TemplatesScreen> {
  bool _showArchived = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    // Archived templates are always loaded, so "move up" counts the same rows as the database.
    final templates = ref.watch(templatesProvider(true));
    final folders = ref.watch(templateFoldersProvider);

    return Scaffold(
      backgroundColor: sw.colors.ground,
      body: SwScrollPage(
        title: l.templatesTitle,
        leading: SwIconButton(
          icon: SwIcons.arrowLeft,
          semanticLabel: l.actionBack,
          onPressed: () => context.canPop() ? context.pop() : context.go(Routes.train),
        ),
        actions: [
          SwIconButton(
            icon: SwIcons.folderPlus,
            semanticLabel: l.templateNewFolder,
            onPressed: () => createFolderFlow(context, ref),
          ),
          SwIconButton(
              icon: SwIcons.plus, semanticLabel: l.templateNew, onPressed: () => createTemplateFlow(context, ref)),
          const SizedBox(width: SwSpace.xs),
        ],
        slivers: switch ((templates, folders)) {
          (AsyncData(value: final all), AsyncData(value: final folderList)) => _content(context, all, folderList),
          (AsyncError(), _) || (_, AsyncError()) => [
              SliverToBoxAdapter(
                child: SwGutter(
                    top: SwSpace.lg,
                    child: SwCard(padding: EdgeInsets.zero, child: SwErrorBlock(message: l.genericError))),
              ),
            ],
          _ => [
              const SliverToBoxAdapter(
                child: SwGutter(top: SwSpace.lg, child: SwSkeleton(width: double.infinity, height: 168)),
              ),
            ],
        },
      ),
    );
  }

  List<Widget> _content(BuildContext context, List<TemplateSummary> all, List<TemplateFolder> folders) {
    final l = AppLocalizations.of(context);
    final visible = [
      for (final t in all)
        if (_showArchived || !t.archived) t
    ];
    final loose = [
      for (final t in visible)
        if (t.folderId == null) t
    ];
    final hasArchived = all.any((t) => t.archived);

    if (visible.isEmpty && folders.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: SwGutter(
            top: SwSpace.lg,
            child: SwCard(
              padding: EdgeInsets.zero,
              child: SwEmptyState(
                title: l.templateEmptyTitle,
                message: l.templateEmptyMessage,
                actionLabel: l.templateNew,
                actionIcon: SwIcons.plus,
                onAction: () => createTemplateFlow(context, ref),
              ),
            ),
          ),
        ),
        if (hasArchived) _archivedToggle(l),
      ];
    }

    return [
      if (loose.isNotEmpty) ...[
        if (folders.isNotEmpty)
          SliverToBoxAdapter(child: HomeSectionTitle(title: l.templateNoFolder, top: SwSpace.md))
        else
          const SliverToBoxAdapter(child: SizedBox(height: SwSpace.md)),
        SliverToBoxAdapter(child: _TemplateGroup(templates: loose, all: all)),
      ],
      for (var i = 0; i < folders.length; i++) ...[
        SliverToBoxAdapter(child: _FolderHeader(folder: folders[i], index: i, count: folders.length)),
        SliverToBoxAdapter(
          child: _TemplateGroup(templates: [
            for (final t in visible)
              if (t.folderId == folders[i].id) t
          ], all: all),
        ),
      ],
      if (hasArchived) _archivedToggle(l),
    ];
  }

  Widget _archivedToggle(AppLocalizations l) => SliverToBoxAdapter(
        child: SwGutter(
          top: SwSpace.xxl,
          child: SwCard(
            padding: EdgeInsets.zero,
            child: SwSwitchRow(
              title: l.libraryShowArchived,
              value: _showArchived,
              onChanged: (v) => setState(() => _showArchived = v),
            ),
          ),
        ),
      );
}

class _FolderHeader extends ConsumerWidget {
  const _FolderHeader({required this.folder, required this.index, required this.count});

  final TemplateFolder folder;
  final int index;
  final int count;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    return Padding(
      padding: const EdgeInsets.fromLTRB(SwSpace.gutter, SwSpace.xl, SwSpace.xs, SwSpace.xs),
      child: Row(
        children: [
          SwIcon(SwIcons.folderInput, size: SwSize.icon, color: sw.colors.muted),
          const SizedBox(width: SwSpace.sm),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                folder.name,
                style: sw.text.heading.copyWith(fontSize: 19),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          SwIconButton(
            icon: SwIcons.ellipsis,
            semanticLabel: l.templateFolderOptions(folder.name),
            onPressed: () => _menu(context, ref),
          ),
        ],
      ),
    );
  }

  Future<void> _menu(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final repo = ref.read(templateRepositoryProvider);
    final action = await showActionSheet<String>(
      context,
      title: folder.name,
      actions: [
        (value: 'rename', label: l.templateFolderRename, icon: SwIcons.pencil, destructive: false),
        if (index > 0) (value: 'up', label: l.exerciseMenuMoveUp, icon: SwIcons.arrowUp, destructive: false),
        if (index < count - 1)
          (value: 'down', label: l.exerciseMenuMoveDown, icon: SwIcons.arrowDown, destructive: false),
        (value: 'delete', label: l.templateFolderDelete, icon: SwIcons.trash2, destructive: true),
      ],
    );
    if (action == null || !context.mounted) return;
    switch (action) {
      case 'rename':
        final name = await templateTextSheet(
          context,
          title: l.templateFolderRename,
          label: l.templateFolderNameLabel,
          initial: folder.name,
          maxLines: 1,
        );
        if (name != null && name.trim().isNotEmpty) await repo.renameFolder(folder.id, name);
      case 'up':
        await repo.moveFolder(folder.id, index - 1);
      case 'down':
        await repo.moveFolder(folder.id, index + 1);
      case 'delete':
        final ok = await showSwConfirm(
          context: context,
          title: l.templateFolderDeleteTitle(folder.name),
          message: l.templateFolderDeleteMessage,
          confirmLabel: l.actionDelete,
          cancelLabel: l.actionCancel,
          destructive: true,
        );
        if (ok) await repo.deleteFolder(folder.id);
    }
  }
}

/// One folder's templates in a card. [all] holds every template, archived too, for move indices.
class _TemplateGroup extends ConsumerWidget {
  const _TemplateGroup({required this.templates, required this.all});

  final List<TemplateSummary> templates;
  final List<TemplateSummary> all;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final planned = ref.watch(templateExercisesProvider).value ?? const {};
    if (templates.isEmpty) {
      return SwGutter(
        child: SwCard(
          child: Text(l.templateFolderEmpty, style: sw.text.body.copyWith(color: sw.colors.muted)),
        ),
      );
    }
    return Column(
      children: [
        for (var i = 0; i < templates.length; i++)
          SwGutter(
            bottom: SwSpace.sm,
            child: _TemplateCard(
              template: templates[i],
              exercises: planned[templates[i].id] ?? const [],
              onMenu: () => _menu(context, ref, i),
            ),
          ),
      ],
    );
  }

  Future<void> _menu(BuildContext context, WidgetRef ref, int i) async {
    final l = AppLocalizations.of(context);
    final repo = ref.read(templateRepositoryProvider);
    final t = templates[i];
    // Indices count every template in the folder, shown or not, as the repository does.
    final others = [
      for (final x in all)
        if (x.folderId == t.folderId && x.id != t.id) x.id
    ];
    final action = await showActionSheet<String>(
      context,
      title: t.name,
      actions: [
        if (i > 0) (value: 'up', label: l.exerciseMenuMoveUp, icon: SwIcons.arrowUp, destructive: false),
        if (i < templates.length - 1)
          (value: 'down', label: l.exerciseMenuMoveDown, icon: SwIcons.arrowDown, destructive: false),
        (value: 'folder', label: l.templateMoveToFolder, icon: SwIcons.folderInput, destructive: false),
        t.archived
            ? (value: 'unarchive', label: l.actionUnarchive, icon: SwIcons.archiveRestore, destructive: false)
            : (value: 'archive', label: l.actionArchive, icon: SwIcons.archive, destructive: false),
      ],
    );
    if (action == null || !context.mounted) return;
    switch (action) {
      case 'up':
        await repo.moveTemplate(t.id, others.indexOf(templates[i - 1].id));
      case 'down':
        await repo.moveTemplate(t.id, others.indexOf(templates[i + 1].id) + 1);
      case 'folder':
        final picked = await pickTemplateFolder(context, ref, current: t.folderId);
        if (picked != null) await repo.setFolder(t.id, picked.id);
      case 'archive' || 'unarchive':
        await repo.setArchived(t.id, archived: action == 'archive');
        if (context.mounted) {
          SwToast.show(context, message: action == 'archive' ? l.templateArchivedToast : l.templateUnarchivedToast);
        }
    }
  }
}

/// A template in the list: the figure lit where it works, its name, a row of its exercises and a
/// play button.
class _TemplateCard extends ConsumerWidget {
  const _TemplateCard({required this.template, required this.exercises, required this.onMenu});

  final TemplateSummary template;
  final List<WorkedExercise> exercises;
  final VoidCallback onMenu;

  static const _thumbs = 4;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final c = sw.colors;
    final byId = ref.watch(exercisesByIdProvider);
    final shown = [for (final e in exercises) ?byId[e.exerciseId]];
    final count = template.exerciseNames.length;
    return SwCard(
      onTap: () => context.push(Routes.templatePath(template.id)),
      padding: const EdgeInsets.fromLTRB(SwSpace.sm, SwSpace.sm, SwSpace.xs, SwSpace.sm),
      color: template.archived ? c.ground : null,
      child: Row(
        children: [
          HomeHeatThumb(heat: templateHeat(exercises), size: 84, width: 84),
          const SizedBox(width: SwSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  template.name,
                  style: sw.text.subheading.copyWith(
                    fontWeight: FontWeight.w700,
                    color: template.archived ? c.muted : c.ink,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: SwSpace.xs),
                if (shown.isEmpty)
                  HomeStat(value: '0', unit: l.homeV2ExercisesWord(0))
                else
                  Row(
                    children: [
                      for (final e in shown.take(_thumbs)) ...[
                        ExerciseThumb(exercise: e, size: 34),
                        const SizedBox(width: SwSpace.xs),
                      ],
                      if (count > _thumbs)
                        Text(
                          '+${count - _thumbs}',
                          style: sw.text.numberS.copyWith(color: c.muted, fontWeight: FontWeight.w700),
                        ),
                    ],
                  ),
              ],
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SwPressable(
                onTap: () => startFromTemplate(context, ref, id: template.id, name: template.name),
                haptic: SwHaptic.light,
                borderRadius: SwRadius.fullAll,
                semanticLabel: l.templateStartNamed(template.name),
                pressedScale: 0.9,
                child: SizedBox.square(
                  dimension: SwSize.touch,
                  child: Center(
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(color: c.accent, shape: BoxShape.circle),
                      alignment: Alignment.center,
                      child: SwIcon(SwIcons.play, size: 18, color: c.onAccent),
                    ),
                  ),
                ),
              ),
              SwIconButton(
                icon: SwIcons.ellipsis,
                semanticLabel: l.templateOptionsFor(template.name),
                color: c.muted,
                onPressed: onMenu,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
