import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/time/clock.dart';
import '../../progress/application/progress_providers.dart';
import '../domain/insight.dart';
import '../domain/insight_rules.dart';

/// Changes when a check-in is saved or deleted, so the sleep rule re-runs.
final insightCheckinsVersionProvider =
    StreamProvider<String>((ref) => ref.watch(insightsRepositoryProvider).watchCheckinsVersion());

/// Dismissed insight key → fingerprint.
final insightDismissalsProvider =
    StreamProvider<Map<String, String>>((ref) => ref.watch(insightsRepositoryProvider).watchDismissals());

/// Every insight the rules find today, in their documented order, before dismissals. Recomputed
/// when finished workouts (D14), check-ins, the e1RM formula or the insights setting change; empty
/// when insights are off, without loading anything.
final allInsightsProvider = FutureProvider.autoDispose<List<Insight>>((ref) async {
  final enabled = await ref.watch(settingsProvider.selectAsync((s) => s.insightsEnabled));
  if (!enabled) return const [];
  await ref.watch(analyticsVersionProvider.future);
  await ref.watch(insightCheckinsVersionProvider.future);
  final formula = ref.watch(e1rmFormulaProvider);
  final snapshot = await ref.watch(insightsRepositoryProvider).loadSnapshot(
        today: ref.watch(clockProvider).now(),
        formula: formula,
      );
  return computeInsights(snapshot);
});

typedef InsightLists = ({List<Insight> current, List<Insight> dismissed});

/// The insights to show and the ones dismissed with their current fingerprint. Dismissing only
/// re-splits the list; the snapshot isn't loaded again.
final insightsProvider = FutureProvider.autoDispose<InsightLists>((ref) async {
  final all = await ref.watch(allInsightsProvider.future);
  final dismissed = await ref.watch(insightDismissalsProvider.future);
  return splitDismissed(all, dismissed);
});
