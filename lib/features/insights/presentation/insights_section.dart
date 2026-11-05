import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/insights_providers.dart';
import 'insight_card.dart';

/// Progress → Overview: the top insights as a row of cards to swipe through, with a link to all of
/// them. Nothing at all when insights are off, still loading, or there are none: Progress gets no
/// empty state for them.
class InsightsSection extends ConsumerWidget {
  const InsightsSection({super.key});

  /// Cards shown here; the rest are on the Insights screen.
  static const shown = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lists = ref.watch(insightsProvider).value;
    if (lists == null || lists.current.isEmpty) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final current = lists.current.take(shown).toList();
    // The link also leads to dismissed insights, so they can be shown again.
    final more = lists.current.length > shown || lists.dismissed.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwSectionHeader(
          title: l.insightsTitle,
          actionLabel: more ? l.insightAll : null,
          onAction: more ? () => context.push(Routes.insights) : null,
        ),
        LayoutBuilder(
          builder: (context, c) {
            // One card fills the width; with more, the next one peeks in from the edge.
            final single = current.length == 1;
            final width = single ? c.maxWidth - 2 * SwSpace.gutter : c.maxWidth - 2 * SwSpace.gutter - 40;
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: SwSpace.gutter),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, insight) in current.indexed) ...[
                      if (i > 0) const SizedBox(width: SwSpace.sm),
                      SizedBox(width: width, child: InsightCard(key: ValueKey(insight.key), insight: insight)),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
