import 'package:intl/intl.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../workout/presentation/workout_format.dart';
import '../domain/home_widget_snapshot.dart';

/// What the widget shows for [data]: the workout in progress if there is one, else the last
/// finished workout, else a first-run line. Pure, so it is tested without the platform.
///
/// Nothing relative to [now] is written ("today", "5 min in"): the widget keeps the text until
/// the app runs again. The date is absolute and the live time is the widget's own Chronometer.
HomeWidgetSnapshot buildHomeWidgetSnapshot(HomeWidgetData data, AppLocalizations l, {required DateTime now}) {
  final active = data.active;
  if (active != null) {
    final title = _title(active, l);
    final sets = l.homeWidgetSets(active.completedSets);
    final started = formatTime(sessionLocalStart(active.startedAt, active.utcOffsetMinutes), l);
    return HomeWidgetSnapshot(
      state: HomeWidgetState.active,
      label: l.homeWidgetInProgress,
      title: title,
      detail: sets,
      button: l.workoutResume,
      buttonDescription: l.homeWidgetResumeDescription,
      description: l.homeWidgetActiveSummary(title, started, sets),
      startedAt: active.startedAt,
    );
  }
  final last = data.last;
  if (last != null) {
    final title = _title(last, l);
    final local = sessionLocalStart(last.startedAt, last.utcOffsetMinutes);
    final date = DateFormat(local.year == now.year ? 'EEE d MMM' : 'EEE d MMM y', l.localeName).format(local);
    final sets = l.homeWidgetSets(last.completedSets);
    final ended = last.endedAt;
    final parts = [date, sets, if (ended != null) l.historyMinutes(ended.difference(last.startedAt).inMinutes)];
    return HomeWidgetSnapshot(
      state: HomeWidgetState.last,
      label: l.homeWidgetLastWorkout,
      title: title,
      detail: parts.join(' · '),
      button: l.startWorkout,
      buttonDescription: l.homeWidgetStartDescription,
      description: l.homeWidgetLastSummary(title, parts.join(', ')),
    );
  }
  return HomeWidgetSnapshot(
    state: HomeWidgetState.empty,
    label: '',
    title: l.homeWidgetEmptyTitle,
    detail: l.homeWidgetEmptyDetail,
    button: l.startWorkout,
    buttonDescription: l.homeWidgetStartDescription,
    description: l.homeWidgetEmptySummary,
  );
}

/// The category names stand in for ids with no taxonomy: [sessionTitle] then uses them as they
/// are, and its wording ("Chest and back") stays in one place.
String _title(WidgetWorkout w, AppLocalizations l) => sessionTitle(w.title, w.categoryNames, null, l);
