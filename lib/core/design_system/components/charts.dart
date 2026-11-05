import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/setwise_theme.dart';
import '../tokens/metrics.dart';
import 'pressable.dart';

// Setwise charts. One wrapper over fl_chart so screens never import it, and so every chart reads
// the same tokens and follows the same rules:
//
// - Colour goes on data. Axis text uses the muted text token and gridlines are dashed `line`
//   hairlines that step back behind the marks. A single line carries a soft fade of its colour
//   underneath (Direction v2), so the trend reads as a shape; nothing else has a gradient.
// - fl_chart paints the marks only. Axis labels, the inspect rule, the callout and the legend are
//   plain widgets, so they use the type roles and are visible to tests.
// - Every chart is one semantics node: a caller-supplied label, a value, and increase/decrease
//   actions (and arrow keys) that step through the data, so it can be read without sight.
// - Tapping or dragging selects the nearest datum. Hit areas cover the whole plot, never only the
//   painted mark.

/// One point of a time series.
@immutable
class SwChartPoint {
  const SwChartPoint(this.x, this.y);

  final DateTime x;
  final double y;
}

/// A named time series for [SwLineChart]. [points] must be sorted by [SwChartPoint.x].
@immutable
class SwChartSeries {
  const SwChartSeries({required this.label, required this.points});

  /// Shown in the legend (two or more series) and the callout.
  final String label;
  final List<SwChartPoint> points;
}

/// One selected point in a [SwChartSelection].
@immutable
class SwChartSelectedPoint {
  const SwChartSelectedPoint({required this.seriesIndex, required this.pointIndex, required this.point});

  final int seriesIndex;
  final int pointIndex;
  final SwChartPoint point;
}

/// What a [SwLineChart] is inspecting: a date, and every series' point on that calendar day.
///
/// [points] is in series order. The point that was nearest the finger is [anchor].
@immutable
class SwChartSelection {
  const SwChartSelection({required this.x, required this.anchor, required this.points});

  final DateTime x;
  final SwChartSelectedPoint anchor;
  final List<SwChartSelectedPoint> points;
}

/// One bucket of a [SwBarChart].
@immutable
class SwBarDatum {
  const SwBarDatum({required this.label, required this.value, this.axisLabel});

  /// The full label, shown in the callout ("Week of 3 Nov").
  final String label;

  /// A short label for the x axis ("3 Nov"). Defaults to [label].
  final String? axisLabel;
  final double value;
}

/// One part of a [SwRingChart].
@immutable
class SwRingSegment {
  const SwRingSegment({required this.label, required this.value});

  final String label;
  final double value;
}

typedef SwChartXFormatter = String Function(DateTime x);
typedef SwChartYFormatter = String Function(double y);

// ---------------------------------------------------------------------------------------------
// Line chart
// ---------------------------------------------------------------------------------------------

/// A time-series line chart: one series in the accent, or up to four series in the chart palette
/// (e.g. one line per machine).
///
/// Dots mark the real data points while they are at least 14dp apart; denser series keep only the
/// end dot. Tap or drag to inspect: a vertical rule snaps to the nearest date and a callout shows
/// [formatX], [formatY] and the optional [detail]. Renders nothing when every series is empty, so
/// the caller can show an empty state instead.
class SwLineChart extends StatefulWidget {
  const SwLineChart({
    super.key,
    required this.series,
    required this.formatX,
    required this.formatY,
    required this.semanticLabel,
    this.formatXAxis,
    this.detail,
    this.onSelect,
    this.semanticValue,
    this.height = 200,
    this.includeZero = false,
    this.wholeNumbers = false,
  }) : assert(series.length <= maxSeries, 'SwLineChart shows at most $maxSeries series');

  static const int maxSeries = 4;

  final List<SwChartSeries> series;

  /// Formats a date in the callout, and on the axis unless [formatXAxis] is given.
  final SwChartXFormatter formatX;

  /// Formats a value in the callout and the y-axis ticks.
  final SwChartYFormatter formatY;

  /// A shorter date format for the x axis.
  final SwChartXFormatter? formatXAxis;

  /// An extra callout line for a point, e.g. "100 kg × 5". Return null for none.
  final String? Function(int seriesIndex, int pointIndex)? detail;

  /// Called with the inspected point(s), or null when the selection clears.
  final ValueChanged<SwChartSelection?>? onSelect;

  /// Summarises the chart for screen readers, e.g. "Estimated one-rep max, last 12 weeks".
  final String semanticLabel;

  /// Read after the label while nothing is selected, e.g. "Rising, latest 102.5 kg".
  final String? semanticValue;

  /// Height of the plot, excluding the legend and the x-axis labels.
  final double height;

  /// Start the y axis at zero (volume) instead of fitting the data (weights).
  final bool includeZero;

  /// Use whole-number y ticks (reps, counts).
  final bool wholeNumbers;

  @override
  State<SwLineChart> createState() => _SwLineChartState();
}

typedef _PointRef = ({int s, int p});

class _SwLineChartState extends State<SwLineChart> {
  _PointRef? _anchor;

  static double _dayValue(DateTime x) => x.millisecondsSinceEpoch / Duration.millisecondsPerDay;

