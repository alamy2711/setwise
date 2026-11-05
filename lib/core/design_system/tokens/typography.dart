
import 'package:flutter/painting.dart';
import 'package:flutter/foundation.dart';

/// The only typeface. Bundled in assets/fonts (OFL), never fetched at runtime.
const String kSwFontFamily = 'Archivo';

/// Builds an Archivo style. The variable font's axes must be set explicitly:
/// [FontWeight] alone does not move the `wght` axis on every engine.
TextStyle swTextStyle({
  required double size,
  required double height,
  required double weight,
  double width = 100,
  bool numeric = false,
  double letterSpacing = 0,
}) {
  return TextStyle(
    fontFamily: kSwFontFamily,
    fontSize: size,
    height: height / size,
    letterSpacing: letterSpacing,
    fontWeight: FontWeight.values[((weight / 100).round() - 1).clamp(0, 8)],
    fontVariations: [FontVariation('wght', weight), FontVariation('wdth', width)],
    fontFeatures: numeric
        ? const [FontFeature.tabularFigures()]
        : null,
    leadingDistribution: TextLeadingDistribution.even,
  );
}

/// Type roles. Colour is applied by the theme ([SwTypography.withColor]).
@immutable
class SwTypography {
  const SwTypography({
    required this.title,
    required this.heading,
    required this.subheading,
    required this.body,
    required this.bodyStrong,
    required this.label,
    required this.caption,
    required this.numberXL,
    required this.numberL,
    required this.numberM,
    required this.numberS,
  });

  /// Screen titles. App type, not display type.
  final TextStyle title;

  /// Sheet and section titles.
  final TextStyle heading;

  /// Card titles, exercise names.
  final TextStyle subheading;
  final TextStyle body;
  final TextStyle bodyStrong;

  /// Buttons, field labels, nav labels.
  final TextStyle label;

  /// Meta and helper text. Floor size is 12.
  final TextStyle caption;

  /// Headline figures (a total, a record).
  final TextStyle numberXL;

  /// Logged values in the set ledger.
  final TextStyle numberL;

  /// Values in rows and steppers.
  final TextStyle numberM;

  /// Small figures in meta lines and axis ticks.
  final TextStyle numberS;

  // Headlines and figures use Archivo's condensed widths at heavy weights: big, sporty numbers
  // that read from arm's length between sets. Body text stays at normal width.
  static final base = SwTypography(
    title: swTextStyle(size: 30, height: 34, weight: 820, width: 80, letterSpacing: -0.4),
    heading: swTextStyle(size: 21, height: 26, weight: 760, width: 86, letterSpacing: -0.2),
    subheading: swTextStyle(size: 16, height: 22, weight: 640),
    body: swTextStyle(size: 15, height: 22, weight: 420),
    bodyStrong: swTextStyle(size: 15, height: 22, weight: 600),
    label: swTextStyle(size: 14, height: 18, weight: 620),
    caption: swTextStyle(size: 12.5, height: 16, weight: 480),
    numberXL: swTextStyle(size: 44, height: 46, weight: 850, width: 75, numeric: true, letterSpacing: -0.8),
    numberL: swTextStyle(size: 28, height: 30, weight: 820, width: 78, numeric: true, letterSpacing: -0.3),
    numberM: swTextStyle(size: 18, height: 22, weight: 700, width: 88, numeric: true),
    numberS: swTextStyle(size: 13, height: 16, weight: 560, width: 96, numeric: true),
  );

  SwTypography withColor(Color color) {
    TextStyle c(TextStyle s) => s.copyWith(color: color);
    return SwTypography(
      title: c(title),
      heading: c(heading),
      subheading: c(subheading),
      body: c(body),
      bodyStrong: c(bodyStrong),
      label: c(label),
      caption: c(caption),
      numberXL: c(numberXL),
      numberL: c(numberL),
      numberM: c(numberM),
      numberS: c(numberS),
    );
  }

  SwTypography lerp(SwTypography other, double t) {
    TextStyle l(TextStyle a, TextStyle b) => TextStyle.lerp(a, b, t)!;
    return SwTypography(
      title: l(title, other.title),
      heading: l(heading, other.heading),
      subheading: l(subheading, other.subheading),
      body: l(body, other.body),
      bodyStrong: l(bodyStrong, other.bodyStrong),
      label: l(label, other.label),
      caption: l(caption, other.caption),
      numberXL: l(numberXL, other.numberXL),
      numberL: l(numberL, other.numberL),
      numberM: l(numberM, other.numberM),
      numberS: l(numberS, other.numberS),
    );
  }
}
