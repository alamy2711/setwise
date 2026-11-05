import 'package:flutter/painting.dart';
import 'package:flutter/foundation.dart';

/// Semantic colour roles. Components read these; raw hex values live only here.
///
/// See docs/DESIGN.md for the rationale and the contrast checks behind each value.
@immutable
class SwColors {
  const SwColors({
    required this.brightness,
    required this.ground,
    required this.surface,
    required this.raised,
    required this.line,
    required this.lineStrong,
    required this.ink,
    required this.muted,
    required this.faint,
    required this.primary,
    required this.onPrimary,
    required this.accent,
    required this.onAccent,
    required this.accentSoft,
    required this.accentOnInverse,
    required this.positive,
    required this.positiveSoft,
    required this.negative,
    required this.negativeSoft,
    required this.warning,
    required this.warningSoft,
    required this.scrim,
    required this.chartSeries,
    required this.chartMuted,
  });

  final Brightness brightness;

  /// Screen background.
  final Color ground;

  /// Cards and sheets; one tone step from [ground].
  final Color surface;

  /// Inputs, pressed states, secondary buttons.
  final Color raised;

  /// Row rules and dividers.
  final Color line;

  /// Control outlines and focus-free borders.
  final Color lineStrong;

  /// Primary text.
  final Color ink;

  /// Secondary text.
  final Color muted;

  /// Meta text, placeholders and "last time" ghost values.
  final Color faint;

  /// Fill of the main action button.
  final Color primary;
  final Color onPrimary;

  /// Plate orange: data, completion, records and the main action.
  final Color accent;
  final Color onAccent;
  final Color accentSoft;

  /// Accent on an inverse (ink) surface, e.g. a toast's Undo action.
  final Color accentOnInverse;

  final Color positive;
  final Color positiveSoft;
  final Color negative;
  final Color negativeSoft;
  final Color warning;
  final Color warningSoft;

  /// Behind sheets and dialogs.
  final Color scrim;

  /// Categorical chart palette, assigned in this fixed order and never cycled: plate orange (the
  /// accent), teal, violet, magenta, ochre, slate. Each is >= 3:1 on [surface] and [ground].
  /// Checked with the dataviz palette validator: the first four pass every pair (lines can cross
  /// anywhere), and all six pass as neighbours (ring segments, including the wrap-around).
  /// Red and green are left out so a series never reads as [negative] or [positive].
  final List<Color> chartSeries;

  /// De-emphasised data marks, e.g. the bars outside the highlighted period. >= 3:1 on [surface].
  final Color chartMuted;

  static const light = SwColors(
    brightness: Brightness.light,
    ground: Color(0xFFF2F3F5),
    surface: Color(0xFFFFFFFF),
    raised: Color(0xFFE9EBEE),
    line: Color(0xFFE1E3E7),
    lineStrong: Color(0xFFC6CAD0),
    ink: Color(0xFF111316),
    muted: Color(0xFF545A62),
    faint: Color(0xFF626870),
    primary: Color(0xFFC2320A),
    onPrimary: Color(0xFFFFFFFF),
    accent: Color(0xFFC2320A),
    onAccent: Color(0xFFFFFFFF),
    accentSoft: Color(0xFFFFF0EA),
    accentOnInverse: Color(0xFFFF8A5C),
    positive: Color(0xFF1B7246),
    positiveSoft: Color(0xFFDCF5E6),
    negative: Color(0xFFB4232A),
    negativeSoft: Color(0xFFFCE9E8),
    warning: Color(0xFF92400E),
    warningSoft: Color(0xFFFFF6E0),
    scrim: Color(0x66000000),
    chartSeries: [
      Color(0xFFC2320A),
      Color(0xFF0B968A),
      Color(0xFF8B5CF6),
      Color(0xFFC42A86),
      Color(0xFF957300),
      Color(0xFF5B6B7A),
    ],
    chartMuted: Color(0xFF868B91),
  );

  static const dark = SwColors(
    brightness: Brightness.dark,
    ground: Color(0xFF0C0D0F),
    surface: Color(0xFF17191C),
    raised: Color(0xFF22252A),
    line: Color(0xFF2A2D32),
    lineStrong: Color(0xFF3C4046),
    ink: Color(0xFFF4F5F6),
    muted: Color(0xFFA9AEB5),
    faint: Color(0xFF8C9199),
    primary: Color(0xFFFF6A33),
    onPrimary: Color(0xFF0C0D0F),
    accent: Color(0xFFFF6A33),
    onAccent: Color(0xFF0C0D0F),
    accentSoft: Color(0xFF2B1A12),
    accentOnInverse: Color(0xFFC2320A),
    positive: Color(0xFF42C07D),
    positiveSoft: Color(0xFF12291C),
    negative: Color(0xFFF2606E),
    negativeSoft: Color(0xFF2E1619),
    warning: Color(0xFFF2B65A),
    warningSoft: Color(0xFF2B2213),
    scrim: Color(0x99000000),
    chartSeries: [
      Color(0xFFFF6A33),
      Color(0xFF1FB5A3),
      Color(0xFFA58BFA),
      Color(0xFFE2559F),
      Color(0xFFC9A227),
      Color(0xFF8A9AAA),
    ],
    chartMuted: Color(0xFF666C73),
  );

  SwColors lerp(SwColors other, double t) {
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return SwColors(
      brightness: t < 0.5 ? brightness : other.brightness,
      ground: l(ground, other.ground),
      surface: l(surface, other.surface),
      raised: l(raised, other.raised),
      line: l(line, other.line),
      lineStrong: l(lineStrong, other.lineStrong),
      ink: l(ink, other.ink),
      muted: l(muted, other.muted),
      faint: l(faint, other.faint),
      primary: l(primary, other.primary),
      onPrimary: l(onPrimary, other.onPrimary),
      accent: l(accent, other.accent),
      onAccent: l(onAccent, other.onAccent),
      accentSoft: l(accentSoft, other.accentSoft),
      accentOnInverse: l(accentOnInverse, other.accentOnInverse),
      positive: l(positive, other.positive),
      positiveSoft: l(positiveSoft, other.positiveSoft),
      negative: l(negative, other.negative),
      negativeSoft: l(negativeSoft, other.negativeSoft),
      warning: l(warning, other.warning),
      warningSoft: l(warningSoft, other.warningSoft),
      scrim: l(scrim, other.scrim),
      chartSeries: [
        for (var i = 0; i < chartSeries.length && i < other.chartSeries.length; i++)
          l(chartSeries[i], other.chartSeries[i]),
      ],
      chartMuted: l(chartMuted, other.chartMuted),
    );
  }
}
