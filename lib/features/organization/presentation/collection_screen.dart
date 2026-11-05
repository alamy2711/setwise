import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../exercises/application/exercise_providers.dart';
import '../../exercises/domain/exercise.dart';
import '../../exercises/presentation/exercise_picker_sheet.dart';
import '../../exercises/presentation/exercise_row.dart';
import '../../workout/presentation/workout_sheets.dart';
import '../application/organization_providers.dart';
import '../domain/organization.dart';
import 'organization_sheets.dart';

enum _RowAction { up, down, remove }

enum _MenuAction { rename, delete }

/// One collection: its exercises in the user's order. Archived exercises stay in the collection
/// but are not listed, as in the library.
class CollectionScreen extends ConsumerWidget {
  const CollectionScreen({super.key, required this.collectionId});

  final String collectionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final collection = ref.watch(collectionProvider(collectionId));
    final ids = ref.watch(collectionExerciseIdsProvider(collectionId)).value;
    final all = ref.watch(exercisesProvider(const ExerciseQuery())).value;
    final taxonomy = ref.watch(exerciseTaxonomyProvider).value;
    final pinned = ref.watch(pinnedIdsProvider).value ?? const [];
    final favorites = ref.watch(favoriteIdsProvider).value ?? const {};
    final back = SwIconButton(icon: LucideIcons.arrowLeft, semanticLabel: l.actionBack, onPressed: () => context.pop());

    Widget page(String title, List<Widget> slivers, {String? subtitle, List<Widget> actions = const []}) => Scaffold(
          body: SwScrollPage(title: title, subtitle: subtitle, leading: back, actions: actions, slivers: slivers),
        );
    const loading =
        SliverToBoxAdapter(child: SwGutter(top: SwSpace.lg, child: SwSkeleton(width: double.infinity, height: 56)));

