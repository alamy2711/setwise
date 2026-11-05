import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/design_system/components/library_body_picker.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/l10n/labels.dart';
import '../../../core/units/number_format.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../equipment/application/equipment_providers.dart';
import '../../equipment/domain/equipment.dart';
import '../../exercises/application/exercise_providers.dart';
import '../../exercises/domain/exercise.dart';
import '../../exercises/presentation/exercise_filters.dart';
import '../../exercises/presentation/exercise_row.dart';
import '../../organization/application/organization_providers.dart';
import '../../organization/domain/organization.dart';
import '../../organization/presentation/collection_cover.dart';
import '../../organization/presentation/organization_sheets.dart';
import '../../../app/providers.dart';

enum LibrarySegment { exercises, equipment, collections }

/// Library tab: the exercise library (search, then filters by picture: categories, equipment and
/// a body map of muscles), the user's equipment and their collections.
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

  ExerciseQuery _effective(ExerciseQuery q, Set<String> tagIds) =>
      q.copyWith(categoryIds: {?_categoryId}, tagIds: tagIds);

  /// What the body button counts: the filters that live in its sheet.
  int _sheetFilters(Set<String> tagIds) => _query.muscleIds.length + tagIds.length + (_query.includeArchived ? 1 : 0);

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
          effective: (q) => _effective(q, _liveTagIds(ref.read(tagsProvider).value)),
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
          icon: SwIcons.plus,
          filled: true,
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
        const SizedBox(width: SwSpace.sm),
      ],
      slivers: [
        SliverToBoxAdapter(
          child: SwGutter(
            top: SwSpace.sm,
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
    final list = ref.watch(libraryExercisesProvider(_effective(_query, tagIds)));
    final sort = ref.watch(librarySortProvider);
    final active = _sheetFilters(tagIds);
    final pinned = ref.watch(pinnedIdsProvider).value ?? const [];
    final favorites = ref.watch(favoriteIdsProvider).value ?? const {};
    final sw = context.sw;
    return [
      SliverToBoxAdapter(
        child: SwGutter(
          top: SwSpace.md,
          child: Row(
            children: [
              Expanded(
                child: SwSearchField(
                  controller: _search,
                  hint: l.searchExercisesHint,
                  clearLabel: l.actionClear,
                  onChanged: (v) => setState(() => _query = _query.copyWith(text: v)),
                ),
              ),
              const SizedBox(width: SwSpace.sm),
              _BodyFilterButton(
                muscles: _query.muscleIds,
                active: active,
                label: active == 0 ? l.libraryFilters : l.libraryFiltersActive(active),
                onTap: taxonomy == null ? null : () => _openFilters(taxonomy),
              ),
            ],
          ),
        ),
      ),
      if (taxonomy != null) ...[
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: SwSpace.sm),
            child: CategoryChipRow(
              categories: taxonomy.categories,
              selected: _categoryId,
              onChanged: (id) => setState(() => _categoryId = id),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: SwSpace.xs),
            child: EquipmentChipRow(
              kinds: taxonomy.equipmentKinds,
              selected: _query.equipmentKindIds,
              onChanged: (ids) => setState(() => _query = _query.copyWith(equipmentKindIds: ids)),
            ),
          ),
        ),
      ],
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(SwSpace.gutter, SwSpace.xs, SwSpace.xs, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  list.value == null ? '' : l.libraryResultCount(list.value!.length),
                  style: sw.text.label.copyWith(color: sw.colors.muted),
                ),
              ),
              MergeSemantics(
                child: Semantics(
                  label: l.librarySortLabel,
                  child: SwButton(
                    label: librarySortShortName(l, sort),
                    icon: SwIcons.arrowUpDown,
                    variant: SwButtonVariant.ghost,
                    size: SwButtonSize.compact,
                    onPressed: () => showLibrarySortSheet(context, ref, sort),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      ...list.when(
        loading: () => [
          SliverToBoxAdapter(
            child: SwGutter(
              child: Semantics(label: l.loadingLabel, child: const SwSkeleton(width: double.infinity, height: 56)),
            ),
          ),
        ],
        error: (_, _) => [SliverToBoxAdapter(child: SwGutter(child: SwErrorBlock(message: l.genericError)))],
        data: (items) => items.isEmpty
            ? [
                SliverToBoxAdapter(
                  child: SwGutter(
                    top: SwSpace.sm,
                    child: SwCard(
                      padding: EdgeInsets.zero,
                      child: SwEmptyState(
                        title: l.libraryNoMatchesTitle,
                        message: l.libraryNoMatchesMessage,
                        actionLabel:
                            _query.text.trim().isEmpty ? l.libraryNewExercise : l.pickerCreate(_query.text.trim()),
                        actionIcon: SwIcons.plus,
                        onAction: () => _newExercise(_query.text.trim().isEmpty ? null : _query.text.trim()),
                      ),
                    ),
                  ),
                ),
              ]
            : [
                SliverFixedExtentList.builder(
                  itemExtent: ExerciseRow.extent,
                  itemCount: items.length,
                  itemBuilder: (context, i) => ExerciseRow(
                    exercise: items[i],
                    taxonomy: taxonomy,
                    pinned: pinned.contains(items[i].id),
                    favorite: favorites.contains(items[i].id),
                    onTap: () => context.push<void>(Routes.exercisePath(items[i].id)),
                  ),
                ),
              ],
      ),
    ];
  }

  List<Widget> _equipmentSlivers(AppLocalizations l) {
    final items = ref.watch(equipmentListProvider(false));
    final gyms = {for (final g in ref.watch(gymsProvider).value ?? const <Gym>[]) g.id: g.name};
    final c = context.sw.colors;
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
                        actionIcon: SwIcons.plus,
                        onAction: () => context.push<String>(Routes.equipmentNew),
                      ),
                    ),
                  ),
                ),
              ]
            : [
                SliverList.builder(
                  itemCount: list.length,
                  itemBuilder: (context, i) {
                    final e = list[i];
                    final meta = equipmentMeta(l, e, gymName: gyms[e.gymId]);
                    return SwListRow(
                      title: e.name,
                      subtitle: meta.isEmpty ? null : meta,
                      padding: const EdgeInsets.symmetric(horizontal: SwSpace.gutter, vertical: SwSpace.sm),
                      leading: Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(color: c.raised, borderRadius: BorderRadius.circular(56 * 0.28)),
                        alignment: Alignment.center,
                        child: SwIcon(SwIcons.forEquipmentKind(e.equipmentKindId), size: 28, color: c.ink),
                      ),
                      onTap: () => context.push<String>(Routes.equipmentPath(e.id)),
                    );
                  },
                ),
              ],
      ),
    ];
  }

  List<Widget> _collectionSlivers(AppLocalizations l) {
    final items = ref.watch(collectionsProvider);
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
                        actionIcon: SwIcons.plus,
                        onAction: _newCollection,
                      ),
                    ),
                  ),
                ),
              ]
            : [
                SliverList.builder(
                  itemCount: list.length,
                  itemBuilder: (context, i) => SwListRow(
                    title: list[i].name,
                    subtitle: l.collectionCount(list[i].count),
                    padding: const EdgeInsets.symmetric(horizontal: SwSpace.gutter, vertical: SwSpace.sm),
                    leading: CollectionCover(collectionId: list[i].id),
                    onTap: () => context.push<void>(Routes.collectionPath(list[i].id)),
                  ),
                ),
              ],
      ),
    ];
  }
}

