import 'package:flutter/widgets.dart';
import 'package:hugeicons/hugeicons.dart';

/// An icon's drawing: SVG elements on a 24-unit grid, in hugeicons' format. Hugeicons' stroke
/// rounded set (MIT) and Setwise's own icons share it, so they render through one widget.
typedef SwIconData = List<List<dynamic>>;

/// Every icon the app uses, in one place.
///
/// Most come from hugeicons' stroke rounded set. Gym things it doesn't draw are Setwise's own, made
/// to its rules: a 24 grid, 1.5 stroke, round caps and joins, rounded corners
/// (`SwIcons.barbell`, `ezBar`, `smithMachine`, `bands`, `pullupBar`, `weightStack`, `plate`,
/// `dropSet`, `superset`, `restTimer`, `backspace`).
abstract final class SwIcons {
  // Actions and navigation (hugeicons).
  static const SwIconData plus = HugeIcons.strokeRoundedAdd01;
  static const SwIconData chevronRight = HugeIcons.strokeRoundedArrowRight01;
  static const SwIconData arrowLeft = HugeIcons.strokeRoundedArrowLeft02;
  static const SwIconData trash2 = HugeIcons.strokeRoundedDelete02;
  static const SwIconData ellipsis = HugeIcons.strokeRoundedMoreHorizontal;
  static const SwIconData pencil = HugeIcons.strokeRoundedPencilEdit02;
  static const SwIconData pin = HugeIcons.strokeRoundedPin;
  static const SwIconData stickyNote = HugeIcons.strokeRoundedStickyNote01;
  static const SwIconData check = HugeIcons.strokeRoundedTick02;
  static const SwIconData x = HugeIcons.strokeRoundedCancel01;
  static const SwIconData arrowUp = HugeIcons.strokeRoundedArrowUp02;
  static const SwIconData arrowDown = HugeIcons.strokeRoundedArrowDown02;
  static const SwIconData archiveRestore = HugeIcons.strokeRoundedArchiveArrowUp;
  static const SwIconData archive = HugeIcons.strokeRoundedArchive02;
  static const SwIconData play = HugeIcons.strokeRoundedPlay;
  static const SwIconData chevronDown = HugeIcons.strokeRoundedArrowDown01;
  static const SwIconData star = HugeIcons.strokeRoundedStar;
  static const SwIconData link = HugeIcons.strokeRoundedLink01;
  static const SwIconData timer = HugeIcons.strokeRoundedTimer02;
  static const SwIconData camera = HugeIcons.strokeRoundedCamera01;
  static const SwIconData unlink = HugeIcons.strokeRoundedUnlink01;
  static const SwIconData timerReset = HugeIcons.strokeRoundedTimerReset;
  static const SwIconData settings2 = HugeIcons.strokeRoundedSettings02;
  static const SwIconData minus = HugeIcons.strokeRoundedRemove01;
  static const SwIconData layoutTemplate = HugeIcons.strokeRoundedLayoutTemplate;
  static const SwIconData folderPlus = HugeIcons.strokeRoundedFolderAdd;
  static const SwIconData ellipsisVertical = HugeIcons.strokeRoundedMoreVertical;
  static const SwIconData copy = HugeIcons.strokeRoundedCopy01;
  static const SwIconData columns2 = HugeIcons.strokeRoundedLayout2Column;
  static const SwIconData clock = HugeIcons.strokeRoundedClock01;
  static const SwIconData circleAlert = HugeIcons.strokeRoundedAlertCircle;
  static const SwIconData chartLine = HugeIcons.strokeRoundedChartLineData01;
  static const SwIconData undo2 = HugeIcons.strokeRoundedUndo02;
  static const SwIconData tags = HugeIcons.strokeRoundedTag01;
  static const SwIconData slidersHorizontal = HugeIcons.strokeRoundedFilterHorizontal;
  static const SwIconData share = HugeIcons.strokeRoundedShare08;
  static const SwIconData settings = HugeIcons.strokeRoundedSettings01;
  static const SwIconData search = HugeIcons.strokeRoundedSearch01;
  static const SwIconData refreshCw = HugeIcons.strokeRoundedRefresh;
  static const SwIconData notebookPen = HugeIcons.strokeRoundedNoteEdit;
  static const SwIconData listMinus = HugeIcons.strokeRoundedRemove01;
  static const SwIconData libraryBig = HugeIcons.strokeRoundedBooks02;
  static const SwIconData info = HugeIcons.strokeRoundedInformationCircle;
  static const SwIconData images = HugeIcons.strokeRoundedAlbum02;
  static const SwIconData imageOff = HugeIcons.strokeRoundedImageNotFound01;
  static const SwIconData folderInput = HugeIcons.strokeRoundedFolderImport;
  static const SwIconData eraser = HugeIcons.strokeRoundedEraser;
  static const SwIconData dumbbell = HugeIcons.strokeRoundedDumbbell01;
  static const SwIconData copyPlus = HugeIcons.strokeRoundedCopyPlus;
  static const SwIconData chevronsLeftRight = HugeIcons.strokeRoundedArrowHorizontal;
  static const SwIconData chevronLeft = HugeIcons.strokeRoundedArrowLeft01;
  static const SwIconData calendarDays = HugeIcons.strokeRoundedCalendar03;
  static const SwIconData arrowUpDown = HugeIcons.strokeRoundedArrowUpDown;