    return collection.when(
      loading: () => page('', [loading]),
      error: (_, _) => page(
          '', [SliverToBoxAdapter(child: SwGutter(top: SwSpace.lg, child: SwErrorBlock(message: l.genericError)))]),
      data: (c) {
        if (c == null) {
          return page('', [
            SliverToBoxAdapter(
              child: SwGutter(top: SwSpace.lg, child: SwCard(child: Text(l.collectionNotFound, style: sw.text.body))),
            ),
          ]);
        }
        final byId = {for (final e in all ?? const <Exercise>[]) e.id: e};
        final visible = [for (final id in ids ?? const <String>[]) ?byId[id]];
        return page(
          c.name,
          subtitle: l.collectionCount(c.count),
          actions: [
            SwIconButton(
              icon: LucideIcons.plus,
              semanticLabel: l.collectionAddExercise,
              onPressed: ids == null ? null : () => _add(context, ref, ids),
            ),
            SwIconButton(
                icon: LucideIcons.ellipsis, semanticLabel: l.actionMore, onPressed: () => _openMenu(context, ref, c)),
            const SizedBox(width: SwSpace.xs),
          ],
          [
            if (ids == null || all == null)
              loading
            else if (visible.isEmpty)
              SliverToBoxAdapter(
                child: SwGutter(
                  top: SwSpace.md,
                  child: SwCard(
                    padding: EdgeInsets.zero,
                    child: SwEmptyState(
                      title: l.collectionEmptyTitle,
                      message: l.collectionEmptyMessage,
                      actionLabel: l.collectionAddExercise,
                      actionIcon: LucideIcons.plus,
                      onAction: () => _add(context, ref, ids),
                    ),
                  ),
                ),
              )
            else
              SliverToBoxAdapter(
                child: SwGutter(
                  top: SwSpace.md,
                  child: SwCard(
                    padding: const EdgeInsets.symmetric(vertical: SwSpace.xs),
                    child: Column(
                      children: [
                        for (var i = 0; i < visible.length; i++) ...[
                          if (i > 0) const SwDivider(),
                          Row(
                            children: [
                              Expanded(
                                child: ExerciseRow(
                                  exercise: visible[i],
                                  taxonomy: taxonomy,
                                  pinned: pinned.contains(visible[i].id),
                                  favorite: favorites.contains(visible[i].id),
                                  onTap: () => context.push<void>(Routes.exercisePath(visible[i].id)),
                                ),
                              ),
                              SwIconButton(
                                icon: LucideIcons.ellipsisVertical,
                                semanticLabel: l.collectionRowOptions(visible[i].displayName),
                                onPressed: () => _openRowMenu(context, ref, ids, visible, i),
                              ),
                              const SizedBox(width: SwSpace.xs),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  /// Adds one exercise from the picker, or creates the exercise typed there and adds that.
  Future<void> _add(BuildContext context, WidgetRef ref, List<String> ids) async {
    final org = ref.read(organizationRepositoryProvider);
    final picked = await showExercisePicker(context, exclude: ids.toSet());
    if (!context.mounted) return;
    switch (picked) {
      case PickedExercise(:final exerciseId):
        await org.addToCollection(collectionId, exerciseId);
      case CreateExerciseRequest(:final name):
        final id = await context.push<String>(Routes.exerciseNew, extra: name);
        if (id != null) await org.addToCollection(collectionId, id);
      case null:
        break;
    }
  }

  /// Moves work on the full order, archived exercises included, so hidden rows keep their place.
  Future<void> _openRowMenu(
      BuildContext context, WidgetRef ref, List<String> ids, List<Exercise> visible, int i) async {
    final l = AppLocalizations.of(context);
    final org = ref.read(organizationRepositoryProvider);
    final id = visible[i].id;
    final action = await showActionSheet<_RowAction>(
      context,
      title: visible[i].displayName,
      actions: [
        if (i > 0) (value: _RowAction.up, label: l.collectionMoveUp, icon: LucideIcons.arrowUp, destructive: false),
        if (i < visible.length - 1)
          (value: _RowAction.down, label: l.collectionMoveDown, icon: LucideIcons.arrowDown, destructive: false),
        (value: _RowAction.remove, label: l.collectionRemove, icon: LucideIcons.listMinus, destructive: true),
      ],
    );
    if (action == null || !context.mounted) return;
    final others = [
      for (final x in ids)
        if (x != id) x
    ];
    switch (action) {
      case _RowAction.up:
        await org.moveInCollection(collectionId, id, others.indexOf(visible[i - 1].id));
      case _RowAction.down:
        await org.moveInCollection(collectionId, id, others.indexOf(visible[i + 1].id) + 1);
      case _RowAction.remove:
        final at = ids.indexOf(id);
        await org.removeFromCollection(collectionId, id);
        if (!context.mounted) return;
        SwToast.show(
          context,
          message: l.collectionRemovedToast,
          actionLabel: l.actionUndo,
          onAction: () async {
            await org.addToCollection(collectionId, id);
            await org.moveInCollection(collectionId, id, at);
          },
        );
    }
  }

  Future<void> _openMenu(BuildContext context, WidgetRef ref, ExerciseCollection c) async {
    final l = AppLocalizations.of(context);
    final org = ref.read(organizationRepositoryProvider);
    final action = await showActionSheet<_MenuAction>(
      context,
      title: c.name,
      actions: [
        (value: _MenuAction.rename, label: l.collectionRename, icon: LucideIcons.pencil, destructive: false),
        (value: _MenuAction.delete, label: l.collectionDelete, icon: LucideIcons.trash2, destructive: true),
      ],
    );
    if (action == null || !context.mounted) return;
    switch (action) {
      case _MenuAction.rename:
        await showNameSheet(
          context,
          title: l.collectionRename,
          label: l.collectionName,
          initial: c.name,
          actionLabel: l.actionSave,
          onSave: (name) async {
            await org.renameCollection(c.id, name);
            return null;
          },
        );
      case _MenuAction.delete:
        final confirmed = await showSwConfirm(
          context: context,
          title: l.collectionDeleteTitle,
          message: l.collectionDeleteMessage,
          confirmLabel: l.actionDelete,
          cancelLabel: l.actionCancel,
          destructive: true,
        );
        if (!confirmed || !context.mounted) return;
        await org.deleteCollection(c.id);
        if (!context.mounted) return;
        SwToast.show(context, message: l.collectionDeletedToast);
        context.pop();
    }
  }
}