  static bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  List<_PointRef> get _order {
    final refs = <_PointRef>[
      for (var s = 0; s < widget.series.length; s++)
        for (var p = 0; p < widget.series[s].points.length; p++) (s: s, p: p),
    ];
    refs.sort((a, b) {
      final c = _pt(a).x.compareTo(_pt(b).x);
      return c != 0 ? c : a.s.compareTo(b.s);
    });
    return refs;
  }

  SwChartPoint _pt(_PointRef r) => widget.series[r.s].points[r.p];

  @override
  void didUpdateWidget(SwLineChart old) {
    super.didUpdateWidget(old);
    final a = _anchor;
    if (a != null && (a.s >= widget.series.length || a.p >= widget.series[a.s].points.length)) {
      _anchor = null;
    }
  }

  SwChartSelection? _selectionFor(_PointRef? a) {
    if (a == null) return null;
    final x = _pt(a).x;
    final points = <SwChartSelectedPoint>[];
    for (var s = 0; s < widget.series.length; s++) {
      if (s == a.s) {
        points.add(SwChartSelectedPoint(seriesIndex: s, pointIndex: a.p, point: _pt(a)));
        continue;
      }
      final pts = widget.series[s].points;
      int? best;
      for (var p = 0; p < pts.length; p++) {
        if (!_sameDay(pts[p].x, x)) continue;
        if (best == null || pts[p].x.difference(x).abs() < pts[best].x.difference(x).abs()) best = p;
      }
      if (best != null) points.add(SwChartSelectedPoint(seriesIndex: s, pointIndex: best, point: pts[best]));
    }
    return SwChartSelection(
      x: x,
      anchor: SwChartSelectedPoint(seriesIndex: a.s, pointIndex: a.p, point: _pt(a)),
      points: points,
    );
  }

  void _select(_PointRef? a, {bool haptic = false}) {
    if (a == _anchor) return;
    if (haptic && a != null) swHaptic(SwHaptic.selection);
    setState(() => _anchor = a);
    widget.onSelect?.call(_selectionFor(a));
  }

  /// The anchor that stepping by [delta] (or 0 for none) through the dates would select.
  _PointRef? _target(int delta) {
    final a = _anchor;
    if (delta == 0) return a;
    final order = _order;
    if (order.isEmpty) return a;
    if (a == null) return delta > 0 ? order.first : order.last;
    var i = order.indexOf(a);
    final day = _pt(a).x;
    do {
      i += delta;
    } while (i >= 0 && i < order.length && _sameDay(_pt(order[i]).x, day));
    return i >= 0 && i < order.length ? order[i] : a;
  }

  String? _peek(int delta) {
    final sel = _selectionFor(_target(delta));
    return sel == null ? widget.semanticValue : _describe(sel);
  }

