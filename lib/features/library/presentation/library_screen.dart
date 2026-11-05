import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/l10n/labels.dart';
import '../../../core/units/number_format.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../equipment/application/equipment_providers.dart';
import '../../equipment/domain/equipment.dart';
import '../../exercises/application/exercise_providers.dart';
import '../../exercises/domain/exercise.dart';
import '../../exercises/presentation/exercise_row.dart';
import '../../organization/application/organization_providers.dart';
import '../../organization/domain/organization.dart';
import '../../organization/presentation/organization_sheets.dart';

enum LibrarySegment { exercises, equipment, collections }

/// Library tab: the exercise library (search, categories, filters, sort), the user's equipment
/// and their collections.
class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  final _search = TextEditingController();
  LibrarySegment _segment = LibrarySegment.exercises;
  ExerciseQuery _query = const ExerciseQuery();
  String? _categoryId;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// Tags deleted since they were chosen drop out of the filter.
  Set<String> _liveTagIds(List<ExerciseTag>? tags) =>
      tags == null ? _query.tagIds : _query.tagIds.intersection({for (final t in tags) t.id});

  ExerciseQuery _effectiveQuery(Set<String> tagIds) => _query.copyWith(categoryIds: {?_categoryId}, tagIds: tagIds);

  int _activeFilters(Set<String> tagIds) =>
      _query.muscleIds.length + _query.equipmentKindIds.length + tagIds.length + (_query.includeArchived ? 1 : 0);

  Future<void> _newExercise([String? name]) async {
    final id = await context.push<String>(Routes.exerciseNew, extra: name);
    if (id != null && mounted) await context.push<void>(Routes.exercisePath(id));
  }

  Future<void> _openFilters(ExerciseTaxonomy taxonomy) => showSwSheet<void>(
        context: context,
        title: AppLocalizations.of(context).libraryFilters,
        builder: (context) => _FilterSheet(
          taxonomy: taxonomy,
          initial: _query,
          onChanged: (q) => setState(() => _query = q),
        ),
      );

  Future<void> _newCollection() async {
    final id = await createCollectionFlow(context, ref.read(organizationRepositoryProvider));
    if (id != null && mounted) await context.push<void>(Routes.collectionPath(id));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SwScrollPage(
      title: l.libraryTitle,
      actions: [
        SwIconButton(
          icon: LucideIcons.plus,
          semanticLabel: switch (_segment) {
            LibrarySegment.exercises => l.libraryNewExercise,
            LibrarySegment.equipment => l.libraryNewEquipment,
            LibrarySegment.collections => l.collectionNew,
          },
          onPressed: switch (_segment) {
            LibrarySegment.exercises => _newExercise,
            LibrarySegment.equipment => () => context.push<String>(Routes.equipmentNew),
            LibrarySegment.collections => _newCollection,
          },
        ),
        const SizedBox(width: SwSpace.xs),
      ],
      slivers: [
        SliverToBoxAdapter(
          child: SwGutter(
            top: SwSpace.md,
            child: SwSegmented<LibrarySegment>(
              segments: [
                (LibrarySegment.exercises, l.libraryExercises),
                (LibrarySegment.equipment, l.libraryEquipment),
                (LibrarySegment.collections, l.collectionsTitle),
              ],
              value: _segment,
              onChanged: (s) => setState(() => _segment = s),
            ),
          ),
        ),
        ...switch (_segment) {
          LibrarySegment.exercises => _exerciseSlivers(l),
          LibrarySegment.equipment => _equipmentSlivers(l),
          LibrarySegment.collections => _collectionSlivers(l),
        },
      ],
    );
  }

  List<Widget> _exerciseSlivers(AppLocalizations l) {
    final taxonomy = ref.watch(exerciseTaxonomyProvider).value;
    final tagIds = _liveTagIds(ref.watch(tagsProvider).value);
    final list = ref.watch(libraryExercisesProvider(_effectiveQuery(tagIds)));
    final sort = ref.watch(librarySortProvider);
    final activeFilters = _activeFilters(tagIds);
    final pinned = ref.watch(pinnedIdsProvider).value ?? const [];
    final favorites = ref.watch(favoriteIdsProvider).value ?? const {};
    final sw = context.sw;
    return [
      SliverToBoxAdapter(
        child: SwGutter(
          top: SwSpace.md,
          child: SwSearchField(
            controller: _search,
            hint: l.searchExercisesHint,
            clearLabel: l.actionClear,
            onChanged: (v) => setState(() => _query = _query.copyWith(text: v)),
          ),
        ),
      ),
      if (taxonomy != null)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: SwSpace.xs),
            child: SizedBox(
              height: SwSize.touch,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: SwSpace.gutter),
                children: [
                  for (final c in taxonomy.categories)
                    Padding(
                      padding: const EdgeInsets.only(right: SwSpace.sm),
                      child: SwChip(
                        label: c.name,
                        selected: _categoryId == c.id,
                        onChanged: (on) => setState(() => _categoryId = on ? c.id : null),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(SwSpace.gutter, 0, SwSpace.sm, SwSpace.xs),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  list.value == null ? '' : l.libraryResultCount(list.value!.length),
                  style: sw.text.caption.copyWith(color: sw.colors.muted),
                ),
              ),
              MergeSemantics(
                child: Semantics(
                  label: l.librarySortLabel,
                  child: SwButton(
                    label: librarySortShortName(l, sort),
                    icon: LucideIcons.arrowUpDown,
                    variant: SwButtonVariant.ghost,
                    size: SwButtonSize.compact,
                    onPressed: () => showLibrarySortSheet(context, ref, sort),
                  ),
                ),
              ),
              SwButton(
                label: activeFilters == 0 ? l.libraryFilters : l.libraryFiltersActive(activeFilters),
                icon: LucideIcons.slidersHorizontal,
                variant: SwButtonVariant.ghost,
                size: SwButtonSize.compact,
                onPressed: taxonomy == null ? null : () => _openFilters(taxonomy),
              ),
            ],
          ),
        ),
      ),
      ...list.when(
        loading: () => [
          SliverToBoxAdapter(
            child: SwGutter(child: Semantics(label: l.loadingLabel, child: const SwSkeleton(width: double.infinity, height: 56))),
          ),
        ],
        error: (_, _) => [SliverToBoxAdapter(child: SwGutter(child: SwErrorBlock(message: l.genericError)))],
        data: (items) => items.isEmpty
            ? [
                SliverToBoxAdapter(
                  child: SwGutter(
                    child: SwCard(
                      padding: EdgeInsets.zero,
                      child: SwEmptyState(
                        title: l.libraryNoMatchesTitle,
                        message: l.libraryNoMatchesMessage,
                        actionLabel: _query.text.trim().isEmpty ? l.libraryNewExercise : l.pickerCreate(_query.text.trim()),
                        actionIcon: LucideIcons.plus,
                        onAction: () => _newExercise(_query.text.trim().isEmpty ? null : _query.text.trim()),
                      ),
                    ),
                  ),
                ),
              ]
            : [
                _CardSliver(
                  child: SliverList.separated(
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SwDivider(),
                    itemBuilder: (context, i) => ExerciseRow(
                      exercise: items[i],
                      taxonomy: taxonomy,
                      pinned: pinned.contains(items[i].id),
                      favorite: favorites.contains(items[i].id),
                      onTap: () => context.push<void>(Routes.exercisePath(items[i].id)),
                    ),
                  ),
                ),
              ],
      ),
    ];
  }

  List<Widget> _equipmentSlivers(AppLocalizations l) {
    final items = ref.watch(equipmentListProvider(false));
    final taxonomy = ref.watch(exerciseTaxonomyProvider).value;
    final gyms = {for (final g in ref.watch(gymsProvider).value ?? const <Gym>[]) g.id: g.name};
    return [
      const SliverToBoxAdapter(child: SizedBox(height: SwSpace.md)),
      ...items.when(
        loading: () => [const SliverToBoxAdapter(child: SwGutter(child: SwSkeleton(width: double.infinity, height: 56)))],
        error: (_, _) => [SliverToBoxAdapter(child: SwGutter(child: SwErrorBlock(message: l.genericError)))],
        data: (list) => list.isEmpty
            ? [
                SliverToBoxAdapter(
                  child: SwGutter(
                    child: SwCard(
                      padding: EdgeInsets.zero,
                      child: SwEmptyState(
                        title: l.libraryEquipmentEmptyTitle,
                        message: l.libraryEquipmentEmptyMessage,
                        actionLabel: l.libraryNewEquipment,
                        actionIcon: LucideIcons.plus,
                        onAction: () => context.push<String>(Routes.equipmentNew),
                      ),
                    ),
                  ),
                ),
              ]
            : [
                _CardSliver(
                  child: SliverList.separated(
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SwDivider(),
                    itemBuilder: (context, i) {
                      final e = list[i];
                      return SwListRow(
                        title: e.name,
                        subtitle: equipmentMeta(l, e, kindName: taxonomy?.equipmentKind(e.equipmentKindId)?.name, gymName: gyms[e.gymId]),
                        onTap: () => context.push<String>(Routes.equipmentPath(e.id)),
                      );
                    },
                  ),
                ),
              ],
      ),
    ];
  }

  List<Widget> _collectionSlivers(AppLocalizations l) {
    final items = ref.watch(collectionsProvider);
    final faint = context.sw.colors.faint;
    return [
      const SliverToBoxAdapter(child: SizedBox(height: SwSpace.md)),
      ...items.when(
        loading: () => [const SliverToBoxAdapter(child: SwGutter(child: SwSkeleton(width: double.infinity, height: 56)))],
        error: (_, _) => [SliverToBoxAdapter(child: SwGutter(child: SwErrorBlock(message: l.genericError)))],
        data: (list) => list.isEmpty
            ? [
                SliverToBoxAdapter(
                  child: SwGutter(
                    child: SwCard(
                      padding: EdgeInsets.zero,
                      child: SwEmptyState(
                        title: l.collectionsEmptyTitle,
                        message: l.collectionsEmptyMessage,
                        actionLabel: l.collectionNew,
                        actionIcon: LucideIcons.plus,
                        onAction: _newCollection,
                      ),
                    ),
                  ),
                ),
              ]
            : [
                _CardSliver(
                  child: SliverList.separated(
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SwDivider(),
                    itemBuilder: (context, i) => SwListRow(
                      title: list[i].name,
                      subtitle: l.collectionCount(list[i].count),
                      trailing: Icon(LucideIcons.chevronRight, size: SwSize.icon, color: faint),
                      onTap: () => context.push<void>(Routes.collectionPath(list[i].id)),
                    ),
                  ),
                ),
              ],
      ),
    ];
  }
}

