import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/router.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/time/clock.dart';
import '../../../core/utils/text_normalize.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../body/presentation/body_view.dart';
import '../../workout/presentation/workout_format.dart';
import '../application/progress_providers.dart';
import '../domain/analytics.dart';
import 'overview_view.dart';

enum _Tab { overview, exercises, body }

/// Progress tab: an overview of a period (totals, consistency, muscles, records), the list of
/// exercises you've logged, each opening its own progress, and the body (measurements, photos,
/// recovery).
class ProgressScreen extends ConsumerStatefulWidget {
  const ProgressScreen({super.key});

  @override
  ConsumerState<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends ConsumerState<ProgressScreen> {
  _Tab _tab = _Tab.overview;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final trained = ref.watch(trainedExercisesProvider);
    final hasHistory = trained.value?.isNotEmpty;

    return SwScrollPage(
      title: l.progressTitle,
      slivers: [
        SliverToBoxAdapter(
          child: SwGutter(
            top: SwSpace.sm,
            child: SwSegmented<_Tab>(
              segments: [
                (_Tab.overview, l.progressOverview),
                (_Tab.exercises, l.progressExercises),
                (_Tab.body, l.bodySegment),
              ],
              value: _tab,
              onChanged: (t) => setState(() => _tab = t),
            ),
          ),
        ),
        // Body works from day one; the workout views explain themselves until there's history.
        if (_tab == _Tab.body)
          const BodySlivers()
        else if (hasHistory == false)
          SliverToBoxAdapter(
            child: SwGutter(
              top: SwSpace.lg,
              child: SwCard(
                padding: EdgeInsets.zero,
                child: SwEmptyState(title: l.progressEmptyTitle, message: l.progressEmptyMessage),
              ),
            ),
          )
        else if (_tab == _Tab.overview)
          const OverviewSlivers()
        else
          ..._exercises(context, l, trained),
      ],
    );
  }

  List<Widget> _exercises(BuildContext context, AppLocalizations l, AsyncValue<List<TrainedExercise>> trained) {
    final sw = context.sw;
    final now = ref.watch(clockProvider).now();
    final all = trained.value ?? const <TrainedExercise>[];
    final q = normalizeForSearch(_query);
    final shown = q.isEmpty ? all : [for (final e in all) if (normalizeForSearch(e.name).contains(q)) e];
    return [
      SliverToBoxAdapter(
        child: SwGutter(
          top: SwSpace.md,
          child: SwSearchField(
            hint: l.progressSearchHint,
            clearLabel: l.actionClear,
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
      ),
      if (trained.hasError)
        SliverToBoxAdapter(child: SwGutter(top: SwSpace.md, child: SwErrorBlock(message: l.genericError)))
      else if (shown.isEmpty && trained.hasValue)
        SliverToBoxAdapter(
          child: SwGutter(
            top: SwSpace.md,
            child: Text(
              all.isEmpty ? l.progressExercisesEmpty : l.progressExercisesNoMatch(_query.trim()),
              style: sw.text.body.copyWith(color: sw.colors.muted),
            ),
          ),
        )
      else
        SliverToBoxAdapter(
          child: SwGutter(
            top: SwSpace.md,
            child: SwCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < shown.length; i++) ...[
                    if (i > 0) const SwDivider(),
                    SwListRow(
                      title: shown[i].name,
                      subtitle: '${l.progressWorkoutsCount(shown[i].sessions)} · '
                          '${l.progressLastTrained(formatShortDate(shown[i].lastLocal, now, l))}',
                      trailing: Icon(LucideIcons.chevronRight, size: SwSize.icon, color: sw.colors.faint),
                      onTap: () => context.push(Routes.exerciseProgressPath(shown[i].exerciseId)),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
    ];
  }
}