  String _describe(SwChartSelection sel) {
    final parts = <String>[widget.formatX(sel.x)];
    for (final p in sel.points) {
      final buf = StringBuffer();
      if (widget.series.length > 1) buf.write('${widget.series[p.seriesIndex].label} ');
      buf.write(widget.formatY(p.point.y));
      final d = widget.detail?.call(p.seriesIndex, p.pointIndex);
      if (d != null) buf.write(', $d');
      parts.add(buf.toString());
    }
    return parts.join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final series = widget.series;
    final all = [for (final s in series) ...s.points];
    if (all.isEmpty) return const SizedBox.shrink();

    final sw = context.sw;
    final c = sw.colors;
    final palette = series.length == 1 ? [c.accent] : c.chartSeries;
    final axisStyle = sw.text.numberS.copyWith(color: c.muted);
    final scaler = MediaQuery.textScalerOf(context);

    final ys = all.map((p) => p.y);
    final scale = _niceScale(ys.reduce(math.min), ys.reduce(math.max),
        includeZero: widget.includeZero, wholeNumbers: widget.wholeNumbers);
    final tickLabels = [for (final t in scale.ticks) widget.formatY(t)];
    final gutter = _maxWidth(tickLabels, axisStyle, scaler) + SwSpace.sm;

    var minX = all.map((p) => _dayValue(p.x)).reduce(math.min);
    var maxX = all.map((p) => _dayValue(p.x)).reduce(math.max);
    if (maxX - minX < 1e-6) {
      minX -= 1;
      maxX += 1;
    }

    final selection = _selectionFor(_anchor);
    final formatAxis = widget.formatXAxis ?? widget.formatX;

    return _ChartFrame(
      label: widget.semanticLabel,
      describe: _peek,
      onStep: (d) => _select(_target(d)),
      onClear: () => _select(null),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (series.length > 1) ...[
            _Legend(
              items: [for (var i = 0; i < series.length; i++) (series[i].label, palette[i])],
              lineKey: true,
            ),
            const SizedBox(height: SwSpace.md),
          ],
          LayoutBuilder(builder: (context, constraints) {
            final width = constraints.maxWidth;
            final plot = Rect.fromLTRB(gutter, _kPlotTop, width, widget.height - _kPlotBottom);
            // Keep 8dp between the outermost dots and the plot edges.
            final span = maxX - minX;
            final pad = plot.width > 32 ? 8 * span / (plot.width - 16) : 0.0;
            final x0 = minX - pad, x1 = maxX + pad;
            double px(DateTime x) => plot.left + (_dayValue(x) - x0) / (x1 - x0) * plot.width;
            double py(double y) => plot.bottom - (y - scale.min) / (scale.max - scale.min) * plot.height;

            _PointRef? nearest(double dx) {
              _PointRef? best;
              var bestD = double.infinity;
              for (var s = 0; s < series.length; s++) {
                for (var p = 0; p < series[s].points.length; p++) {
                  final d = (px(series[s].points[p].x) - dx).abs();
                  if (d < bestD) {
                    bestD = d;
                    best = (s: s, p: p);
                  }
                }
              }
              return best;
            }

            final dense = series.any((s) => s.points.length > 1 && plot.width / (s.points.length - 1) < 14);
            final duration = SwMotion.duration(context, SwMotion.base);

            final chart = LineChart(
              LineChartData(
                minX: x0,
                maxX: x1,
                minY: scale.min,
                maxY: scale.max,
                titlesData: const FlTitlesData(show: false),
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                lineTouchData: const LineTouchData(enabled: false),
                clipData: const FlClipData.none(),
                extraLinesData: ExtraLinesData(
                  extraLinesOnTop: false,
                  horizontalLines: _gridLines(scale.ticks, c.line),
                ),
                lineBarsData: [
                  for (var s = 0; s < series.length; s++)
                    LineChartBarData(
                      spots: [for (final p in series[s].points) FlSpot(_dayValue(p.x), p.y)],
                      color: palette[s],
                      barWidth: series.length == 1 ? 3 : 2.5,
                      isStrokeCapRound: true,
                      isStrokeJoinRound: true,
                      belowBarData: series.length == 1
                          ? BarAreaData(
                              show: true,
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [palette[s].withValues(alpha: 0.26), palette[s].withValues(alpha: 0)],
                              ),
                            )
                          : BarAreaData(show: false),
                      dotData: FlDotData(
                        getDotPainter: (spot, _, _, i) {
                          final last = i == series[s].points.length - 1;
                          final show = !dense || last;
                          return FlDotCirclePainter(
                            radius: show ? (last ? 5 : 3.5) : 0,
                            color: palette[s],
                            strokeWidth: show ? 2 : 0,
                            strokeColor: c.surface,
                          );
                        },
                      ),
                    ),
                ],
              ),
              duration: duration,
              curve: SwMotion.standard,
            );

            final sel = selection;
            final ruleX = sel == null ? null : px(sel.x);

            return SizedBox(
              height: widget.height,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  if (ruleX != null)
                    Positioned.fill(
                      child: CustomPaint(painter: _RulePainter(x: ruleX, top: plot.top, bottom: plot.bottom, color: c.faint)),
                    ),
                  Positioned.fromRect(rect: plot, child: chart),
                  Positioned(
                    left: 0,
                    top: 0,
                    width: gutter - SwSpace.sm,
                    bottom: 0,
                    child: _YAxisLabels(
                      ys: [for (final t in scale.ticks) py(t)],
                      labels: tickLabels,
                      style: axisStyle,
                    ),
                  ),
                  if (sel != null)
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _DotsPainter(
                          dots: [
                            for (final p in sel.points)
                              (Offset(px(p.point.x), py(p.point.y)), palette[p.seriesIndex]),
                          ],
                          ring: c.surface,
                        ),
                      ),
                    ),
                  Positioned.fill(
                    child: _ScrubDetector(
                      onTap: (dx) {
                        final hit = nearest(dx);
                        _select(hit == _anchor ? null : hit, haptic: true);
                      },
                      onScrub: (dx) => _select(nearest(dx), haptic: true),
                    ),
                  ),
                  if (sel != null && ruleX != null)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomSingleChildLayout(
                          delegate: _CalloutLayout(anchorX: ruleX, minX: plot.left),
                          child: _LineCallout(selection: sel, chart: widget, palette: palette),
                        ),
                      ),
                    ),
                ],
              ),
            );
          }),
          const SizedBox(height: SwSpace.sm),
          LayoutBuilder(builder: (context, constraints) {
            final width = constraints.maxWidth;
            final plotW = width - gutter;
            final first = all.reduce((a, b) => a.x.isBefore(b.x) ? a : b).x;
            final last = all.reduce((a, b) => a.x.isAfter(b.x) ? a : b).x;
            final span = maxX - minX;
            final pad = plotW > 32 ? 8 * span / (plotW - 16) : 0.0;
            final x0 = minX - pad, x1 = maxX + pad;
            double px(DateTime x) => gutter + (_dayValue(x) - x0) / (x1 - x0) * plotW;
            final labels = <(double, String)>[];
            final lastText = formatAxis(last);
            if (_sameDay(first, last)) {
              labels.add((px(last), lastText));
            } else {
              final firstText = formatAxis(first);
              final fits = _maxWidth([firstText], axisStyle, scaler) + _maxWidth([lastText], axisStyle, scaler) + SwSpace.lg <= plotW;
              if (fits) labels.add((px(first), firstText));
              labels.add((px(last), lastText));
            }
            return _XAxisLabels(labels: labels, style: axisStyle, minX: gutter);
          }),
        ],
      ),
    );
  }
}

class _LineCallout extends StatelessWidget {
  const _LineCallout({required this.selection, required this.chart, required this.palette});