/// "Machine · kg · step 2.5 · City gym".
String equipmentMeta(AppLocalizations l, EquipmentItem e, {String? kindName, String? gymName}) => [
      kindName,
      e.loadUnit?.label(l),
      if (e.increment != null) '± ${formatLogNumber(e.increment!)}',
      gymName,
    ].whereType<String>().join(' · ');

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

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.taxonomy, required this.initial, required this.onChanged});

  final ExerciseTaxonomy taxonomy;
  final ExerciseQuery initial;
  final ValueChanged<ExerciseQuery> onChanged;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late ExerciseQuery _q = widget.initial;

  void _set(ExerciseQuery q) {
    setState(() => _q = q);
    widget.onChanged(q);
  }

  Set<String> _toggle(Set<String> s, String id, bool on) => on ? {...s, id} : ({...s}..remove(id));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final t = widget.taxonomy;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(SwSpace.gutter, 0, SwSpace.gutter, SwSpace.xl + MediaQuery.paddingOf(context).bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.libraryFilterMuscles, style: sw.text.label.copyWith(color: sw.colors.muted)),
          const SizedBox(height: SwSpace.xs),
          Wrap(
            spacing: SwSpace.sm,
            children: [
              for (final m in t.muscles)
                SwChip(
                  label: m.name,
                  selected: _q.muscleIds.contains(m.id),
                  onChanged: (on) => _set(_q.copyWith(muscleIds: _toggle(_q.muscleIds, m.id, on))),
                ),
            ],
          ),
          const SizedBox(height: SwSpace.lg),
          Text(l.libraryFilterEquipment, style: sw.text.label.copyWith(color: sw.colors.muted)),
          const SizedBox(height: SwSpace.xs),
          Wrap(
            spacing: SwSpace.sm,
            children: [
              for (final k in t.equipmentKinds)
                SwChip(
                  label: k.name,
                  selected: _q.equipmentKindIds.contains(k.id),
                  onChanged: (on) => _set(_q.copyWith(equipmentKindIds: _toggle(_q.equipmentKindIds, k.id, on))),
                ),
            ],
          ),
          const SizedBox(height: SwSpace.lg),
          Consumer(
            builder: (context, ref, _) {
              final tags = ref.watch(tagsProvider).value ?? const <ExerciseTag>[];
              if (tags.isEmpty) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(l.tagsTitle, style: sw.text.label.copyWith(color: sw.colors.muted))),
                      SwButton(
                        label: l.tagManage,
                        variant: SwButtonVariant.ghost,
                        size: SwButtonSize.compact,
                        onPressed: () {
                          final router = GoRouter.of(context);
                          Navigator.of(context).pop();
                          router.push<void>(Routes.tags);
                        },
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: SwSpace.sm,
                    children: [
                      for (final tag in tags)
                        SwChip(
                          label: tag.name,
                          selected: _q.tagIds.contains(tag.id),
                          onChanged: (on) => _set(_q.copyWith(tagIds: _toggle(_q.tagIds, tag.id, on))),
                        ),
                    ],
                  ),
                  const SizedBox(height: SwSpace.lg),
                ],
              );
            },
          ),
          Wrap(
            children: [
              SwChip(
                label: l.libraryShowArchived,
                icon: LucideIcons.archive,
                selected: _q.includeArchived,
                onChanged: (on) => _set(_q.copyWith(includeArchived: on)),
              ),
            ],
          ),
          const SizedBox(height: SwSpace.xl),
          Row(
            children: [
              Expanded(
                child: SwButton(
                  label: l.actionClearFilters,
                  variant: SwButtonVariant.secondary,
                  onPressed: _q.hasFilters || _q.includeArchived ? () => _set(ExerciseQuery(text: _q.text)) : null,
                ),
              ),
              const SizedBox(width: SwSpace.md),
              Expanded(child: SwButton(label: l.actionDone, onPressed: () => Navigator.of(context).pop())),
            ],
          ),
        ],
      ),
    );
  }
}
