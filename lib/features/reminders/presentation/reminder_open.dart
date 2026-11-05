import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/time/clock.dart';
import '../../recovery/presentation/checkin_sheet.dart';
import '../domain/reminders.dart';

/// Opens what a tapped reminder points to: Train for a workout reminder, and Train with today's
/// check-in sheet for a check-in reminder (just Train when today's check-in already exists, since
/// the Train card shows it).
///
/// Bootstrap installs this as `reminderOpenerProvider`. It goes through [routerProvider], so it
/// works on a warm tap and on a cold start alike.
Future<void> openReminderTarget(Ref ref, ReminderKind kind) async {
  final router = ref.read(routerProvider);
  router.go(Routes.train);
  if (kind != ReminderKind.checkin) return;

  final day = dayKey(ref.read(clockProvider).now());
  final existing = await ref.read(recoveryRepositoryProvider).watchDay(day).first;
  if (existing != null) return;
  // Let Train build first, so the sheet opens above it.
  await WidgetsBinding.instance.endOfFrame;
  final context = router.routerDelegate.navigatorKey.currentContext;
  if (context == null || !context.mounted) return;
  await showCheckinSheet(context, day: day);
}