  final SwChartSelection selection;
  final SwLineChart chart;
  final List<Color> palette;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final c = sw.colors;
    final meta = sw.text.caption.copyWith(color: c.muted);
    if (chart.series.length == 1) {
      final p = selection.points.first;
      final d = chart.detail?.call(p.seriesIndex, p.pointIndex);
      return _CalloutBox(children: [
        Text(chart.formatY(p.point.y), style: sw.text.numberL),
        Text(chart.formatX(selection.x), style: meta),
        if (d != null) Text(d, style: meta),
      ]);
    }
    return _CalloutBox(children: [
      Text(chart.formatX(selection.x), style: meta),
      const SizedBox(height: SwSpace.xxs),
      for (final p in selection.points)
        Padding(
          padding: const EdgeInsets.only(top: SwSpace.xxs),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _LineKey(color: palette[p.seriesIndex]),
              const SizedBox(width: SwSpace.sm),
              Text(chart.formatY(p.point.y), style: sw.text.numberM),
              const SizedBox(width: SwSpace.sm),
              Flexible(
                child: Text(
                  [chart.series[p.seriesIndex].label, ?chart.detail?.call(p.seriesIndex, p.pointIndex)].join(' · '),
                  style: meta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
    ]);
  }
}

// ---------------------------------------------------------------------------------------------
// Bar chart
// ---------------------------------------------------------------------------------------------

/// Vertical bars for buckets, e.g. workouts per week or volume per month.
///
/// Bars are accent. With [highlightIndex] (e.g. the current period) only that bar keeps the
/// accent and the rest step back to the `chartMuted` tone. Bars are at most 24dp wide with at
/// least a 2dp gap, so up to ~60 buckets fit; x labels thin out to fit, always keeping the last.
/// Tap or drag to inspect a bucket. Renders nothing when [bars] is empty.
class SwBarChart extends StatefulWidget {
  const SwBarChart({
    super.key,
    required this.bars,
    required this.formatY,
    required this.semanticLabel,
    this.highlightIndex,
    this.detail,
    this.onSelect,
    this.semanticValue,
    this.height = 180,
    this.wholeNumbers = false,
    this.showYAxis = true,
  });

  final List<SwBarDatum> bars;

  /// Formats a value in the callout and the y-axis ticks.
  final SwChartYFormatter formatY;

  /// The one bar that keeps the accent, e.g. this week. Null keeps every bar accent.
  final int? highlightIndex;

  /// An extra callout line for a bar. Return null for none.
  final String? Function(int index)? detail;

  /// Called with the inspected bar index, or null when the selection clears.
  final ValueChanged<int?>? onSelect;

  final String semanticLabel;
  final String? semanticValue;

  /// Height of the plot, excluding the x-axis labels.
  final double height;

  /// Use whole-number y ticks (counts).
  final bool wholeNumbers;

  /// Tick labels and gridlines. Off for small charts, where the callout carries the values.
  final bool showYAxis;

  @override
  State<SwBarChart> createState() => _SwBarChartState();
}

class _SwBarChartState extends State<SwBarChart> {
  int? _selected;

  @override
  void didUpdateWidget(SwBarChart old) {
    super.didUpdateWidget(old);
    if (_selected != null && _selected! >= widget.bars.length) _selected = null;
  }

  void _select(int? i, {bool haptic = false}) {
    if (i == _selected) return;
    if (haptic && i != null) swHaptic(SwHaptic.selection);
    setState(() => _selected = i);
    widget.onSelect?.call(i);
  }

  int? _target(int delta) => _stepIndex(_selected, delta, widget.bars.length);

  String? _peek(int delta) {
    final i = _target(delta);
    return i == null ? widget.semanticValue : _describe(i);
  }

  String _describe(int i) {
    final b = widget.bars[i];
    return [b.label, widget.formatY(b.value), ?widget.detail?.call(i)].join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final bars = widget.bars;
    if (bars.isEmpty) return const SizedBox.shrink();

    final sw = context.sw;
    final c = sw.colors;
    final axisStyle = sw.text.numberS.copyWith(color: c.muted);
    final scaler = MediaQuery.textScalerOf(context);

    final values = bars.map((b) => b.value);
    final scale = _niceScale(0, values.reduce(math.max), includeZero: true, wholeNumbers: widget.wholeNumbers);
    final tickLabels = [for (final t in scale.ticks) widget.formatY(t)];
    final gutter = widget.showYAxis ? _maxWidth(tickLabels, axisStyle, scaler) + SwSpace.sm : 0.0;
    final axisLabels = [for (final b in bars) b.axisLabel ?? b.label];
    final labelWidth = _maxWidth(axisLabels, axisStyle, scaler) + SwSpace.md;
    final sel = _selected;

    return _ChartFrame(
      label: widget.semanticLabel,
      describe: _peek,
      onStep: (d) => _select(_target(d)),
      onClear: () => _select(null),
      child: LayoutBuilder(builder: (context, constraints) {
        final width = constraints.maxWidth;
        final n = bars.length;
        final plot = Rect.fromLTRB(gutter, _kPlotTop, width, widget.height - _kPlotBottom);
        final slot = plot.width / n;
        final barW = math.max(1.0, math.min(28.0, math.min(slot - 2, slot * 0.72)));
        final radius = Radius.circular(math.min(6, barW / 2));
        double cx(int i) => plot.left + (i + 0.5) * slot;
        double py(double y) => plot.bottom - (y - scale.min) / (scale.max - scale.min) * plot.height;
        int indexAt(double dx) => ((dx - plot.left) / slot).floor().clamp(0, n - 1);

        final hi = widget.highlightIndex;
        final trackW = math.max(barW + 2, math.min(slot, barW + 12));
        final every = math.max(1, (labelWidth / slot).ceil());

        final chart = BarChart(
          BarChartData(
            alignment: BarChartAlignment.spaceAround,
            minY: scale.min,
            maxY: scale.max,
            titlesData: const FlTitlesData(show: false),
            gridData: const FlGridData(show: false),
            borderData: FlBorderData(show: false),
            barTouchData: const BarTouchData(enabled: false),
            extraLinesData: ExtraLinesData(
              extraLinesOnTop: false,
              horizontalLines: widget.showYAxis ? _gridLines(scale.ticks, c.line) : const [],
            ),
            barGroups: [
              for (var i = 0; i < n; i++)
                BarChartGroupData(x: i, barRods: [
                  BarChartRodData(
                    toY: bars[i].value,
                    width: barW,
                    color: hi == null || hi == i ? c.accent : c.chartMuted,
                    borderRadius: BorderRadius.vertical(top: radius),
                  ),
                ]),
            ],
          ),
          duration: SwMotion.duration(context, SwMotion.base),
          curve: SwMotion.standard,
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: widget.height,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  if (sel != null)
                    Positioned(
                      left: cx(sel) - trackW / 2,
                      width: trackW,
                      top: plot.top,
                      bottom: widget.height - plot.bottom,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: c.raised,
                          borderRadius: BorderRadius.vertical(top: Radius.circular(math.min(SwRadius.sm, trackW / 2))),
                        ),
                      ),
                    ),
                  Positioned.fromRect(rect: plot, child: chart),
                  if (widget.showYAxis)
                    Positioned(
                      left: 0,
                      top: 0,
                      width: gutter - SwSpace.sm,
                      bottom: 0,
                      child: _YAxisLabels(
                        ys: [for (final t in scale.ticks) py(t)],
                        labels: tickLabels,
                        style: axisStyle,
                      ),
                    ),
                  Positioned.fill(
                    child: _ScrubDetector(
                      onTap: (dx) {
                        final i = indexAt(dx);
                        _select(i == _selected ? null : i, haptic: true);
                      },
                      onScrub: (dx) => _select(indexAt(dx), haptic: true),
                    ),
                  ),
                  if (sel != null)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomSingleChildLayout(
                          delegate: _CalloutLayout(anchorX: cx(sel), minX: plot.left, gap: trackW / 2 + SwSpace.xs),
                          child: _CalloutBox(children: [
                            Text(widget.formatY(bars[sel].value), style: sw.text.numberL),
                            Text(bars[sel].label, style: sw.text.caption.copyWith(color: c.muted)),
                            if (widget.detail?.call(sel) case final d?)
                              Text(d, style: sw.text.caption.copyWith(color: c.muted)),
                          ]),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: SwSpace.sm),
            _XAxisLabels(
              minX: gutter,
              style: axisStyle,
              labels: [
                for (var i = 0; i < n; i++)
                  if ((n - 1 - i) % every == 0) (cx(i), axisLabels[i]),
              ],
            ),
          ],
        );
      }),
    );
  }
}

