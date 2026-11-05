import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../workout/presentation/workout_sheets.dart';
import '../application/template_providers.dart';
import '../domain/template.dart';
import 'template_sheets.dart';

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
          icon: LucideIcons.arrowLeft,
          semanticLabel: l.actionBack,
          onPressed: () => context.canPop() ? context.pop() : context.go(Routes.train),
        ),
        actions: [
          SwIconButton(
            icon: LucideIcons.folderPlus,
            semanticLabel: l.templateNewFolder,
            onPressed: () => createFolderFlow(context, ref),
          ),
          SwIconButton(
              icon: LucideIcons.plus, semanticLabel: l.templateNew, onPressed: () => createTemplateFlow(context, ref)),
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
                actionIcon: LucideIcons.plus,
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
          SliverToBoxAdapter(child: SwSectionHeader(title: l.templateNoFolder))
        else
          const SliverToBoxAdapter(child: SizedBox(height: SwSpace.lg)),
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
          Expanded(child: Semantics(header: true, child: Text(folder.name, style: sw.text.subheading))),
          SwIconButton(
            icon: LucideIcons.ellipsis,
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
        (value: 'rename', label: l.templateFolderRename, icon: LucideIcons.pencil, destructive: false),
        if (index > 0) (value: 'up', label: l.exerciseMenuMoveUp, icon: LucideIcons.arrowUp, destructive: false),
        if (index < count - 1)
          (value: 'down', label: l.exerciseMenuMoveDown, icon: LucideIcons.arrowDown, destructive: false),
        (value: 'delete', label: l.templateFolderDelete, icon: LucideIcons.trash2, destructive: true),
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
    final now = ref.watch(clockProvider).now();
    return SwGutter(
      child: SwCard(
        padding: EdgeInsets.zero,
        child: templates.isEmpty
            ? Padding(
                padding: const EdgeInsets.all(SwSpace.lg),
                child: Text(l.templateFolderEmpty, style: sw.text.body.copyWith(color: sw.colors.muted)),
              )
            : Column(
                children: [
                  for (var i = 0; i < templates.length; i++) ...[
                    if (i > 0) const SwDivider(),
                    SwListRow(
                      title: templates[i].name,
                      subtitle: templateMeta(templates[i], now, l),
                      padding: const EdgeInsets.fromLTRB(SwSpace.lg, SwSpace.md, SwSpace.xs, SwSpace.md),
                      trailing: SwIconButton(
                        icon: LucideIcons.ellipsis,
                        semanticLabel: l.templateOptionsFor(templates[i].name),
                        onPressed: () => _menu(context, ref, i),
                      ),
                      onTap: () => context.push(Routes.templatePath(templates[i].id)),
                    ),
                  ],
                ],
              ),
      ),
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
        if (i > 0) (value: 'up', label: l.exerciseMenuMoveUp, icon: LucideIcons.arrowUp, destructive: false),
        if (i < templates.length - 1)
          (value: 'down', label: l.exerciseMenuMoveDown, icon: LucideIcons.arrowDown, destructive: false),
        (value: 'folder', label: l.templateMoveToFolder, icon: LucideIcons.folderInput, destructive: false),
        t.archived
            ? (value: 'unarchive', label: l.actionUnarchive, icon: LucideIcons.archiveRestore, destructive: false)
            : (value: 'archive', label: l.actionArchive, icon: LucideIcons.archive, destructive: false),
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
