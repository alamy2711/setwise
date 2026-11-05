import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../icons/sw_icons.dart';
import '../theme/setwise_theme.dart';
import '../tokens/metrics.dart';
import 'pressable.dart';

// Small visual pieces the Progress views are built from: a big figure with its change, a change
// badge, a sparkline, the week grid and a ranked meter. Text inside them wears text tokens; the
// data colour goes on marks only.

/// Which way a change went, and whether that is good news.
enum SwTrend {
  /// Up and good (more workouts), green.
  up,

  /// Down and bad, red.
  down,

  /// A change that is neither good nor bad (body weight, workout length), muted.
  neutral,
}

/// A change as a small pill: an arrow and the figure, "+3", "−1.2 kg" (drawn as ↑ 3, ↓ 1.2 kg).
class SwDeltaBadge extends StatelessWidget {
  const SwDeltaBadge({super.key, required this.text, required this.trend, this.rising});

  final String text;
  final SwTrend trend;

  /// The arrow's direction. Defaults to the text's sign.
  final bool? rising;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final c = sw.colors;
    final (fg, bg) = switch (trend) {
      SwTrend.up => (c.positive, c.positiveSoft),
      SwTrend.down => (c.negative, c.negativeSoft),
      SwTrend.neutral => (c.muted, c.raised),
    };
    final signed = RegExp('^[+−-]').hasMatch(text);
    final up = rising ?? !(text.startsWith('−') || text.startsWith('-'));
    // A change without a sign ("No change") gets no arrow.
    final arrow = rising != null || signed;
    return Container(
      padding: const EdgeInsets.fromLTRB(SwSpace.xs, SwSpace.xxs, SwSpace.sm, SwSpace.xxs),
      decoration: BoxDecoration(color: bg, borderRadius: SwRadius.fullAll),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (arrow) ...[
            SwIcon(up ? SwIcons.arrowUp : SwIcons.arrowDown, size: 14, color: fg, strokeWidth: 2.2),
            const SizedBox(width: SwSpace.xxs),
          ] else
            const SizedBox(width: SwSpace.xs),
          Flexible(
            child: Text(
              text.replaceFirst(RegExp('^[+−-]'), ''),
              style: sw.text.numberS.copyWith(color: fg, fontWeight: FontWeight.w700),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// A headline figure: a small icon and label, the value large (with an optional smaller unit), and
/// its change as a [SwDeltaBadge]. One semantics node reads "Workouts: 14, +3".
class SwStatTile extends StatelessWidget {
  const SwStatTile({
    super.key,
    required this.label,
    required this.value,
    this.unit,
    this.icon,
    this.delta,
    this.trend = SwTrend.neutral,
    this.semanticDelta,
    this.large = true,
    this.onTap,
    this.selected = false,
  });

  final String label;
  final String value;
  final String? unit;
  final SwIconData? icon;
  final String? delta;
  final SwTrend trend;

  /// How the change is read out, e.g. "3 more than the previous period". Defaults to [delta].
  final String? semanticDelta;

  /// [SwTypography.numberXL] when true, [SwTypography.numberL] otherwise.
  final bool large;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final c = sw.colors;
    final numberStyle = large ? sw.text.numberXL : sw.text.numberL;
    final body = Padding(
      padding: const EdgeInsets.fromLTRB(SwSpace.lg, SwSpace.md, SwSpace.md, SwSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                SwIcon(icon, size: SwSize.iconSmall, color: selected ? c.accent : c.muted),
                const SizedBox(width: SwSpace.xs),
              ],
              Expanded(
                child: Text(
                  label,
                  style: sw.text.caption.copyWith(color: c.muted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: SwSpace.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(value, style: numberStyle, maxLines: 1),
                if (unit != null) ...[
                  const SizedBox(width: SwSpace.xs),
                  Text(unit!, style: sw.text.label.copyWith(color: c.muted)),
                ],
              ],
            ),
          ),
          const SizedBox(height: SwSpace.xs),
          // Keeps tiles in a row the same height whether or not they have a change.
          SizedBox(
            height: 22,
            child: delta == null
                ? null
                : Align(alignment: Alignment.centerLeft, child: SwDeltaBadge(text: delta!, trend: trend)),
          ),
        ],
      ),
    );
    final label0 = [
      '$label: $value${unit == null ? '' : ' $unit'}',
      ?(semanticDelta ?? delta),
    ].join(', ');
    final box = DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: SwRadius.lgAll,
        border: selected ? Border.all(color: c.accent, width: 2) : null,
      ),
      child: body,
    );
    if (onTap == null) {
      return Semantics(container: true, label: label0, child: ExcludeSemantics(child: box));
    }
    return SwPressable(
      onTap: onTap,
      selected: selected,
      semanticLabel: label0,
      borderRadius: SwRadius.lgAll,
      pressedScale: 0.98,
      child: ExcludeSemantics(child: box),
    );
  }
}

