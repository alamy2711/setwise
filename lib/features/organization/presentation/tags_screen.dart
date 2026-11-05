import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../workout/presentation/workout_sheets.dart';
import '../application/organization_providers.dart';
import '../domain/organization.dart';
import 'organization_sheets.dart';

enum _TagAction { rename, delete }

/// Every tag with how many exercises carry it: rename or delete one.
class TagsScreen extends ConsumerWidget {
  const TagsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final tags = ref.watch(tagsProvider);
    return Scaffold(
      body: SwScrollPage(
        title: l.tagsTitle,
        leading: SwIconButton(icon: SwIcons.arrowLeft, semanticLabel: l.actionBack, onPressed: () => context.pop()),
        actions: [
          SwIconButton(icon: SwIcons.plus, semanticLabel: l.tagNew, onPressed: () => _new(context, ref)),
          const SizedBox(width: SwSpace.xs),
        ],
        slivers: [
          SliverToBoxAdapter(
            child: SwGutter(
              top: SwSpace.md,
              child: tags.when(
                loading: () => const SwSkeleton(width: double.infinity, height: 56),
                error: (_, _) => SwErrorBlock(message: l.genericError),
                data: (list) => SwCard(
                  padding: list.isEmpty ? EdgeInsets.zero : const EdgeInsets.symmetric(vertical: SwSpace.xs),
                  child: list.isEmpty
                      ? SwEmptyState(
                          title: l.tagsEmptyTitle,
                          message: l.tagsEmptyMessage,
                          actionLabel: l.tagNew,
                          actionIcon: SwIcons.plus,
                          onAction: () => _new(context, ref),
                        )
                      : Column(
                          children: [
                            for (var i = 0; i < list.length; i++) ...[
                              if (i > 0) const SwDivider(indent: 68),
                              SwListRow(
                                title: list[i].name,
                                subtitle: l.tagCount(list[i].count),
                                leading: Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(color: context.sw.colors.raised, shape: BoxShape.circle),
                                  alignment: Alignment.center,
                                  child: SwIcon(SwIcons.tags, size: SwSize.icon - 2, color: context.sw.colors.accent),
                                ),
                                trailing: SwIcon(SwIcons.ellipsis, size: SwSize.icon, color: context.sw.colors.faint),
                                onTap: () => _openMenu(context, ref, list[i]),
                              ),
                            ],
                          ],
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _new(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final org = ref.read(organizationRepositoryProvider);
    await showNameSheet(
      context,
      title: l.tagNew,
      label: l.tagName,
      hint: l.tagNewHint,
      actionLabel: l.actionCreate,
      onSave: (name) async {
        await org.createTag(name);
        return null;
      },
    );
  }

  Future<void> _openMenu(BuildContext context, WidgetRef ref, ExerciseTag tag) async {
    final l = AppLocalizations.of(context);
    final org = ref.read(organizationRepositoryProvider);
    final action = await showActionSheet<_TagAction>(
      context,
      title: tag.name,
      actions: [
        (value: _TagAction.rename, label: l.tagRename, icon: SwIcons.pencil, destructive: false),
        (value: _TagAction.delete, label: l.tagDelete, icon: SwIcons.trash2, destructive: true),
      ],
    );
    if (action == null || !context.mounted) return;
    switch (action) {
      case _TagAction.rename:
        await showNameSheet(
          context,
          title: l.tagRename,
          label: l.tagName,
          initial: tag.name,
          actionLabel: l.actionSave,
          onSave: (name) async {
            try {
              await org.renameTag(tag.id, name);
              return null;
            } on DuplicateTagName {
              return l.tagDuplicate;
            }
          },
        );
      case _TagAction.delete:
        final confirmed = await showSwConfirm(
          context: context,
          title: l.tagDeleteTitle(tag.name),
          message: l.tagDeleteMessage,
          confirmLabel: l.actionDelete,
          cancelLabel: l.actionCancel,
          destructive: true,
        );
        if (!confirmed) return;
        await org.deleteTag(tag.id);
        if (context.mounted) SwToast.show(context, message: l.tagDeletedToast);
    }
  }
}
