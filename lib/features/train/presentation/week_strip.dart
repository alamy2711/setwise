import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/router.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/glance_providers.dart';

/// This week as seven days: a plate on each day trained, today ringed, and the week's count.
/// Tapping it opens History.
class WeekStripCard extends ConsumerWidget {
  const WeekStripCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final now = ref.watch(clockProvider).now();
    final days = ref.watch(trainingDaysProvider);
    // MaterialLocalizations counts from Sunday = 0; DateTime weekdays run Monday = 1 to Sunday = 7.
    final first = (MaterialLocalizations.of(context).firstDayOfWeekIndex + 6) % 7 + 1;
    final week = weekOf(now, firstWeekday: first);
    final today = DateTime(now.year, now.month, now.day);
    final count = week.fold(0, (n, d) => n + (days[d]?.length ?? 0));
    final letter = DateFormat('EEEEE', l.localeName);
    final dayName = DateFormat('EEEE', l.localeName);

    return SwCard(
      onTap: () => context.go(Routes.history),
      semanticLabel: l.homeV2WeekSemantics(count),
      padding: const EdgeInsets.fromLTRB(SwSpace.lg, SwSpace.md, SwSpace.lg, SwSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(child: Text(l.homeV2ThisWeek, style: sw.text.subheading.copyWith(color: sw.colors.muted))),
              Text('$count', style: sw.text.numberL.copyWith(color: count > 0 ? sw.colors.accent : sw.colors.faint)),
              const SizedBox(width: SwSpace.xs),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(l.homeV2WorkoutsWord(count), style: sw.text.caption.copyWith(color: sw.colors.muted)),
              ),
            ],
          ),
          const SizedBox(height: SwSpace.md),
          Row(
            children: [
              for (final d in week)
                Expanded(
                  child: Semantics(
                    label: [
                      dayName.format(d),
                      if (d == today) l.historyToday,
                      if (days[d] != null) l.homeV2Trained,
                    ].join(', '),
                    child: ExcludeSemantics(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: _Day(
                          letter: letter.format(d),
                          trained: days[d] != null,
                          today: d == today,
                          future: d.isAfter(today),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({required this.letter, required this.trained, required this.today, required this.future});

  final String letter;
  final bool trained;
  final bool today;
  final bool future;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final c = sw.colors;
    const size = 30.0;
    final Widget disc;
    if (trained) {
      disc = Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: c.accent, shape: BoxShape.circle),
        alignment: Alignment.center,
        child: SwIcon(SwIcons.plate, size: 18, color: c.onAccent),
      );
    } else {
      disc = Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: future ? null : c.raised,
          shape: BoxShape.circle,
          border: future ? Border.all(color: c.line, width: 1.5) : null,
        ),
      );
    }
    return Column(
      children: [
        Text(
          letter,
          style: sw.text.label.copyWith(color: today ? c.accent : c.faint, fontSize: 13),
        ),
        const SizedBox(height: SwSpace.sm),
        Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: today ? c.accent : const Color(0x00000000), width: 2),
          ),
          child: disc,
        ),
      ],
    );
  }
}