/// Lays children out in [columns] equal columns with [spacing] between them, rows as tall as their
/// tallest child.
class SwTileGrid extends StatelessWidget {
  const SwTileGrid({super.key, required this.children, this.columns = 2, this.spacing = SwSpace.sm});

  final List<Widget> children;
  final int columns;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += columns) {
      if (i > 0) rows.add(SizedBox(height: spacing));
      rows.add(IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var j = 0; j < columns; j++) ...[
              if (j > 0) SizedBox(width: spacing),
              Expanded(child: i + j < children.length ? children[i + j] : const SizedBox.shrink()),
            ],
          ],
        ),
      ));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: rows);
  }
}

/// A tiny trend line without axes: a 2.5dp line in the data colour over a soft fill, the last value
/// dotted. Decorative; put the figures it shows in the surrounding semantics.
class SwSparkline extends StatelessWidget {
  const SwSparkline({super.key, required this.values, this.height = 36, this.color, this.fill = true});

  final List<double> values;
  final double height;
  final Color? color;
  final bool fill;

  @override
  Widget build(BuildContext context) {
    final c = context.sw.colors;
    return ExcludeSemantics(
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(
          painter: _SparkPainter(values: values, color: color ?? c.accent, ring: c.surface, fill: fill),
        ),
      ),
    );
  }
}

class _SparkPainter extends CustomPainter {
  _SparkPainter({required this.values, required this.color, required this.ring, required this.fill});

