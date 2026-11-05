import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design_system/components/home_components.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../exercises/application/exercise_providers.dart';
import '../../workout/presentation/workout_format.dart';
import '../application/recovery_providers.dart';
import 'checkin_sheet.dart';
import 'recovery_format.dart';

/// Every check-in, newest first. Tap a day to change it.
class CheckinsScreen extends ConsumerWidget {
  const CheckinsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final now = ref.watch(clockProvider).now();
    final today = dayKey(now);
    final checkins = ref.watch(checkinsProvider);
    final taxonomy = ref.watch(exerciseTaxonomyProvider).value;
    void openToday() => showCheckinSheet(
          context,
          day: today,
          existing: checkins.value?.where((c) => c.day == today).firstOrNull,
        );

    return Scaffold(
      backgroundColor: sw.colors.ground,
      body: SwScrollPage(
        title: l.checkinListTitle,
        leading: SwIconButton(icon: SwIcons.arrowLeft, semanticLabel: l.actionBack, onPressed: () => context.pop()),
        actions: [
          SwIconButton(icon: SwIcons.plus, semanticLabel: l.checkinAction, onPressed: openToday),
          const SizedBox(width: SwSpace.xs),
        ],
        slivers: [
          SliverToBoxAdapter(
            child: SwGutter(
              top: SwSpace.lg,
              child: switch (checkins) {
                AsyncData(value: final list) when list.isEmpty => SwCard(
                    padding: EdgeInsets.zero,
                    child: SwEmptyState(
                      title: l.checkinListEmptyTitle,
                      message: l.checkinListEmptyMessage,
                      actionLabel: l.checkinAction,
                      onAction: openToday,
                    ),
                  ),
                AsyncData(value: final list) => SwCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (var i = 0; i < list.length; i++) ...[
                          if (i > 0) const SwDivider(),
                          SwListRow(
                            leading: HomeIconBadge(
                              icon: list[i].energy == null
                                  ? (list[i].isRestDay ? HomeIcons.bed : HomeIcons.moon)
                                  : HomeIcons.energy(list[i].energy!),
                              size: 40,
                              color: sw.colors.accent,
                              background: sw.colors.accentSoft,
                            ),
                            title: formatDay(dayFromKey(list[i].day), now, l),
                            subtitle: checkinSummary(list[i], taxonomy, l),
                            trailing: SwIcon(SwIcons.chevronRight, size: SwSize.icon, color: sw.colors.faint),
                            onTap: () => showCheckinSheet(context, day: list[i].day, existing: list[i]),
                          ),
                        ],
                      ],
                    ),
                  ),
                AsyncError() => SwErrorBlock(message: l.genericError),
                _ => Semantics(label: l.loadingLabel, child: const SwSkeleton(width: double.infinity, height: 120)),
              },
            ),
          ),
        ],
      ),
    );
  }
}