// ---------------------------------------------------------------------------------------------
// Ring chart
// ---------------------------------------------------------------------------------------------

/// A donut of up to six parts, e.g. the upper / lower / core split, with a legend below.
///
/// Tap a segment (or its legend entry) to select it; the centre then shows its share, label and
/// optional [detail]. Tap the centre or the selected segment again to clear. With nothing
/// selected the centre shows [centerValue] and [centerLabel]. Fold any tail beyond six parts into
/// an "Other" segment before passing it in. Renders nothing when there is no positive value.
class SwRingChart extends StatefulWidget {
  const SwRingChart({
    super.key,
    required this.segments,
    required this.formatShare,
    required this.semanticLabel,
    this.centerValue,
    this.centerLabel,
    this.detail,
    this.onSelect,
    this.semanticValue,
    this.size = 200,
    this.showLegend = true,
  }) : assert(segments.length <= maxSegments, 'SwRingChart shows at most $maxSegments segments');

  static const int maxSegments = 6;

  final List<SwRingSegment> segments;

  /// Formats a share between 0 and 1, e.g. `(s) => '${(s * 100).round()}%'`.
  final String Function(double share) formatShare;

  /// The centre while nothing is selected, e.g. "124" over "Sets".
  final String? centerValue;
  final String? centerLabel;

  /// An extra centre line for a selected segment, e.g. "42 sets". Return null for none.
  final String? Function(int index)? detail;

  final ValueChanged<int?>? onSelect;
  final String semanticLabel;
  final String? semanticValue;

  /// Diameter of the ring.
  final double size;
  final bool showLegend;

  @override
  State<SwRingChart> createState() => _SwRingChartState();
}

class _SwRingChartState extends State<SwRingChart> {
  int? _selected;

  double get _total => widget.segments.fold(0.0, (a, s) => a + math.max(0, s.value));

  @override
  void didUpdateWidget(SwRingChart old) {
    super.didUpdateWidget(old);
    if (_selected != null && _selected! >= widget.segments.length) _selected = null;
  }

  void _select(int? i, {bool haptic = false}) {
    if (i == _selected) return;
    if (haptic && i != null) swHaptic(SwHaptic.selection);
    setState(() => _selected = i);
    widget.onSelect?.call(i);
  }

  int? _target(int delta) => _stepIndex(_selected, delta, widget.segments.length);

