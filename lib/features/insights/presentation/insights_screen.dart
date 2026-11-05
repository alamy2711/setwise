import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/insights_providers.dart';
import '../domain/insight.dart';
import 'insight_card.dart';

/// Every current insight, each with "Why am I seeing this?" and Dismiss (`/insights`). Dismissed
/// insights stay one tap away under "Show dismissed", so nothing is lost.
class InsightsScreen extends ConsumerStatefulWidget {
  const InsightsScreen({super.key});

  @override
  ConsumerState<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends ConsumerState<InsightsScreen> {
  bool _showDismissed = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final enabled = ref.watch(settingsProvider).value?.insightsEnabled;
    final lists = ref.watch(insightsProvider);

    List<Widget> cards(List<Insight> list, {bool dismissed = false}) => [
          for (final (i, insight) in list.indexed)
            SliverToBoxAdapter(
              child: SwGutter(
                top: i == 0 ? 0 : SwSpace.sm,
                child: InsightCard(key: ValueKey(insight.key), insight: insight, dismissed: dismissed),
              ),
            ),
        ];

    Widget block(Widget child) => SliverToBoxAdapter(child: SwGutter(top: SwSpace.lg, child: child));

    return Scaffold(
      backgroundColor: sw.colors.ground,
      body: SwScrollPage(
        title: l.insightsTitle,
        leading: SwIconButton(icon: LucideIcons.arrowLeft, semanticLabel: l.actionBack, onPressed: () => context.pop()),
        slivers: [
          if (enabled == false)
            block(SwCard(
              padding: EdgeInsets.zero,
              child: SwEmptyState(
                title: l.insightOffTitle,
                message: l.insightOffMessage,
                actionLabel: l.insightOpenSettings,
                onAction: () => context.push(Routes.settings),
              ),
            ))
          else
            ...switch (lists) {
              AsyncValue(value: final v?) => [
                  if (v.current.isEmpty)
                    block(SwCard(
                      padding: EdgeInsets.zero,
                      child: SwEmptyState(title: l.insightEmptyTitle, message: l.insightEmptyMessage),
                    ))
                  else ...[
                    const SliverToBoxAdapter(child: SizedBox(height: SwSpace.lg)),
                    ...cards(v.current),
                  ],
                  if (v.dismissed.isNotEmpty) ...[
                    SliverToBoxAdapter(
                      child: SwGutter(
                        top: SwSpace.lg,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: SwButton(
                            label: _showDismissed ? l.insightHideDismissed : l.insightShowDismissed(v.dismissed.length),
                            variant: SwButtonVariant.secondary,
                            size: SwButtonSize.compact,
                            onPressed: () => setState(() => _showDismissed = !_showDismissed),
                          ),
                        ),
                      ),
                    ),
                    if (_showDismissed) ...[
                      SliverToBoxAdapter(child: SwSectionHeader(title: l.insightDismissedTitle)),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(SwSpace.gutter, 0, SwSpace.gutter, SwSpace.sm),
                          child: Text(l.insightDismissedHelp, style: sw.text.caption.copyWith(color: sw.colors.muted)),
                        ),
                      ),
                      ...cards(v.dismissed, dismissed: true),
                    ],
                  ],
                ],
              AsyncError() => [block(SwErrorBlock(message: l.genericError))],
              _ => [
                  block(Semantics(label: l.loadingLabel, child: const SwSkeleton(width: double.infinity, height: 120))),
                ],
            },
        ],
      ),
    );
  }
}
