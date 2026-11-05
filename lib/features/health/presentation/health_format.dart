import 'package:intl/intl.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/health.dart';

/// One sentence on what stops Health Connect from working.
String healthProblemText(HealthProblem p, AppLocalizations l) => switch (p) {
      HealthProblem.permissionMissing => l.healthProblemPermission,
      HealthProblem.notInstalled => l.healthProblemNotInstalled,
      HealthProblem.needsUpdate => l.healthProblemNeedsUpdate,
      HealthProblem.unsupported => l.healthProblemUnsupported,
      HealthProblem.failed => l.healthProblemFailed,
    };

/// "Last synced 5 min ago", "Last synced 3 hours ago", "Last synced 2 Nov", or "Not synced yet".
String healthLastSyncText(int? lastSyncMs, DateTime now, AppLocalizations l) {
  if (lastSyncMs == null) return l.healthStatusNever;
  final at = DateTime.fromMillisecondsSinceEpoch(lastSyncMs);
  final ago = now.difference(at);
  if (ago.inMinutes < 1) return l.healthStatusJustNow;
  if (ago.inHours < 1) return l.healthStatusMinutes(ago.inMinutes);
  if (ago.inHours < 24) return l.healthStatusHours(ago.inHours);
  return l.healthStatusDate(DateFormat.MMMd(l.localeName).format(at));
}

/// A step count with grouping: "8,432".
String formatSteps(num steps, AppLocalizations l) => NumberFormat.decimalPattern(l.localeName).format(steps.round());