  String? _peek(int delta) {
    final i = _target(delta);
    return i == null ? widget.semanticValue : _describe(i);
  }

  String _describe(int i) {
    final seg = widget.segments[i];
    return [seg.label, widget.formatShare(math.max(0, seg.value) / _total), ?widget.detail?.call(i)].join(', ');
  }

  /// The segment under [local], null for the centre, or -1 outside the ring.
  int? _hit(Offset local, double inner, double outer) {
    final center = Offset(widget.size / 2, widget.size / 2);
    final v = local - center;
    final r = v.distance;
    if (r < inner - SwSpace.md) return null;
    if (r > outer + SwSpace.lg) return -1;
    final deg = (math.atan2(v.dy, v.dx) * 180 / math.pi + 90 + 360) % 360;
    var start = 0.0;
    final total = _total;
    for (var i = 0; i < widget.segments.length; i++) {
      final sweep = math.max(0, widget.segments[i].value) / total * 360;
      if (sweep > 0 && deg >= start && deg < start + sweep) return i;
      start += sweep;
    }
    return -1;
  }

  @override
  Widget build(BuildContext context) {
    final total = _total;
    if (widget.segments.isEmpty || total <= 0) return const SizedBox.shrink();

    final sw = context.sw;
    final c = sw.colors;
    final palette = c.chartSeries;
    final size = widget.size;
    final thickness = (size * 0.1).roundToDouble();
    const grow = SwSpace.xs;
    final outer = size / 2 - grow;
    final inner = outer - thickness;
    final sel = _selected;
    final meta = sw.text.caption.copyWith(color: c.muted);

    final String? value;
    final String? label;
    final String? extra;
    if (sel != null) {
      value = widget.formatShare(math.max(0, widget.segments[sel].value) / total);
      label = widget.segments[sel].label;
      extra = widget.detail?.call(sel);
    } else {
      value = widget.centerValue;
      label = widget.centerLabel;
      extra = null;
    }

    final ring = SizedBox.square(
      dimension: size,
      child: Stack(
        children: [
          Positioned.fill(
            child: PieChart(
              PieChartData(
                startDegreeOffset: -90,
                sectionsSpace: 2,
                centerSpaceRadius: inner,
                pieTouchData: PieTouchData(enabled: false),
                sections: [
                  for (var i = 0; i < widget.segments.length; i++)
                    PieChartSectionData(
                      value: math.max(0, widget.segments[i].value),
                      color: palette[i % palette.length],
                      radius: thickness + (sel == i ? grow : 0),
                      showTitle: false,
                    ),
                ],
              ),
              duration: SwMotion.duration(context, SwMotion.base),
              curve: SwMotion.standard,
            ),
          ),
          Center(
            child: SizedBox(
              width: inner * 1.5,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (value != null)
                    Text(value, style: sw.text.numberL, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
                  if (label != null)
                    Text(label, style: meta, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
                  if (extra != null)
                    Text(extra, style: meta, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ),
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onTapUp: (d) {
                final hit = _hit(d.localPosition, inner, outer);
                if (hit == -1) return;
                _select(hit == _selected ? null : hit, haptic: true);
              },
            ),
          ),
        ],
      ),
    );

    return _ChartFrame(
      label: widget.semanticLabel,
      describe: _peek,
      onStep: (d) => _select(_target(d)),
      onClear: () => _select(null),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ring,
          if (widget.showLegend) ...[
            const SizedBox(height: SwSpace.sm),
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                for (var i = 0; i < widget.segments.length; i++)
                  SwPressable(
                    onTap: () => _select(_selected == i ? null : i, haptic: true),
                    selected: _selected == i,
                    pressedScale: 1,
                    borderRadius: SwRadius.smAll,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: SwSize.touch),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: SwSpace.sm),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _Swatch(color: palette[i % palette.length]),
                            const SizedBox(width: SwSpace.sm),
                            Text(
                              widget.segments[i].label,
                              style: _selected == i ? sw.text.caption.copyWith(color: c.ink, fontWeight: FontWeight.w600) : meta,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------
// Shared pieces
// ---------------------------------------------------------------------------------------------

/// Space above the plot for the top tick label, and below it for the bottom one.
const double _kPlotTop = 10;
const double _kPlotBottom = 8;

/// A "nice" axis: 3 to 5 round ticks covering [lo, hi].
@visibleForTesting
({double min, double max, double step, List<double> ticks}) swNiceScale(
  double lo,
  double hi, {
  bool includeZero = false,
  bool wholeNumbers = false,
}) =>
    _niceScale(lo, hi, includeZero: includeZero, wholeNumbers: wholeNumbers);

({double min, double max, double step, List<double> ticks}) _niceScale(
  double lo,
  double hi, {
  required bool includeZero,
  required bool wholeNumbers,
}) {
  final nonNegative = lo >= 0;
  if (includeZero) {
    lo = math.min(lo, 0);
    hi = math.max(hi, 0);
  }
  if (hi - lo < 1e-9) {
    var pad = hi.abs() * 0.05;
    if (pad == 0 || wholeNumbers) pad = math.max(pad, 1);
    hi += pad;
    if (!(includeZero && lo == 0)) lo -= pad;
    if (nonNegative) lo = math.max(lo, 0);
  }
  final span = hi - lo;
  final exp = (math.log(span) / math.ln10).floor();
  double snap(double v, double step) {
    final decimals = math.max(0, 1 - (math.log(step) / math.ln10).floor());
    return double.parse(v.toStringAsFixed(decimals.clamp(0, 12)));
  }

  // Of the round steps giving 3 to 5 ticks, take the one that wastes the least of the axis; on a
  // tie, fewer ticks. Quarter steps (2.5) only win when clearly tighter.
  ({double min, double max, double step, List<double> ticks})? best;
  var bestScore = double.negativeInfinity;
  for (var e = exp - 2; e <= exp + 1; e++) {
    for (final m in const [1.0, 2.0, 2.5, 5.0]) {
      final step = m * math.pow(10, e);
      if (wholeNumbers && (step < 1 || step != step.roundToDouble())) continue;
      final nMin = snap((lo / step).floor() * step, step);
      var nMax = snap((hi / step).ceil() * step, step);
      var count = ((nMax - nMin) / step).round() + 1;
      if (count > 5) continue;
      while (count < 3) {
        nMax = snap(nMax + step, step);
        count++;
      }
      final score = span / (nMax - nMin) - (m == 2.5 ? 0.05 : 0) - count * 1e-6;
      if (score > bestScore) {
        bestScore = score;
        best = (
          min: nMin,
          max: nMax,
          step: step,
          ticks: [for (var i = 0; i < count; i++) snap(nMin + i * step, step)],
        );
      }
    }
  }
  if (best != null) return best;
  return (min: lo, max: hi, step: span, ticks: [lo, hi]);
}

/// Gridlines at the ticks: the baseline solid, the rest dashed so they stay behind the data.
List<HorizontalLine> _gridLines(List<double> ticks, Color color) => [
      for (final (i, t) in ticks.indexed)
        HorizontalLine(y: t, color: color, strokeWidth: 1, dashArray: i == 0 ? null : const [3, 4]),
    ];

/// Steps an index selection, starting at an end when nothing is selected.
int? _stepIndex(int? current, int delta, int length) {
  if (delta == 0 || length == 0) return current;
  if (current == null) return delta > 0 ? 0 : length - 1;
  return (current + delta).clamp(0, length - 1);
}

double _maxWidth(Iterable<String> texts, TextStyle style, TextScaler scaler) {
  var w = 0.0;
  for (final t in texts) {
    final tp = TextPainter(
      text: TextSpan(text: t, style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    w = math.max(w, tp.width);
    tp.dispose();
  }
  return w.ceilToDouble();
}

/// Semantics, focus ring and keyboard stepping shared by every chart.
class _ChartFrame extends StatefulWidget {
  const _ChartFrame({required this.label, required this.describe, required this.onStep, required this.onClear, required this.child});

  final String label;

  /// Describes the selection after stepping by a delta; 0 is the current one.
  final String? Function(int delta) describe;
  final ValueChanged<int> onStep;
  final VoidCallback onClear;
  final Widget child;

  @override
  State<_ChartFrame> createState() => _ChartFrameState();
}

class _StepIntent extends Intent {
  const _StepIntent(this.delta);
  final int delta;
}

class _ChartFrameState extends State<_ChartFrame> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.sw.colors;
    // Semantics needs a value, increasedValue and decreasedValue together, or none of them.
    final value = widget.describe(0) ?? '';
    return Semantics(
      container: true,
      label: widget.label,
      value: value,
      increasedValue: value.isEmpty ? '' : widget.describe(1) ?? '',
      decreasedValue: value.isEmpty ? '' : widget.describe(-1) ?? '',
      onIncrease: () => widget.onStep(1),
      onDecrease: () => widget.onStep(-1),
      child: ExcludeSemantics(
        child: FocusableActionDetector(
          shortcuts: const {
            SingleActivator(LogicalKeyboardKey.arrowRight): _StepIntent(1),
            SingleActivator(LogicalKeyboardKey.arrowLeft): _StepIntent(-1),
            SingleActivator(LogicalKeyboardKey.escape): DismissIntent(),
          },
          actions: {
            _StepIntent: CallbackAction<_StepIntent>(onInvoke: (i) {
              widget.onStep(i.delta);
              return null;
            }),
            DismissIntent: CallbackAction<DismissIntent>(onInvoke: (_) {
              widget.onClear();
              return null;
            }),
          },
          onShowFocusHighlight: (v) => setState(() => _focused = v),
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: SwRadius.smAll,
              border: Border.all(
                color: _focused ? colors.accent : const Color(0x00000000),
                width: SwSize.focusRing,
              ),
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// Tap and horizontal drag over the plot, reporting the pointer's x.
class _ScrubDetector extends StatelessWidget {
  const _ScrubDetector({required this.onTap, required this.onScrub});

  final ValueChanged<double> onTap;
  final ValueChanged<double> onScrub;

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTapUp: (d) => onTap(d.localPosition.dx),
        onHorizontalDragStart: (d) => onScrub(d.localPosition.dx),
        onHorizontalDragUpdate: (d) => onScrub(d.localPosition.dx),
      );
}

/// Places the callout at the top of the plot, beside the anchor on the side with more room.
class _CalloutLayout extends SingleChildLayoutDelegate {
  _CalloutLayout({required this.anchorX, required this.minX, this.gap = SwSpace.sm});

  final double anchorX;
  final double minX;
  final double gap;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints(maxWidth: math.min(240, constraints.maxWidth - minX), maxHeight: constraints.maxHeight);

  @override
  Offset getPositionForChild(Size size, Size child) {
    final roomRight = size.width - anchorX - gap;
    final roomLeft = anchorX - gap - minX;
    final double x;
    if (roomRight >= roomLeft && child.width <= roomRight) {
      x = anchorX + gap;
    } else if (child.width <= roomLeft) {
      x = anchorX - gap - child.width;
    } else if (child.width <= roomRight) {
      x = anchorX + gap;
    } else {
      x = (anchorX - child.width / 2).clamp(minX, math.max(minX, size.width - child.width));
    }
    return Offset(x, 0);
  }

  @override
  bool shouldRelayout(_CalloutLayout old) => old.anchorX != anchorX || old.minX != minX || old.gap != gap;
}

class _CalloutBox extends StatelessWidget {
  const _CalloutBox({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: SwSpace.md, vertical: SwSpace.sm),
      decoration: BoxDecoration(color: sw.colors.raised, borderRadius: SwRadius.smAll, boxShadow: sw.floatingShadow),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: children),
    );
  }
}

class _YAxisLabels extends StatelessWidget {
  const _YAxisLabels({required this.ys, required this.labels, required this.style});

  final List<double> ys;
  final List<String> labels;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => CustomMultiChildLayout(
        delegate: _AxisLabelsDelegate(positions: ys, vertical: true),
        children: [
          for (var i = 0; i < labels.length; i++)
            LayoutId(id: i, child: Text(labels[i], style: style, maxLines: 1, softWrap: false)),
        ],
      );
}

class _XAxisLabels extends StatelessWidget {
  const _XAxisLabels({required this.labels, required this.style, required this.minX});

  final List<(double, String)> labels;
  final TextStyle style;
  final double minX;

  @override
  Widget build(BuildContext context) {
    final height = (MediaQuery.textScalerOf(context).scale(style.fontSize ?? 13) * (style.height ?? 1.25)).ceilToDouble();
    return SizedBox(
      height: height,
      child: CustomMultiChildLayout(
        delegate: _AxisLabelsDelegate(positions: [for (final l in labels) l.$1], vertical: false, minX: minX),
        children: [
          for (var i = 0; i < labels.length; i++)
            LayoutId(id: i, child: Text(labels[i].$2, style: style, maxLines: 1, softWrap: false)),
        ],
      ),
    );
  }
}

/// Centres each label on its position along the axis, kept inside the box. Vertical labels are
/// right-aligned against the plot.
class _AxisLabelsDelegate extends MultiChildLayoutDelegate {
  _AxisLabelsDelegate({required this.positions, required this.vertical, this.minX = 0});

  final List<double> positions;
  final bool vertical;
  final double minX;

  @override
  void performLayout(Size size) {
    for (var i = 0; i < positions.length; i++) {
      if (!hasChild(i)) continue;
      final s = layoutChild(i, BoxConstraints.loose(size));
      if (vertical) {
        final y = (positions[i] - s.height / 2).clamp(0.0, math.max(0.0, size.height - s.height)).toDouble();
        positionChild(i, Offset(size.width - s.width, y));
      } else {
        final x = (positions[i] - s.width / 2).clamp(minX, math.max(minX, size.width - s.width)).toDouble();
        positionChild(i, Offset(x, 0));
      }
    }
  }

  @override
  bool shouldRelayout(_AxisLabelsDelegate old) =>
      old.vertical != vertical || old.minX != minX || !_listEquals(old.positions, positions);
}

bool _listEquals(List<double> a, List<double> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

class _RulePainter extends CustomPainter {
  _RulePainter({required this.x, required this.top, required this.bottom, required this.color});

  final double x;
  final double top;
  final double bottom;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawLine(Offset(x, top), Offset(x, bottom), Paint()
      ..color = color
      ..strokeWidth = 1);
  }

  @override
  bool shouldRepaint(_RulePainter old) => old.x != x || old.top != top || old.bottom != bottom || old.color != color;
}

/// The selected point(s): a larger dot with a 2dp ring in the surface colour.
class _DotsPainter extends CustomPainter {
  _DotsPainter({required this.dots, required this.ring});

  final List<(Offset, Color)> dots;
  final Color ring;

  @override
  void paint(Canvas canvas, Size size) {
    for (final (o, color) in dots) {
      canvas.drawCircle(o, 7, Paint()..color = ring);
      canvas.drawCircle(o, 5, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_DotsPainter old) => true;
}

class _Legend extends StatelessWidget {
  const _Legend({required this.items, this.lineKey = false});

  final List<(String, Color)> items;
  final bool lineKey;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    return Wrap(
      spacing: SwSpace.lg,
      runSpacing: SwSpace.xs,
      children: [
        for (final (label, color) in items)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              lineKey ? _LineKey(color: color) : _Swatch(color: color),
              const SizedBox(width: SwSpace.sm),
              Text(label, style: sw.text.caption.copyWith(color: sw.colors.muted)),
            ],
          ),
      ],
    );
  }
}

class _LineKey extends StatelessWidget {
  const _LineKey({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: 14,
        height: 2,
        decoration: BoxDecoration(color: color, borderRadius: SwRadius.fullAll),
      );
}

class _Swatch extends StatelessWidget {
  const _Swatch({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: color, borderRadius: const BorderRadius.all(Radius.circular(3))),
      );
}