  // Tabs, equipment and body (hugeicons).
  static const SwIconData home = HugeIcons.strokeRoundedHome09;
  static const SwIconData history = HugeIcons.strokeRoundedCalendar03;
  static const SwIconData progress = HugeIcons.strokeRoundedChartIncrease;
  static const SwIconData library = HugeIcons.strokeRoundedBooks02;
  static const SwIconData kettlebell = HugeIcons.strokeRoundedKettlebell;
  static const SwIconData cable = HugeIcons.strokeRoundedPulley;
  static const SwIconData machine = HugeIcons.strokeRoundedEquipmentChestPress;
  static const SwIconData bodyweight = HugeIcons.strokeRoundedWorkoutGymnastics;
  static const SwIconData dumbbellAlt = HugeIcons.strokeRoundedDumbbell02;
  static const SwIconData record = HugeIcons.strokeRoundedMedal01;
  static const SwIconData fire = HugeIcons.strokeRoundedFire;
  static const SwIconData sleep = HugeIcons.strokeRoundedSleeping;
  static const SwIconData steps = HugeIcons.strokeRoundedFootprints;
  static const SwIconData scale = HugeIcons.strokeRoundedWeightScale;
  static const SwIconData pause = HugeIcons.strokeRoundedPause;
  static const SwIconData notification = HugeIcons.strokeRoundedNotification03;
  static const SwIconData phone = HugeIcons.strokeRoundedSmartPhone01;
  static const SwIconData heart = HugeIcons.strokeRoundedFavouriteCircle;
  /// Energy in check-ins.
  static const SwIconData energy = HugeIcons.strokeRoundedFlash;

  // Setwise's own.
  /// The number pad's backspace key.
  static const SwIconData delete = backspace;

  static const SwIconData backspace = [
    ['path', {'d': 'M9.6 5H19a2 2 0 0 1 2 2v10a2 2 0 0 1-2 2H9.6a2 2 0 0 1-1.49-.67l-4.48-5a2 2 0 0 1 0-2.66l4.48-5A2 2 0 0 1 9.6 5Z', 'key': '0', 'stroke': 'currentColor', 'strokeWidth': '1.5', 'strokeLinecap': 'round', 'strokeLinejoin': 'round'}],
    ['path', {'d': 'M12.5 9.5l5 5M17.5 9.5l-5 5', 'key': '1', 'stroke': 'currentColor', 'strokeWidth': '1.5', 'strokeLinecap': 'round', 'strokeLinejoin': 'round'}],
  ];

