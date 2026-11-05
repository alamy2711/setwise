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

  /// Plate blue: data, completion and records. Never chrome.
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

  /// Categorical chart palette, assigned in this fixed order and never cycled: plate blue (the
  /// accent), orange, teal, violet, magenta, ochre. Each is >= 3:1 on [surface] and [ground].
  /// Checked with the dataviz palette validator: the first four pass every pair (lines can cross
  /// anywhere), and all six pass as neighbours (ring segments, including the wrap-around).
  /// Red and green are left out so a series never reads as [negative] or [positive].
  final List<Color> chartSeries;

  /// De-emphasised data marks, e.g. the bars outside the highlighted period. >= 3:1 on [surface].
  final Color chartMuted;

  static const light = SwColors(
    brightness: Brightness.light,
    ground: Color(0xFFF3F4F2),
    surface: Color(0xFFFFFFFF),
    raised: Color(0xFFECEEEB),
    line: Color(0xFFE2E4E1),
    lineStrong: Color(0xFFC8CBC7),
    ink: Color(0xFF131415),
    muted: Color(0xFF565B5F),
    faint: Color(0xFF63686B),
    primary: Color(0xFF131415),
    onPrimary: Color(0xFFFFFFFF),
    accent: Color(0xFF1F55E0),
    onAccent: Color(0xFFFFFFFF),
    accentSoft: Color(0xFFE7EDFC),
    accentOnInverse: Color(0xFF9DB6FF),
    positive: Color(0xFF1E7A4C),
    positiveSoft: Color(0xFFDCF5E6),
    negative: Color(0xFFC2262C),
    negativeSoft: Color(0xFFFCE9E8),
    warning: Color(0xFF92400E),
    warningSoft: Color(0xFFFFF6E0),
    scrim: Color(0x66000000),
    chartSeries: [
      Color(0xFF1F55E0),
      Color(0xFFE5620C),
      Color(0xFF0B968A),
      Color(0xFFA26BF5),
      Color(0xFFC42A86),
      Color(0xFF957300),
    ],
    chartMuted: Color(0xFF868B89),
  );

  static const dark = SwColors(
    brightness: Brightness.dark,
    ground: Color(0xFF000000),
    surface: Color(0xFF141414),
    raised: Color(0xFF1F1F1F),
    line: Color(0xFF262626),
    lineStrong: Color(0xFF3A3A3A),
    ink: Color(0xFFF2F2F0),
    muted: Color(0xFFB0B0AE),
    faint: Color(0xFF8E8E8C),
    primary: Color(0xFFF2F2F0),
    onPrimary: Color(0xFF000000),
    accent: Color(0xFF7097FF),
    onAccent: Color(0xFF000000),
    accentSoft: Color(0xFF19202F),
    accentOnInverse: Color(0xFF1F55E0),
    positive: Color(0xFF42C07D),
    positiveSoft: Color(0xFF12291C),
    negative: Color(0xFFF2606E),
    negativeSoft: Color(0xFF2E1619),
    warning: Color(0xFFF2B65A),
    warningSoft: Color(0xFF2B2213),
    scrim: Color(0x99000000),
    chartSeries: [
      Color(0xFF7097FF),
      Color(0xFFE0702A),
      Color(0xFF1FA38F),
      Color(0xFF8E4FE8),
      Color(0xFFE2559F),
      Color(0xFFB88A12),
    ],
    chartMuted: Color(0xFF666B69),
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
