import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design_system/components/progress_visuals.dart';
import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/health_providers.dart';
import '../domain/health.dart';
import 'health_format.dart';

/// Progress → Body: steps from Health Connect (today, the daily average over the last 7 days, and
/// the last 30 days). Read live and never stored (D21). Nothing when sync is off.
class StepsSummaryCard extends ConsumerStatefulWidget {
  const StepsSummaryCard({super.key});

  @override
  ConsumerState<StepsSummaryCard> createState() => _StepsSummaryCardState();
}

class _StepsSummaryCardState extends ConsumerState<StepsSummaryCard> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Steps keep counting while the app is in the background.
    _lifecycle = AppLifecycleListener(onResume: () => ref.invalidate(stepsProvider));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    if (!(ref.watch(settingsProvider).value?.healthEnabled ?? false)) return const SizedBox.shrink();
    final steps = ref.watch(stepsProvider);
    final view = steps.value;
    if (view is StepsOff) return const SizedBox.shrink();

    final muted = sw.text.body.copyWith(color: sw.colors.muted);
    final Widget content = switch (view) {
      null when steps.hasError => SwErrorBlock(
          message: l.healthStepsFailed,
          retryLabel: l.actionRetry,
          onRetry: () => ref.invalidate(stepsProvider),
        ),
      null || StepsOff() => Semantics(
          label: l.loadingLabel,
          child: const SwSkeleton(width: double.infinity, height: 220),
        ),
      StepsBlocked(problem: HealthProblem.failed) => SwErrorBlock(
          message: l.healthStepsFailed,
          retryLabel: l.actionRetry,
          onRetry: () => ref.invalidate(stepsProvider),
        ),
      StepsBlocked(:final problem) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(healthProblemText(problem, l), style: muted),
            const SizedBox(height: SwSpace.md),
            SwButton(
              label: l.healthOpenSettings,
              variant: SwButtonVariant.secondary,
              size: SwButtonSize.compact,
              onPressed: () => context.push(Routes.settings),
            ),
          ],
        ),
      StepsData(:final summary) when summary.isEmpty => Text(l.healthStepsEmpty, style: muted),
      StepsData(:final summary) => _StepsContent(summary: summary),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwSectionHeader(title: l.healthStepsTitle),
        SwGutter(child: SwCard(child: content)),
      ],
    );
  }
}

class _StepsContent extends StatelessWidget {
  const _StepsContent({required this.summary});

  final StepsSummary summary;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final average = summary.weekAverage;
    final today = formatSteps(summary.today, l);
    final averageText = average == null ? l.bodyNoValue : formatSteps(average, l);
    final days = summary.days;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The big number leads; the bars carry the rest.
        Semantics(
          container: true,
          label: '$today ${l.healthStepsToday}, ${l.healthStepsAverage(averageText)}',
          child: ExcludeSemantics(
            child: Row(
              children: [
                const SwIconBadge(icon: SwIcons.steps, size: 48),
                const SizedBox(width: SwSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.end,
                        spacing: SwSpace.sm,
                        children: [
                          Text(today, style: sw.text.numberXL),
                          Padding(
                            padding: const EdgeInsets.only(bottom: SwSpace.xs),
                            child: Text(l.healthStepsToday, style: sw.text.caption.copyWith(color: sw.colors.muted)),
                          ),
                        ],
                      ),
                      Text(l.healthStepsAverage(averageText), style: sw.text.numberS.copyWith(color: sw.colors.muted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: SwSpace.lg),
        SwBarChart(
          height: 112,
          showYAxis: false,
          wholeNumbers: true,
          bars: [
            for (var i = 0; i < days.length; i++)
              SwBarDatum(
                label: DateFormat.MMMEd(l.localeName).format(days[i]),
                value: summary.counts[i].toDouble(),
                axisLabel: DateFormat('d', l.localeName).format(days[i]),
              ),
          ],
          formatY: (v) => formatSteps(v, l),
          highlightIndex: days.length - 1,
          detail: (i) => l.healthStepsCount(formatSteps(summary.counts[i], l)),
          semanticLabel: l.healthStepsChartSemantics(days.length, today, averageText),
        ),
      ],
    );
  }
}
