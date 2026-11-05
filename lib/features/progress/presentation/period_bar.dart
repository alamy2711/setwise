import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/progress_providers.dart';
import '../domain/period.dart';
import 'progress_format.dart';

/// ‹ March 2026 ▾ ›: steps through periods of the same kind, and opens a sheet to pick another
/// kind, a single day or a date range.
class PeriodBar extends ConsumerWidget {
  const PeriodBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final period = ref.watch(progressPeriodProvider);
    final now = ref.watch(clockProvider).now();
    final today = wallDay(now);
    final controller = ref.read(progressPeriodProvider.notifier);
    final prev = period.previous;
    final next = period.next;
    final canNext = next != null && !next.start!.isAfter(today);
    final label = formatPeriod(period, now, l);

    return Row(
      children: [
        SwIconButton(
          icon: SwIcons.chevronLeft,
          semanticLabel: l.periodPrevious,
          onPressed: prev == null ? null : () => controller.select(prev),
        ),
        const SizedBox(width: SwSpace.xs),
        Expanded(
          child: SwPressable(
            onTap: () => _pick(context, ref),
            borderRadius: SwRadius.fullAll,
            semanticLabel: l.periodChange(label),
            child: Container(
              constraints: const BoxConstraints(minHeight: SwSize.touch),
              padding: const EdgeInsets.symmetric(horizontal: SwSpace.lg),
              decoration: BoxDecoration(color: sw.colors.surface, borderRadius: SwRadius.fullAll),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SwIcon(SwIcons.calendarDays, size: SwSize.iconSmall, color: sw.colors.accent),
                  const SizedBox(width: SwSpace.sm),
                  // Narrow phones shrink "November 2026" rather than cutting it off.
                  Flexible(
                    child: FittedBox(fit: BoxFit.scaleDown, child: Text(label, style: sw.text.heading, maxLines: 1)),
                  ),
                  const SizedBox(width: SwSpace.xs),
                  SwIcon(SwIcons.chevronDown, size: SwSize.iconSmall, color: sw.colors.muted),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: SwSpace.xs),
        SwIconButton(
          icon: SwIcons.chevronRight,
          semanticLabel: l.periodNext,
          onPressed: canNext ? () => controller.select(next) : null,
        ),
      ],
    );
  }

  Future<void> _pick(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final now = ref.read(clockProvider).now();
    final current = ref.read(progressPeriodProvider);
    final controller = ref.read(progressPeriodProvider.notifier);
    final options = <(String, Period?)>[
      (l.periodToday, Period.containing(PeriodKind.day, now)),
      (l.periodWeek, Period.containing(PeriodKind.week, now)),
      (l.periodMonth, Period.containing(PeriodKind.month, now)),
      (l.periodYear, Period.containing(PeriodKind.year, now)),
      (l.periodAllTime, Period.allTime()),
      (l.periodPickDay, null),
      (l.periodCustom, null),
    ];
    final choice = await showSwSheet<int>(
      context: context,
      title: l.periodPickTitle,
      builder: (sheet) => SingleChildScrollView(
        padding: EdgeInsets.only(bottom: SwSpace.lg + MediaQuery.paddingOf(sheet).bottom),
        child: Column(
          children: [
            for (var i = 0; i < options.length; i++)
              SwListRow(
                title: options[i].$1,
                trailing: _isCurrent(i, current, now)
                    ? SwIcon(SwIcons.check, size: SwSize.icon, color: sheet.sw.colors.ink)
                    : null,
                onTap: () => Navigator.of(sheet).pop(i),
              ),
          ],
        ),
      ),
    );
    if (choice == null || !context.mounted) return;
    final preset = options[choice].$2;
    if (preset != null) return controller.select(preset);
    final last = DateTime(now.year, now.month, now.day);
    if (choice == 5) {
      final day = await showDatePicker(
        context: context,
        initialDate: current.start == null || current.start!.isAfter(last) ? last : _local(current.start!),
        firstDate: DateTime(2000),
        lastDate: last,
      );
      if (day != null) controller.select(Period.containing(PeriodKind.day, day));
    } else {
      final range = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2000),
        lastDate: last,
        initialDateRange: current.start == null || current.lastDay!.isAfter(last)
            ? null
            : DateTimeRange(start: _local(current.start!), end: _local(current.lastDay!)),
      );
      if (range != null) controller.select(Period.custom(range.start, range.end));
    }
  }

  static DateTime _local(DateTime wall) => DateTime(wall.year, wall.month, wall.day);

  static bool _isCurrent(int option, Period p, DateTime now) => switch (option) {
        0 => p.kind == PeriodKind.day && p.contains(wallDay(now)),
        1 => p.kind == PeriodKind.week,
        2 => p.kind == PeriodKind.month,
        3 => p.kind == PeriodKind.year,
        4 => p.kind == PeriodKind.all,
        5 => p.kind == PeriodKind.day && !p.contains(wallDay(now)),
        _ => p.kind == PeriodKind.custom,
      };
}