  static const SwIconData barbell = [
    ['path', {'d': 'M6.75 12h10.5', 'key': '0', 'stroke': 'currentColor', 'strokeWidth': '1.5', 'strokeLinecap': 'round', 'strokeLinejoin': 'round'}],
    ['rect', {'x': '4.25', 'y': '6.5', 'width': '2.5', 'height': '11', 'rx': '1.25', 'key': '1', 'stroke': 'currentColor', 'strokeWidth': '1.5'}],
    ['rect', {'x': '17.25', 'y': '6.5', 'width': '2.5', 'height': '11', 'rx': '1.25', 'key': '2', 'stroke': 'currentColor', 'strokeWidth': '1.5'}],
    ['path', {'d': 'M4.25 9.25H3.5a1.25 1.25 0 0 0-1.25 1.25v3a1.25 1.25 0 0 0 1.25 1.25h.75M19.75 9.25h.75a1.25 1.25 0 0 1 1.25 1.25v3a1.25 1.25 0 0 1-1.25 1.25h-.75', 'key': '3', 'stroke': 'currentColor', 'strokeWidth': '1.5', 'strokeLinecap': 'round', 'strokeLinejoin': 'round'}],
  ];

  static const SwIconData ezBar = [
    ['path', {'d': 'M6.75 12h1.5l1.25-1.75L11 13.25 12 12l1 1.25 1.5-3L15.75 12h1.5', 'key': '0', 'stroke': 'currentColor', 'strokeWidth': '1.5', 'strokeLinecap': 'round', 'strokeLinejoin': 'round'}],
    ['rect', {'x': '4.25', 'y': '6.5', 'width': '2.5', 'height': '11', 'rx': '1.25', 'key': '1', 'stroke': 'currentColor', 'strokeWidth': '1.5'}],
    ['rect', {'x': '17.25', 'y': '6.5', 'width': '2.5', 'height': '11', 'rx': '1.25', 'key': '2', 'stroke': 'currentColor', 'strokeWidth': '1.5'}],
  ];

  static const SwIconData smithMachine = [
    ['path', {'d': 'M4.5 3v18M19.5 3v18M2.75 21h3.5M17.75 21h3.5', 'key': '0', 'stroke': 'currentColor', 'strokeWidth': '1.5', 'strokeLinecap': 'round', 'strokeLinejoin': 'round'}],
    ['path', {'d': 'M4.5 10h15', 'key': '1', 'stroke': 'currentColor', 'strokeWidth': '1.5', 'strokeLinecap': 'round', 'strokeLinejoin': 'round'}],
    ['rect', {'x': '6.75', 'y': '7', 'width': '2', 'height': '6', 'rx': '1', 'key': '2', 'stroke': 'currentColor', 'strokeWidth': '1.5'}],
    ['rect', {'x': '15.25', 'y': '7', 'width': '2', 'height': '6', 'rx': '1', 'key': '3', 'stroke': 'currentColor', 'strokeWidth': '1.5'}],
  ];

  static const SwIconData bands = [
    ['path', {'d': 'M7 8c-2.2 0-4 1.8-4 4s1.8 4 4 4c2.5 0 3.5-1.5 5-4s2.5-4 5-4c2.2 0 4 1.8 4 4s-1.8 4-4 4c-2.5 0-3.5-1.5-5-4S9.5 8 7 8Z', 'key': '0', 'stroke': 'currentColor', 'strokeWidth': '1.5', 'strokeLinecap': 'round', 'strokeLinejoin': 'round'}],
  ];

  static const SwIconData pullupBar = [
    ['path', {'d': 'M2.5 5.5h19M5 3v5M19 3v5', 'key': '0', 'stroke': 'currentColor', 'strokeWidth': '1.5', 'strokeLinecap': 'round', 'strokeLinejoin': 'round'}],
    ['circle', {'cx': '12', 'cy': '11.25', 'r': '1.75', 'key': '1', 'stroke': 'currentColor', 'strokeWidth': '1.5'}],
    ['path', {'d': 'M9 5.5l1.75 4.25M15 5.5l-1.75 4.25M12 13v3.75M12 16.75l-2 3.75M12 16.75l2 3.75', 'key': '2', 'stroke': 'currentColor', 'strokeWidth': '1.5', 'strokeLinecap': 'round', 'strokeLinejoin': 'round'}],
  ];

