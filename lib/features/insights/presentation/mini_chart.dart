import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../core/design_system/design_system.dart';
import 'insight_format.dart';

/// A small chart without axes or labels: bars or a line, highlighted values in the data colour,
/// the rest muted, and an optional reference rule. Decorative for screen readers, since the
/// headline beside it says the same in words. Colours come from the theme's tokens only.
class MiniChartView extends StatelessWidget {
  const MiniChartView({super.key, required this.chart, this.width = 64, this.height = 40});

  final MiniChart chart;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.sw.colors;
    return ExcludeSemantics(
      child: SizedBox(
        width: width,
        height: height,
        child: CustomPaint(
          painter: _MiniChartPainter(
            chart: chart,
            accent: c.accent,
            muted: c.chartMuted,
            rule: c.lineStrong,
            surface: c.surface,
          ),
        ),
      ),
    );
  }
}

class _MiniChartPainter extends CustomPainter {
  _MiniChartPainter({
    required this.chart,
    required this.accent,
    required this.muted,
    required this.rule,
    required this.surface,
  });

  final MiniChart chart;
  final Color accent;
  final Color muted;
  final Color rule;
  final Color surface;

  @override
  void paint(Canvas canvas, Size size) {
    final values = chart.values;
    if (values.isEmpty) return;
    final ref = chart.reference;
    final top = math.max(values.reduce(math.max), ref ?? 0);
    if (top <= 0) return;

    switch (chart.kind) {
      case MiniChartKind.bars:
        // Bars from zero; an empty value shows as a short tick on the baseline, so gaps read as gaps.
        final n = values.length;
        const gap = 2.0;
        final w = math.max(2.0, (size.width - gap * (n - 1)) / n);
        final r = Radius.circular(math.min(2.0, w / 2));
        for (var i = 0; i < n; i++) {
          final x = i * (w + gap);
          final paint = Paint()..color = chart.highlight.contains(i) ? accent : muted;
          final h = values[i] <= 0 ? 2.0 : math.max(2.0, size.height * values[i] / top);
          final bar = RRect.fromLTRBAndCorners(x, size.height - h, x + w, size.height, topLeft: r, topRight: r);
          canvas.drawRRect(bar, paint);
        }
        if (ref != null) _rule(canvas, size, size.height * (1 - ref / top));
      case MiniChartKind.line:
        // A line scaled to the values' own range, so a flat line reads as flat.
        final lo = math.min(values.reduce(math.min), ref ?? double.infinity);
        final span = top - lo;
        double y(double v) => span <= 0 ? size.height / 2 : 3 + (size.height - 6) * (1 - (v - lo) / span);
        final n = values.length;
        double x(int i) => n == 1 ? size.width / 2 : 3 + (size.width - 6) * i / (n - 1);
        if (ref != null) _rule(canvas, size, y(ref));
        final path = Path()..moveTo(x(0), y(values[0]));
        for (var i = 1; i < n; i++) {
          path.lineTo(x(i), y(values[i]));
        }
        canvas.drawPath(
          path,
          Paint()
            ..color = accent
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..strokeJoin = StrokeJoin.round
            ..strokeCap = StrokeCap.round,
        );
        for (final i in chart.highlight) {
          if (i < 0 || i >= n) continue;
          final p = Offset(x(i), y(values[i]));
          canvas.drawCircle(p, 3.5, Paint()..color = surface);
          canvas.drawCircle(p, 2.5, Paint()..color = accent);
        }
    }
  }

  void _rule(Canvas canvas, Size size, double y) {
    final paint = Paint()
      ..color = rule
      ..strokeWidth = 1;
    // Dashed, so it reads as a reference and not as data.
    for (var x = 0.0; x < size.width; x += 6) {
      canvas.drawLine(Offset(x, y), Offset(math.min(x + 3, size.width), y), paint);
    }
  }

  @override
  bool shouldRepaint(_MiniChartPainter old) =>
      old.chart != chart || old.accent != accent || old.muted != muted || old.rule != rule || old.surface != surface;
}
