import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../organization/domain/organization.dart';
import '../application/exercise_providers.dart';
import '../domain/exercise.dart';
import 'exercise_filters.dart';
import 'exercise_row.dart';

/// What the picker returns: an exercise, or a request to create one with the typed name.
sealed class PickerResult {
  const PickerResult();
}

class PickedExercise extends PickerResult {
  const PickedExercise(this.exerciseId);

  final String exerciseId;
}

class CreateExerciseRequest extends PickerResult {
  const CreateExerciseRequest(this.name);

  final String name;
}

/// The smart exercise picker: one sheet, search and picture filters at the top, then pinned →
/// favourites → often → recent → all (ROADMAP Phase 2.3). One tap on a row picks it. Exercises
/// in [exclude] are hidden.
Future<PickerResult?> showExercisePicker(
  BuildContext context, {
  String? title,
  Set<String> exclude = const {},
}) {
  return showSwSheet<PickerResult>(
    context: context,
    title: title ?? AppLocalizations.of(context).pickerTitle,
    expand: true,
    builder: (_) => ExercisePicker(exclude: exclude),
  );
}

/// The picker with a tick on every row: returns the ticked exercises in the order they were
/// ticked, or a single [CreateExerciseRequest].
Future<List<PickerResult>?> showExercisePickerMulti(
  BuildContext context, {
  String? title,
  Set<String> exclude = const {},
}) {
  return showSwSheet<List<PickerResult>>(
    context: context,
    title: title ?? AppLocalizations.of(context).pickerTitle,
    expand: true,
    builder: (_) => ExercisePicker(exclude: exclude, multi: true),
  );
}

class ExercisePicker extends ConsumerStatefulWidget {
  const ExercisePicker({super.key, this.exclude = const {}, this.multi = false});

  final Set<String> exclude;
  final bool multi;

  @override
  ConsumerState<ExercisePicker> createState() => _ExercisePickerState();
}

class _ExercisePickerState extends ConsumerState<ExercisePicker> {
  final _search = TextEditingController();
  String _text = '';
  String? _categoryId;
  Set<String> _kinds = const {};
  final List<String> _picked = [];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _create(String name) {
    final result = CreateExerciseRequest(name);
    Navigator.of(context).pop(widget.multi ? <PickerResult>[result] : result);
  }

  void _tap(String id) {
    if (!widget.multi) {
      Navigator.of(context).pop(PickedExercise(id));
      return;
    }
    setState(() => _picked.contains(id) ? _picked.remove(id) : _picked.add(id));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final query = ExerciseQuery(text: _text, categoryIds: {?_categoryId}, equipmentKindIds: _kinds);
    final exercises = ref.watch(exercisesProvider(query));
    final taxonomy = ref.watch(exerciseTaxonomyProvider).value;
    final pinned = ref.watch(pinnedIdsProvider).value ?? const [];
    final favorites = ref.watch(favoriteIdsProvider).value ?? const {};
    final usage = ref.watch(exerciseUsageProvider).value ?? const [];
    final bottom = MediaQuery.paddingOf(context).bottom;

    return Stack(
      children: [
        Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(SwSpace.gutter, SwSpace.xs, SwSpace.gutter, SwSpace.xs),
              child: SwSearchField(
                controller: _search,
                hint: l.searchExercisesHint,
                clearLabel: l.actionClear,
                onChanged: (v) => setState(() => _text = v),
              ),
            ),
            if (taxonomy != null) ...[
              CategoryChipRow(
                categories: taxonomy.categories,
                selected: _categoryId,
                onChanged: (id) => setState(() => _categoryId = id),
              ),
              const SizedBox(height: SwSpace.xs),
              EquipmentChipRow(
                kinds: taxonomy.equipmentKinds,
                selected: _kinds,
                onChanged: (ids) => setState(() => _kinds = ids),
              ),
            ],
            Expanded(
              child: exercises.when(
                loading: () => const SizedBox.shrink(),
                error: (e, _) => SwErrorBlock(message: l.genericError),
                data: (all) {
                  final visible = [for (final e in all) if (!widget.exclude.contains(e.id)) e];
                  final groups = buildPickerGroups(
                    all: visible,
                    pinnedIds: pinned,
                    favoriteIds: favorites,
                    usage: usage,
                    query: _text,
                  );
                  final typed = _text.trim();
                  return CustomScrollView(
                    slivers: [
                      if (visible.isEmpty && typed.isNotEmpty)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(SwSpace.gutter, SwSpace.lg, SwSpace.gutter, SwSpace.sm),
                            child: Text(l.pickerNoResults(typed), style: sw.text.body.copyWith(color: sw.colors.muted)),
                          ),
                        ),
                      for (final g in groups) ...[
                        SliverToBoxAdapter(child: _GroupHeader(title: _sectionTitle(l, g.section))),
                        SliverFixedExtentList.builder(
                          itemExtent: ExerciseRow.extent,
                          itemCount: g.exercises.length,
                          itemBuilder: (context, i) {
                            final e = g.exercises[i];
                            return ExerciseRow(
                              exercise: e,
                              taxonomy: taxonomy,
                              pinned: pinned.contains(e.id),
                              favorite: favorites.contains(e.id),
                              selected: widget.multi ? _picked.contains(e.id) : null,
                              trailing: const _AddMark(),
                              onTap: () => _tap(e.id),
                            );
                          },
                        ),
                      ],
                      if (typed.isNotEmpty)
                        SliverToBoxAdapter(
                          child: SwGutter(
                            top: SwSpace.md,
                            child: SwButton(
                              label: l.pickerCreate(typed),
                              icon: SwIcons.plus,
                              variant: SwButtonVariant.secondary,
                              expand: true,
                              onPressed: () => _create(typed),
                            ),
                          ),
                        ),
                      SliverToBoxAdapter(
                        child: SizedBox(
                          height: SwSpace.x3 + bottom + (_picked.isEmpty ? 0 : SwSize.button + SwSpace.lg),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
        if (widget.multi && _picked.isNotEmpty)
          Positioned(
            left: SwSpace.gutter,
            right: SwSpace.gutter,
            bottom: SwSpace.lg + bottom,
            child: SwButton(
              label: l.libraryV2PickerAdd(_picked.length),
              icon: SwIcons.plus,
              variant: SwButtonVariant.accent,
              expand: true,
              onPressed: () => Navigator.of(context).pop([for (final id in _picked) PickedExercise(id)]),
            ),
          ),
      ],
    );
  }

  String _sectionTitle(AppLocalizations l, PickerSection s) => switch (s) {
        PickerSection.pinned => l.pickerPinned,
        PickerSection.favorites => l.pickerFavorites,
        PickerSection.frequent => l.pickerFrequent,
        PickerSection.recent => l.pickerRecent,
        PickerSection.all => l.pickerAll,
        PickerSection.results => l.pickerResults,
      };
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    return Padding(
      padding: const EdgeInsets.fromLTRB(SwSpace.gutter, SwSpace.lg, SwSpace.gutter, SwSpace.xs),
      child: Semantics(header: true, child: Text(title, style: sw.text.label.copyWith(color: sw.colors.muted))),
    );
  }
}

/// The "+" at the end of a picker row: one tap adds.
class _AddMark extends StatelessWidget {
  const _AddMark();

  @override
  Widget build(BuildContext context) {
    final c = context.sw.colors;
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(color: c.raised, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: SwIcon(SwIcons.plus, size: SwSize.iconSmall + 2, color: c.accent),
    );
  }
}