  static const SwIconData weightStack = [
    ['path', {'d': 'M11 2.75v5', 'key': '0', 'stroke': 'currentColor', 'strokeWidth': '1.5', 'strokeLinecap': 'round', 'strokeLinejoin': 'round'}],
    ['rect', {'x': '4.5', 'y': '7.75', 'width': '13', 'height': '3', 'rx': '1', 'key': '1', 'stroke': 'currentColor', 'strokeWidth': '1.5'}],
    ['rect', {'x': '4.5', 'y': '12', 'width': '13', 'height': '3', 'rx': '1', 'key': '2', 'stroke': 'currentColor', 'strokeWidth': '1.5'}],
    ['rect', {'x': '4.5', 'y': '16.25', 'width': '13', 'height': '3', 'rx': '1', 'key': '3', 'stroke': 'currentColor', 'strokeWidth': '1.5'}],
    ['path', {'d': 'M14.5 13.5h5', 'key': '4', 'stroke': 'currentColor', 'strokeWidth': '1.5', 'strokeLinecap': 'round', 'strokeLinejoin': 'round'}],
    ['circle', {'cx': '20.5', 'cy': '13.5', 'r': '1', 'key': '5', 'stroke': 'currentColor', 'strokeWidth': '1.5'}],
  ];

  static const SwIconData plate = [
    ['circle', {'cx': '12', 'cy': '12', 'r': '9.25', 'key': '0', 'stroke': 'currentColor', 'strokeWidth': '1.5'}],
    ['circle', {'cx': '12', 'cy': '12', 'r': '2.25', 'key': '1', 'stroke': 'currentColor', 'strokeWidth': '1.5'}],
    ['path', {'d': 'M6.75 10.25a5.6 5.6 0 0 1 2.1-3.05M17.25 13.75a5.6 5.6 0 0 1-2.1 3.05', 'key': '2', 'stroke': 'currentColor', 'strokeWidth': '1.5', 'strokeLinecap': 'round', 'strokeLinejoin': 'round'}],
  ];

  static const SwIconData dropSet = [
    ['path', {'d': 'M4.5 5v14M9.5 8.5V19M14.5 12v7M19.5 15.5V19', 'key': '0', 'stroke': 'currentColor', 'strokeWidth': '1.5', 'strokeLinecap': 'round', 'strokeLinejoin': 'round'}],
  ];

  static const SwIconData superset = [
    ['rect', {'x': '3', 'y': '3', 'width': '11', 'height': '11', 'rx': '3', 'key': '0', 'stroke': 'currentColor', 'strokeWidth': '1.5'}],
    ['rect', {'x': '10', 'y': '10', 'width': '11', 'height': '11', 'rx': '3', 'key': '1', 'stroke': 'currentColor', 'strokeWidth': '1.5'}],
  ];

  static const SwIconData restTimer = [
    ['circle', {'cx': '12', 'cy': '13.5', 'r': '7.75', 'key': '0', 'stroke': 'currentColor', 'strokeWidth': '1.5'}],
    ['path', {'d': 'M12 9.5v4l2.5 2.5M10 2.75h4M12 2.75v3', 'key': '1', 'stroke': 'currentColor', 'strokeWidth': '1.5', 'strokeLinecap': 'round', 'strokeLinejoin': 'round'}],
  ];

  /// The icon for an equipment kind id from the bundled dataset.
  static SwIconData forEquipmentKind(String? kind) => switch (kind) {
        'barbell' => barbell,
        'ez_bar' => ezBar,
        'dumbbell' => dumbbell,
        'kettlebell' => kettlebell,
        'cable' => cable,
        'machine' => weightStack,
        'smith_machine' => smithMachine,
        'bands' => bands,
        'bodyweight' => bodyweight,
        'pullup_bar' => pullupBar,
        _ => plate,
      };
}

/// Draws an [SwIconData] in the current colour. Same shape as Flutter's `Icon`.
class SwIcon extends StatelessWidget {
  const SwIcon(this.icon, {super.key, this.size, this.color, this.semanticLabel, this.strokeWidth});

  /// Null draws nothing in the icon's space, like `Icon`.
  final SwIconData? icon;
  final double? size;
  final Color? color;
  final String? semanticLabel;
  final double? strokeWidth;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final s = size ?? theme.size ?? 24;
    final data = icon;
    if (data == null) return SizedBox.square(dimension: s);
    final drawn = HugeIcon(icon: data, size: s, color: color ?? theme.color, strokeWidth: strokeWidth);
    final label = semanticLabel;
    return label == null
        ? ExcludeSemantics(child: drawn)
        : Semantics(label: label, image: true, child: ExcludeSemantics(child: drawn));
  }
}