/// "lb · ± 5 · City gym": what the icon doesn't say. The kind is the icon.
String equipmentMeta(AppLocalizations l, EquipmentItem e, {String? gymName}) => [
      e.loadUnit?.label(l),
      if (e.increment != null) '± ${formatLogNumber(e.increment!)}',
      gymName,
    ].whereType<String>().join(' · ');

/// The muscle filter's button: a small front-and-back figure with the chosen muscles lit, and a
/// count when the sheet's filters are on.
class _BodyFilterButton extends StatelessWidget {
  const _BodyFilterButton({required this.muscles, required this.active, required this.label, required this.onTap});

  final Set<String> muscles;
  final int active;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final c = sw.colors;
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: SwPressable(
        onTap: onTap,
        semanticLabel: label,
        borderRadius: SwRadius.mdAll,
        pressedScale: 0.92,
        child: SizedBox(
          width: SwSize.field + 8,
          height: SwSize.field,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: active > 0 ? c.accentSoft : c.raised,
                    borderRadius: SwRadius.mdAll,
                    border: Border.all(color: active > 0 ? c.accent : const Color(0x00000000), width: 1.5),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
                    child: SwBodyMap(view: BodyMapView.both, primary: muscles),
                  ),
                ),
              ),
              if (active > 0)
                Positioned(
                  right: -4,
                  top: -4,
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 18),
                    height: 18,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(color: c.accent, borderRadius: SwRadius.fullAll),
                    alignment: Alignment.center,
                    child: Text('$active', style: sw.text.numberS.copyWith(color: c.onAccent, fontSize: 11, height: 1)),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Muscles on the figure, tags and archived, with the live result count on the close button.
