/// One workout as the home-screen widget needs it: the workout in progress or the last finished
/// one (D24).
class WidgetWorkout {
  const WidgetWorkout({
    this.title,
    this.categoryNames = const [],
    required this.startedAt,
    this.endedAt,
    required this.utcOffsetMinutes,
    required this.completedSets,
  });

  /// The user's own title, if any.
  final String? title;

  /// Names of the categories trained, most-trained first, for the automatic title.
  final List<String> categoryNames;
  final DateTime startedAt;
  final DateTime? endedAt;
  final int utcOffsetMinutes;
  final int completedSets;
}

/// What the widget is built from. Both are null before the first workout.
class HomeWidgetData {
  const HomeWidgetData({this.active, this.last});

  final WidgetWorkout? active;
  final WidgetWorkout? last;
}

enum HomeWidgetState { active, last, empty }

/// The keys the native widget reads (android/.../SetwiseWidgetProvider.kt). All values are
/// strings, so a key never changes type between versions.
abstract final class HomeWidgetKeys {
  static const state = 'setwise_state';
  static const label = 'setwise_label';
  static const title = 'setwise_title';
  static const detail = 'setwise_detail';
  static const button = 'setwise_button';
  static const buttonDescription = 'setwise_button_description';
  static const description = 'setwise_description';
  static const startedAt = 'setwise_started_at';
}

/// Everything the widget shows, already formatted and translated. The native side only places
/// it, and draws the elapsed time itself from [startedAt].
class HomeWidgetSnapshot {
  const HomeWidgetSnapshot({
    required this.state,
    required this.label,
    required this.title,
    required this.detail,
    required this.button,
    required this.buttonDescription,
    required this.description,
    this.startedAt,
  });

  final HomeWidgetState state;

  /// "In progress", "Last workout", or empty (no label) before the first workout.
  final String label;
  final String title;

  /// "8 sets" beside the live time, or "Tue 3 Nov · 12 sets · 48 min".
  final String detail;
  final String button;

  /// What TalkBack says for the button and for the whole widget.
  final String buttonDescription;
  final String description;

  /// When the workout in progress started; the widget's Chronometer counts from it.
  final DateTime? startedAt;

  Map<String, String> toWidgetData() => {
        HomeWidgetKeys.state: state.name,
        HomeWidgetKeys.label: label,
        HomeWidgetKeys.title: title,
        HomeWidgetKeys.detail: detail,
        HomeWidgetKeys.button: button,
        HomeWidgetKeys.buttonDescription: buttonDescription,
        HomeWidgetKeys.description: description,
        HomeWidgetKeys.startedAt: startedAt?.millisecondsSinceEpoch.toString() ?? '',
      };
}

/// Where a tap on the widget asks to go. The native side sends `setwise://widget/<name>`.
enum HomeWidgetLaunch {
  /// The button: start a workout, or resume the one in progress.
  workout,

  /// Anywhere else on the widget: open the app on Train.
  open;

  static HomeWidgetLaunch? fromUri(Uri? uri) {
    if (uri == null || uri.scheme != 'setwise' || uri.host != 'widget') return null;
    return switch (uri.path) {
      '/workout' => workout,
      '/open' => open,
      _ => null,
    };
  }
}