  final List<double> values;
  final Color color;
  final Color ring;
  final bool fill;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final lo = values.reduce(math.min);
    final hi = values.reduce(math.max);
    final span = hi - lo;
    const pad = 4.0;
    final n = values.length;
    double x(int i) => n == 1 ? size.width - pad : pad + (size.width - 2 * pad) * i / (n - 1);
    double y(double v) => span <= 0 ? size.height / 2 : pad + (size.height - 2 * pad) * (1 - (v - lo) / span);
    final line = Path()..moveTo(x(0), y(values[0]));
    for (var i = 1; i < n; i++) {
      line.lineTo(x(i), y(values[i]));
    }
    if (fill && n > 1) {
      final area = Path.from(line)
        ..lineTo(x(n - 1), size.height)
        ..lineTo(x(0), size.height)
        ..close();
      canvas.drawPath(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color.withValues(alpha: 0.28), color.withValues(alpha: 0)],
          ).createShader(Offset.zero & size),
      );
    }
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
    final last = Offset(x(n - 1), y(values[n - 1]));
    canvas.drawCircle(last, 4.5, Paint()..color = ring);
    canvas.drawCircle(last, 3, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_SparkPainter old) =>
      old.color != color || old.ring != ring || old.fill != fill || !_same(old.values, values);

  static bool _same(List<double> a, List<double> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// Weeks as columns of pips, one lit pip per workout, oldest on the left. Weeks in [highlight]
/// (the current streak) are lit in the data colour, the others in the muted data tone; a week
/// without a workout shows an empty column. Decorative: the caller labels it.
class SwWeekGrid extends StatelessWidget {
  const SwWeekGrid({super.key, required this.counts, this.highlight = const {}, this.rows = 7, this.labels});

  final List<int> counts;
  final Set<int> highlight;

  /// Pips per column; more workouts than this fill the column.
  final int rows;

  /// Optional labels under the first and last columns.
  final (String, String)? labels;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final c = sw.colors;
    return ExcludeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          LayoutBuilder(builder: (context, constraints) {
            final n = math.max(1, counts.length);
            const gap = 5.0;
            final w = (constraints.maxWidth - gap * (n - 1)) / n;
            final pip = math.min(w, 14.0);
            final pipGap = math.max(3.0, pip * 0.28);
            return SizedBox(
              height: rows * pip + (rows - 1) * pipGap,
              child: CustomPaint(
                painter: _WeekGridPainter(
                  counts: counts,
                  highlight: highlight,
                  rows: rows,
                  colWidth: w,
                  gap: gap,
                  pip: pip,
                  pipGap: pipGap,
                  lit: c.accent,
                  litMuted: c.chartMuted,
                  empty: c.raised,
                ),
              ),
            );
          }),
          if (labels != null) ...[
            const SizedBox(height: SwSpace.sm),
            Row(
              children: [
                Text(labels!.$1, style: sw.text.numberS.copyWith(color: c.muted)),
                const Spacer(),
                Text(labels!.$2, style: sw.text.numberS.copyWith(color: c.muted)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _WeekGridPainter extends CustomPainter {
  _WeekGridPainter({
    required this.counts,
    required this.highlight,
    required this.rows,
    required this.colWidth,
    required this.gap,
    required this.pip,
    required this.pipGap,
    required this.lit,
    required this.litMuted,
    required this.empty,
  });

  final List<int> counts;
  final Set<int> highlight;
  final int rows;
  final double colWidth;
  final double gap;
  final double pip;
  final double pipGap;
  final Color lit;
  final Color litMuted;
  final Color empty;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < counts.length; i++) {
      final cx = i * (colWidth + gap) + colWidth / 2;
      final on = highlight.contains(i) ? lit : litMuted;
      for (var r = 0; r < rows; r++) {
        final top = size.height - (r + 1) * pip - r * pipGap;
        final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - pip / 2, top, pip, pip),
          Radius.circular(pip * 0.32),
        );
        canvas.drawRRect(rect, Paint()..color = r < counts[i] ? on : empty);
      }
    }
  }

  @override
  bool shouldRepaint(_WeekGridPainter old) => true;
}

/// A ranked row: a name, a bar as long as its share of the largest, and the figure.
class SwMeterRow extends StatelessWidget {
  const SwMeterRow({
    super.key,
    required this.label,
    required this.value,
    required this.fraction,
    this.color,
    this.leading,
  });

  final String label;
  final String value;

  /// 0..1 of the bar's full width.
  final double fraction;
  final Color? color;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final c = sw.colors;
    return Semantics(
      container: true,
      label: '$label: $value',
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: SwSpace.xs),
          child: Row(
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: SwSpace.sm)],
              SizedBox(
                width: 96,
                child: Text(label, style: sw.text.label, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
              const SizedBox(width: SwSpace.sm),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) => Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      height: 10,
                      width: math.max(6, box.maxWidth * fraction.clamp(0, 1)),
                      decoration: BoxDecoration(color: color ?? c.accent, borderRadius: SwRadius.fullAll),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: SwSpace.sm),
              SizedBox(
                width: 36,
                child: Text(value, textAlign: TextAlign.right, style: sw.text.numberM.copyWith(fontSize: 16)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// An icon on a soft tinted square, e.g. the medal beside a record.
class SwIconBadge extends StatelessWidget {
  const SwIconBadge({super.key, required this.icon, this.size = 40, this.color, this.background});

  final SwIconData icon;
  final double size;
  final Color? color;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final c = context.sw.colors;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: background ?? c.accentSoft, borderRadius: BorderRadius.circular(size * 0.3)),
      child: SwIcon(icon, size: size * 0.55, color: color ?? c.accent),
    );
  }
}
