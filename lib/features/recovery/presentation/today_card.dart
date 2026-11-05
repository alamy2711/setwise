import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../exercises/application/exercise_providers.dart';
import '../application/recovery_providers.dart';
import 'checkin_sheet.dart';
import 'recovery_format.dart';

/// Train tab: today's check-in in one line, or a prompt to check in. Comes with its own gutter.
class RecoveryTodayCard extends ConsumerWidget {
  const RecoveryTodayCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final day = dayKey(ref.watch(clockProvider).now());
    final checkin = ref.watch(checkinForDayProvider(day));
    final taxonomy = ref.watch(exerciseTaxonomyProvider).value;

    final Widget card = switch (checkin) {
      AsyncData(value: final c?) => () {
          final summary = checkinSummary(c, taxonomy, l);
          return SwCard(
            onTap: () => showCheckinSheet(context, day: day, existing: c),
            semanticLabel: l.checkinTodaySemantics(summary),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l.checkinToday, style: sw.text.caption.copyWith(color: sw.colors.muted)),
                const SizedBox(height: SwSpace.xxs),
                Text(summary, style: sw.text.body, maxLines: 2, overflow: TextOverflow.ellipsis),
              ],
            ),
          );
        }(),
      AsyncData() => SwCard(
          padding: const EdgeInsets.fromLTRB(SwSpace.lg, SwSpace.sm, SwSpace.sm, SwSpace.sm),
          child: Row(
            children: [
              Expanded(child: Text(l.checkinPrompt, style: sw.text.body)),
              const SizedBox(width: SwSpace.md),
              SwButton(
                label: l.checkinAction,
                variant: SwButtonVariant.secondary,
                size: SwButtonSize.compact,
                onPressed: () => showCheckinSheet(context, day: day),
              ),
            ],
          ),
        ),
      _ => const SizedBox.shrink(),
    };
    return SwGutter(top: SwSpace.md, child: card);
  }
}
