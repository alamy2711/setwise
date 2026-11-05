import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../organization/domain/organization.dart';
import '../application/exercise_providers.dart';
import '../domain/exercise.dart';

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

/// The smart exercise picker: one sheet, search at the top, then pinned → favourites → often →
/// recent → all (ROADMAP Phase 2.3). Exercises in [exclude] are hidden.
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

class ExercisePicker extends ConsumerStatefulWidget {
  const ExercisePicker({super.key, this.exclude = const {}});

  final Set<String> exclude;

  @override
  ConsumerState<ExercisePicker> createState() => _ExercisePickerState();
}

class _ExercisePickerState extends ConsumerState<ExercisePicker> {
  final _search = TextEditingController();
  String _text = '';
  String? _categoryId;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final query = ExerciseQuery(text: _text, categoryIds: {?_categoryId});
    final exercises = ref.watch(exercisesProvider(query));
    final taxonomy = ref.watch(exerciseTaxonomyProvider).value;
    final pinned = ref.watch(pinnedIdsProvider).value ?? const [];
    final favorites = ref.watch(favoriteIdsProvider).value ?? const {};
    final usage = ref.watch(exerciseUsageProvider).value ?? const [];

    return Column(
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
        if (taxonomy != null)
          SizedBox(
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
                    SliverToBoxAdapter(child: SwSectionHeader(title: _sectionTitle(l, g.section))),
                    SliverList.builder(
                      itemCount: g.exercises.length,
                      itemBuilder: (context, i) => _PickerRow(
                        exercise: g.exercises[i],
                        meta: _meta(taxonomy, g.exercises[i]),
                        pinned: pinned.contains(g.exercises[i].id),
                        favorite: favorites.contains(g.exercises[i].id),
                        onTap: () => Navigator.of(context).pop(PickedExercise(g.exercises[i].id)),
                      ),
                    ),
                  ],
                  if (typed.isNotEmpty)
                    SliverToBoxAdapter(
                      child: SwGutter(
                        top: SwSpace.md,
                        child: SwButton(
                          label: l.pickerCreate(typed),
                          icon: LucideIcons.plus,
                          variant: SwButtonVariant.secondary,
                          expand: true,
                          onPressed: () => Navigator.of(context).pop(CreateExerciseRequest(typed)),
                        ),
                      ),
                    ),
                  SliverToBoxAdapter(child: SizedBox(height: SwSpace.x3 + MediaQuery.paddingOf(context).bottom)),
                ],
              );
            },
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

/// "Chest · Barbell" for a row's meta line.
String? _meta(ExerciseTaxonomy? t, Exercise e) {
  if (t == null) return null;
  final parts = [
    t.category(e.categoryId)?.name,
    t.equipmentKind(e.equipmentKindId)?.name,
  ].whereType<String>();
  return parts.isEmpty ? null : parts.join(' · ');
}

class _PickerRow extends StatelessWidget {
  const _PickerRow({
    required this.exercise,
    required this.meta,
    required this.pinned,
    required this.favorite,
    required this.onTap,
  });

  final Exercise exercise;
  final String? meta;
  final bool pinned;
  final bool favorite;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final faint = context.sw.colors.faint;
    return SwListRow(
      title: exercise.displayName,
      subtitle: meta,
      onTap: onTap,
      trailing: pinned || favorite
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (pinned) Icon(LucideIcons.pin, size: SwSize.iconSmall, color: faint),
                if (pinned && favorite) const SizedBox(width: SwSpace.xs),
                if (favorite) Icon(LucideIcons.star, size: SwSize.iconSmall, color: faint),
              ],
            )
          : null,
    );
  }
}