class _FilterSheet extends ConsumerStatefulWidget {
  const _FilterSheet({required this.taxonomy, required this.initial, required this.effective, required this.onChanged});

  final ExerciseTaxonomy taxonomy;
  final ExerciseQuery initial;

  /// The query the library would run with these sheet filters (adds its category and tags).
  final ExerciseQuery Function(ExerciseQuery) effective;
  final ValueChanged<ExerciseQuery> onChanged;

  @override
  ConsumerState<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends ConsumerState<_FilterSheet> {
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
    final tags = ref.watch(tagsProvider).value ?? const <ExerciseTag>[];
    final count = ref.watch(exercisesProvider(widget.effective(_q))).value?.length;
    final names = [for (final m in t.muscles) if (_q.muscleIds.contains(m.id)) m.name];
    final hasFilters = _q.muscleIds.isNotEmpty || _q.tagIds.isNotEmpty || _q.includeArchived;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(SwSpace.gutter, 0, SwSpace.gutter, SwSpace.lg + MediaQuery.paddingOf(context).bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 300,
            padding: const EdgeInsets.symmetric(vertical: SwSpace.md),
            decoration: BoxDecoration(color: sw.colors.ground, borderRadius: SwRadius.lgAll),
            child: SwBodyPicker(
              muscles: [for (final m in t.muscles) m.id],
              labelOf: (id) => t.muscle(id)?.name ?? id,
              primary: _q.muscleIds,
              onToggle: (id) => _set(_q.copyWith(muscleIds: _toggle(_q.muscleIds, id, !_q.muscleIds.contains(id)))),
            ),
          ),
          const SizedBox(height: SwSpace.sm),
          Text(
            names.isEmpty ? l.libraryV2TapMuscles : names.join(', '),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: names.isEmpty ? sw.text.caption.copyWith(color: sw.colors.faint) : sw.text.label,
          ),
          if (tags.isNotEmpty) ...[
            const SizedBox(height: SwSpace.md),
            Row(
              children: [
                SwIcon(SwIcons.tags, size: SwSize.iconSmall, color: sw.colors.muted),
                const SizedBox(width: SwSpace.sm),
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
          ],
          const SizedBox(height: SwSpace.sm),
          Wrap(
            children: [
              SwChip(
                label: l.libraryShowArchived,
                icon: SwIcons.archive,
                selected: _q.includeArchived,
                onChanged: (on) => _set(_q.copyWith(includeArchived: on)),
              ),
            ],
          ),
          const SizedBox(height: SwSpace.lg),
          Row(
            children: [
              SwButton(
                label: l.actionClearFilters,
                variant: SwButtonVariant.secondary,
                onPressed: hasFilters
                    ? () => _set(ExerciseQuery(text: _q.text, equipmentKindIds: _q.equipmentKindIds))
                    : null,
              ),
              const SizedBox(width: SwSpace.sm),
              Expanded(
                child: SwButton(
                  label: count == null ? l.actionDone : l.libraryV2ShowResults(count),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
