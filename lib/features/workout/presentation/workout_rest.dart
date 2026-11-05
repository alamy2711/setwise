import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/design_system/components/workout_controls.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/notifications/rest_notifications.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/workout_actions.dart';
import '../domain/workout.dart';
import 'workout_format.dart';
import 'workout_sheets.dart';

/// The rest countdown at the thumb. Its end time is stored with the session (D7), so it survives
/// the app being killed; only this widget ticks every quarter second. Takes no space when no rest
/// is running.
class WorkoutRest extends ConsumerStatefulWidget {
  const WorkoutRest({super.key, required this.session});

  final WorkoutSession session;

  @override
  ConsumerState<WorkoutRest> createState() => _WorkoutRestState();
}

class _WorkoutRestState extends ConsumerState<WorkoutRest> with WidgetsBindingObserver {
  Timer? _tick;
  bool _resumed = true;

  /// The end time already handled, so a slow database round trip can't announce it twice.
  DateTime? _handledEnd;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tick = Timer.periodic(const Duration(milliseconds: 250), (_) => _onTick());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tick?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _resumed = state == AppLifecycleState.resumed;

  DateTime? get _ends => widget.session.restTimerEndsAt;

  void _onTick() {
    final ends = _ends;
    if (ends == null || !mounted) return;
    final now = ref.read(clockProvider).now();
    if (!now.isBefore(ends)) {
      if (_handledEnd == ends) return;
      _handledEnd = ends;
      // Rest is over while we're watching: say so here. In the background the notification does.
      if (_resumed) {
        unawaited(HapticFeedback.heavyImpact());
        SwToast.show(context, message: AppLocalizations.of(context).restOver, tone: SwToastTone.positive);
        unawaited(ref.read(restNotificationsProvider).cancel());
      }
      unawaited(ref.read(workoutRepositoryProvider).clearRestTimer(widget.session.id));
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final ends = _ends;
    final now = ref.watch(clockProvider).now();
    final remaining = ends?.difference(now);
    final visible = remaining != null && remaining > Duration.zero;
    final total = widget.session.restTimerTotal ?? const Duration(seconds: 90);
    final actions = ref.read(workoutActionsProvider);
    final text = restNotificationText(l);

    return AnimatedSize(
      duration: SwMotion.duration(context, SwMotion.base),
      curve: SwMotion.emphasized,
      alignment: Alignment.topCenter,
      child: !visible
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(top: SwSpace.sm),
              child: SwRestPanel(
                clock: formatClock(remaining + const Duration(milliseconds: 999)),
                fraction: total.inMilliseconds == 0 ? 0 : remaining.inMilliseconds / total.inMilliseconds,
                labels: SwRestLabels(rest: l.restLabel, less: l.restLess, more: l.restMore, skip: l.restSkip),
                onLess: () => actions.adjustRest(widget.session, const Duration(seconds: -15), text),
                onMore: () => actions.adjustRest(widget.session, const Duration(seconds: 15), text),
                onSkip: () => actions.skipRest(widget.session.id),
              ),
            ),
    );
  }
}
