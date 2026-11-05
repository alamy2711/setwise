import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../tokens/colors.dart';
import '../tokens/metrics.dart';
import '../tokens/typography.dart';

/// Setwise design tokens resolved for one brightness. Read it with `context.sw`.
@immutable
class SetwiseTheme extends ThemeExtension<SetwiseTheme> {
  const SetwiseTheme({required this.colors, required this.text, required this.floatingShadow});

  factory SetwiseTheme.of(SwColors colors) => SetwiseTheme(
        colors: colors,
        text: SwTypography.base.withColor(colors.ink),
        floatingShadow: colors.brightness == Brightness.light
            ? SwElevation.floatingLight
            : SwElevation.floatingDark,
      );

  static final light = SetwiseTheme.of(SwColors.light);
  static final dark = SetwiseTheme.of(SwColors.dark);

  final SwColors colors;
  final SwTypography text;
  final List<BoxShadow> floatingShadow;

  @override
  SetwiseTheme copyWith({SwColors? colors, SwTypography? text, List<BoxShadow>? floatingShadow}) =>
      SetwiseTheme(
        colors: colors ?? this.colors,
        text: text ?? this.text,
        floatingShadow: floatingShadow ?? this.floatingShadow,
      );

  @override
  SetwiseTheme lerp(covariant SetwiseTheme? other, double t) {
    if (other == null) return this;
    return SetwiseTheme(
      colors: colors.lerp(other.colors, t),
      text: text.lerp(other.text, t),
      floatingShadow: t < 0.5 ? floatingShadow : other.floatingShadow,
    );
  }
}

extension SetwiseThemeContext on BuildContext {
  /// The active Setwise tokens.
  SetwiseTheme get sw => Theme.of(this).extension<SetwiseTheme>()!;
}

/// Builds the [ThemeData] that hosts [SetwiseTheme]. Setwise screens use custom components, so
/// this mainly keeps the remaining framework pieces (text selection, scrollbars, the system bars,
/// page transitions) consistent with the brand.
ThemeData buildSetwiseThemeData(SetwiseTheme sw) {
  final c = sw.colors;
  final isLight = c.brightness == Brightness.light;
  final scheme = ColorScheme(
    brightness: c.brightness,
    primary: c.primary,
    onPrimary: c.onPrimary,
    secondary: c.accent,
    onSecondary: c.onAccent,
    error: c.negative,
    onError: c.surface,
    surface: c.surface,
    onSurface: c.ink,
    surfaceContainerHighest: c.raised,
    outline: c.lineStrong,
    outlineVariant: c.line,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: c.brightness,
    colorScheme: scheme,
    fontFamily: kSwFontFamily,
    scaffoldBackgroundColor: c.ground,
    canvasColor: c.ground,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: c.accent,
      selectionColor: c.accent.withValues(alpha: 0.28),
      selectionHandleColor: c.accent,
    ),
    scrollbarTheme: ScrollbarThemeData(
      thumbColor: WidgetStatePropertyAll(c.lineStrong),
      radius: const Radius.circular(SwRadius.full),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {TargetPlatform.android: PredictiveBackPageTransitionsBuilder()},
    ),
    appBarTheme: AppBarTheme(
      systemOverlayStyle: (isLight ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light).copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
      ),
    ),
    extensions: [sw],
  );
}
