import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../progress/presentation/progress_format.dart';
import '../../settings/domain/settings.dart';
import '../domain/insight.dart';
import 'insight_format.dart';
import 'mini_chart.dart';

/// How insights read for the current user: language, display unit and today.
InsightFormat insightFormat(BuildContext context, WidgetRef ref) => InsightFormat(
      AppLocalizations.of(context),
      displayUnit((ref.watch(settingsProvider).value ?? const Settings()).defaultUnit),
      ref.watch(clockProvider).now(),
    );

/// One insight: title, a line of facts, its figure, "Why am I seeing this?" and Dismiss (or Show
/// again, for a dismissed one). Tapping the text of an insight about one exercise opens its
/// progress.
class InsightCard extends ConsumerWidget {
  const InsightCard({super.key, required this.insight, this.dismissed = false});

  final Insight insight;
  final bool dismissed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final f = insightFormat(context, ref);
    final title = insightTitle(insight, f);
    final body = insightBody(insight, f);
    final exerciseId = insight.exerciseId;

    Widget text = Padding(
      padding: const EdgeInsets.fromLTRB(SwSpace.lg, SwSpace.lg, SwSpace.lg, SwSpace.xs),
      child: Row(
        children: [
          MiniChartView(chart: insightChart(insight)),
          const SizedBox(width: SwSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: sw.text.subheading, maxLines: 2, overflow: TextOverflow.ellipsis),
                if (body.isNotEmpty) ...[
                  const SizedBox(height: SwSpace.xxs),
                  Text(
                    body,
                    style: sw.text.caption.copyWith(color: sw.colors.muted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
    if (exerciseId != null) {
      text = SwPressable(
        onTap: () => context.push(Routes.exerciseProgressPath(exerciseId)),
        borderRadius: SwRadius.lgAll,
        pressedScale: 0.99,
        semanticLabel: l.insightOpenProgress(insight.exerciseName ?? title),
        child: text,
      );
    }

    return SwCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          text,
          Padding(
            padding: const EdgeInsets.only(right: SwSpace.xs, bottom: SwSpace.xs),
            child: Row(
              children: [
                Flexible(
                  child: SwButton(
                    label: l.insightWhy,
                    variant: SwButtonVariant.ghost,
                    size: SwButtonSize.compact,
                    onPressed: () => showInsightWhy(context, insight),
                  ),
                ),
                const Spacer(),
                SwButton(
                  label: dismissed ? l.insightRestore : l.insightDismiss,
                  variant: SwButtonVariant.ghost,
                  size: SwButtonSize.compact,
                  onPressed: () => dismissed ? restoreInsight(ref, insight) : dismissInsight(context, ref, insight),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Hides [insight] until its data changes, with Undo.
void dismissInsight(BuildContext context, WidgetRef ref, Insight insight) {
  final repo = ref.read(insightsRepositoryProvider);
  repo.dismiss(insight);
  final l = AppLocalizations.of(context);
  SwToast.show(
    context,
    message: l.insightDismissedToast,
    actionLabel: l.actionUndo,
    onAction: () => repo.restore(insight.key),
  );
}

void restoreInsight(WidgetRef ref, Insight insight) => ref.read(insightsRepositoryProvider).restore(insight.key);

/// "Why am I seeing this?": the rule with its thresholds in words, then the rows it looked at.
Future<void> showInsightWhy(BuildContext context, Insight insight) => showSwSheet<void>(
      context: context,
      title: AppLocalizations.of(context).insightWhy,
      builder: (_) => _WhySheet(insight: insight),
    );

class _WhySheet extends ConsumerWidget {
  const _WhySheet({required this.insight});

  final Insight insight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final f = insightFormat(context, ref);
    final sections = insightEvidence(insight, f);
    final heading = sw.text.label.copyWith(color: sw.colors.muted);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(SwSpace.gutter, 0, SwSpace.gutter, SwSpace.xxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(insightTitle(insight, f), style: sw.text.bodyStrong),
          const SizedBox(height: SwSpace.md),
          MiniChartView(chart: insightChart(insight), width: double.infinity, height: 72),
          const SizedBox(height: SwSpace.lg),
          Semantics(header: true, child: Text(l.insightRuleTitle, style: heading)),
          const SizedBox(height: SwSpace.xs),
          Text(insightRule(insight, f), style: sw.text.body),
          const SizedBox(height: SwSpace.lg),
          Semantics(header: true, child: Text(l.insightDataTitle, style: heading)),
          for (final s in sections) _EvidenceTable(section: s),
          const SizedBox(height: SwSpace.lg),
          Text(l.insightFootnote, style: sw.text.caption.copyWith(color: sw.colors.faint)),
        ],
      ),
    );
  }
}

/// A compact table: label (and detail) on the left, the figure right-aligned in tabular numerals.
class _EvidenceTable extends StatelessWidget {
  const _EvidenceTable({required this.section});

  final EvidenceSection section;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (section.title != null)
          Padding(
            padding: const EdgeInsets.only(top: SwSpace.md, bottom: SwSpace.xxs),
            child: Text(section.title!, style: sw.text.bodyStrong),
          )
        else
          const SizedBox(height: SwSpace.sm),
        for (final (i, r) in section.rows.indexed) ...[
          if (i > 0) const SwDivider(indent: 0),
          Semantics(
            container: true,
            label: [r.label, ?r.detail, r.value].join(', '),
            child: ExcludeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: SwSpace.xs),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(r.label, style: sw.text.body),
                          if (r.detail != null)
                            Text(r.detail!, style: sw.text.numberS.copyWith(color: sw.colors.muted)),
                        ],
                      ),
                    ),
                    const SizedBox(width: SwSpace.md),
                    Flexible(
                      child: Text(
                        r.value,
                        textAlign: TextAlign.right,
                        style: sw.text.numberS.copyWith(color: r.emphasis ? sw.colors.accent : sw.colors.ink),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
        if (section.note != null)
          Padding(
            padding: const EdgeInsets.only(top: SwSpace.xs),
            child: Text(section.note!, style: sw.text.caption.copyWith(color: sw.colors.muted)),
          ),
      ],
    );
  }
}
