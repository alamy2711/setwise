import 'package:flutter/widgets.dart';

/// Spacing on a 4 pt base.
abstract final class SwSpace {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double x3 = 32;
  static const double x4 = 40;
  static const double x5 = 56;

  /// Screen side margin.
  static const double gutter = 16;
}

/// Radius, soft family. Nested radii step down.
abstract final class SwRadius {
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 22;
  static const double xl = 28;
  static const double full = 999;

  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgAll = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius fullAll = BorderRadius.all(Radius.circular(full));
  static const BorderRadius sheetTop = BorderRadius.vertical(top: Radius.circular(xl));
}

/// Component dimensions.
abstract final class SwSize {
  /// Minimum touch target.
  static const double touch = 48;
  static const double button = 56;
  static const double buttonCompact = 44;
  static const double field = 48;
  static const double chip = 36;
  static const double icon = 22;
  static const double iconSmall = 16;
  static const double navBar = 64;
  static const double setRow = 56;
  static const double completeToggle = 40;
  static const double focusRing = 2;
}

/// Motion tokens. Use [SwMotion.duration] so reduced-motion settings are honoured.
abstract final class SwMotion {
  static const Duration fast = Duration(milliseconds: 120);
  static const Duration base = Duration(milliseconds: 200);
  static const Duration slow = Duration(milliseconds: 320);

  static const Curve standard = Curves.easeOutCubic;
  static const Curve emphasized = Cubic(0.2, 0, 0, 1);
  static const Curve exit = Curves.easeInCubic;

  /// Returns [d], or zero when the platform asks for reduced motion.
  static Duration duration(BuildContext context, Duration d) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return reduce ? Duration.zero : d;
  }
}

/// Shadows exist only for things that float (sheets, dialogs, toasts, menus).
abstract final class SwElevation {
  static const List<BoxShadow> floatingLight = [
    BoxShadow(color: Color(0x1A000000), blurRadius: 28, offset: Offset(0, 10)),
    BoxShadow(color: Color(0x0D000000), blurRadius: 4, offset: Offset(0, 1)),
  ];

  /// Dark mode separates floating layers by tone, not shadow.
  static const List<BoxShadow> floatingDark = [];
}
