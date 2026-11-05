import 'dart:async';

import 'package:flutter/material.dart';

import '../../units/number_format.dart';
import '../icons/sw_icons.dart';
import '../theme/setwise_theme.dart';
import '../tokens/metrics.dart';
import 'pressable.dart';

// Controls for logging a set in focus mode: one big value with steppers, the set dots, the Done
// button and the rest panel. They know nothing about workouts; the workout screen feeds them.

/// One big value of the current set (load, reps, time or distance): the number, its unit and the
/// change from last time, with large − and + buttons. Tapping the number opens a keypad
/// ([onTapValue]); holding a button repeats. Screen readers get an adjustable value.
///
/// Steps are shown at once and reported through [onChanged]; the shown value follows [value]
/// again once the caller's data catches up.
class SwBigValue extends StatefulWidget {
  const SwBigValue({
    super.key,
    required this.value,
    required this.unit,
    required this.onChanged,
    required this.label,
    required this.decreaseLabel,
    required this.increaseLabel,
    this.format = _plain,
    this.step = 1,
    this.min = 0,
    this.max,
    this.isSuggestion = false,
    this.done = false,
    this.delta,
    this.deltaIsBetter,
    this.onTapValue,
    this.onLongPress,
  });

  /// Null shows a dash; the first + starts from [min].
  final double? value;
  final String unit;
  final String Function(double) format;
  final ValueChanged<double> onChanged;

  /// What the value is, for screen readers ("Weight", "Reps").
  final String label;
  final String decreaseLabel;
  final String increaseLabel;
  final double step;
  final double min;
  final double? max;

  /// Last time's value, not yet confirmed: drawn faint.
  final bool isSuggestion;

  /// The set is ticked: drawn in the accent, today's data.
  final bool done;

  /// "+2.5" against last time, with its colour.
  final String? delta;
  final bool? deltaIsBetter;
  final VoidCallback? onTapValue;
  final VoidCallback? onLongPress;

  static String _plain(double v) => formatLogNumber(v);

  @override
  State<SwBigValue> createState() => _SwBigValueState();
}

class _SwBigValueState extends State<SwBigValue> {
  Timer? _repeat;

  /// The value after the user's latest steps, until [SwBigValue.value] catches up.
  double? _pending;
  int _inflight = 0;

  double? get _shown => _pending ?? widget.value;

  @override
  void didUpdateWidget(SwBigValue old) {
    super.didUpdateWidget(old);
    if (_pending == null || widget.value == old.value) return;
    _inflight = _inflight > 0 ? _inflight - 1 : 0;
    if (widget.value == _pending || _inflight == 0) {
      _pending = null;
      _inflight = 0;
    }
  }

  @override
  void dispose() {
    _repeat?.cancel();
    super.dispose();
  }

  double _next(int direction) =>
      stepValue(_shown ?? widget.min, widget.step, direction: direction, min: widget.min, max: widget.max);

  bool get _canDec => _shown != null && _shown! > widget.min;
  bool get _canInc => widget.max == null || (_shown ?? widget.min) < widget.max!;

  void _step(int direction) {
    final from = _shown;
    final next = from == null && direction > 0 && widget.min > 0 ? widget.min : _next(direction);
    if (next == from) return;
    swHaptic(SwHaptic.selection);
    setState(() {
      _pending = next;
      _inflight++;
    });
    widget.onChanged(next);
  }

  void _startRepeat(int direction) {
    var ticks = 0;
    _repeat?.cancel();
    _repeat = Timer.periodic(const Duration(milliseconds: 70), (_) {
      ticks++;
      // Slow for the first half second, then every tick.
      if (ticks < 8 && ticks % 3 != 0) return;
      _step(direction);
    });
  }

  void _stopRepeat() {
    _repeat?.cancel();
    _repeat = null;
  }

  Widget _button(SwIconData icon, String label, int direction, bool enabled) {
    final c = context.sw.colors;
    return Expanded(
      child: GestureDetector(
        onLongPressStart: enabled ? (_) => _startRepeat(direction) : null,
        onLongPressEnd: (_) => _stopRepeat(),
        onLongPressCancel: _stopRepeat,
        child: SwPressable(
          onTap: enabled ? () => _step(direction) : null,
          borderRadius: SwRadius.mdAll,
          semanticLabel: label,
          pressedScale: 0.92,
          child: Container(
            height: 52,
            decoration: BoxDecoration(color: c.raised, borderRadius: SwRadius.mdAll),
            alignment: Alignment.center,
            child: SwIcon(icon, size: 26, color: enabled ? c.ink : c.faint, strokeWidth: 2),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final c = sw.colors;
    final shown = _shown;
    final text = shown == null ? '–' : widget.format(shown);
    final faint = shown == null || (widget.isSuggestion && _pending == null);
    final color = faint ? c.faint : (widget.done ? c.accent : c.ink);
    final delta = _pending == null && !widget.isSuggestion ? widget.delta : null;

    return Semantics(
      container: true,
      label: widget.label,
      value: shown == null ? '–' : '$text ${widget.unit}',
      increasedValue: '${widget.format(_next(1))} ${widget.unit}',
      decreasedValue: shown == null ? null : '${widget.format(_next(-1))} ${widget.unit}',
      onIncrease: _canInc ? () => _step(1) : null,
      onDecrease: _canDec ? () => _step(-1) : null,
      onTap: widget.onTapValue,
      onLongPress: widget.onLongPress,
      child: Container(
        padding: const EdgeInsets.all(SwSpace.sm),
        decoration: BoxDecoration(color: c.surface, borderRadius: SwRadius.lgAll),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ExcludeSemantics(
              child: SwPressable(
                onTap: widget.onTapValue,
                onLongPress: widget.onLongPress,
                borderRadius: SwRadius.mdAll,
                pressedScale: 0.96,
                child: Padding(
                  padding: const EdgeInsets.only(top: SwSpace.xs, bottom: SwSpace.sm),
                  child: Column(
                    children: [
                      SizedBox(
                        height: 60,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: AnimatedDefaultTextStyle(
                            duration: SwMotion.duration(context, SwMotion.base),
                            style: sw.text.numberXL.copyWith(fontSize: 60, height: 1, color: color),
                            child: Text(text, maxLines: 1),
                          ),
                        ),
                      ),
                      const SizedBox(height: SwSpace.xxs),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              widget.unit,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: sw.text.label.copyWith(color: c.muted),
                            ),
                          ),
                          if (delta != null) ...[
                            const SizedBox(width: SwSpace.sm),
                            Text(
                              delta,
                              style: sw.text.numberS.copyWith(
                                fontWeight: FontWeight.w700,
                                color: switch (widget.deltaIsBetter) {
                                  true => c.positive,
                                  false => c.negative,
                                  null => c.faint,
                                },
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            ExcludeSemantics(
              child: Row(
                children: [
                  _button(SwIcons.minus, widget.decreaseLabel, -1, _canDec),
                  const SizedBox(width: SwSpace.sm),
                  _button(SwIcons.plus, widget.increaseLabel, 1, _canInc),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// What kind of set a dot is: working sets are round and numbered, the others are rounded squares
/// with their own icon, so a warm-up never reads as a working set.
enum SwDotKind { working, warmup, drop, failure, backoff }

class SwSetDot {
  const SwSetDot({
    required this.done,
    required this.current,
    required this.kind,
    required this.semanticLabel,
    this.number,
    this.record = false,
  });

  /// Ticked: a filled plate with a check.
  final bool done;

  /// The set the big numbers show: larger, with a ring.
  final bool current;
  final SwDotKind kind;

  /// The working set's number, drawn while it is to do.
  final int? number;

  /// A personal record: the done dot shows the record icon.
  final bool record;
  final String semanticLabel;
}

/// The sets of one exercise as a row of plates: done, current and to do, with an add button at
/// the end. Tap a dot to make it current; long-press for its options.
class SwSetDots extends StatelessWidget {
  const SwSetDots({
    super.key,
    required this.dots,
    required this.onTap,
    required this.onAdd,
    required this.addLabel,
    this.onLongPress,
  });

  final List<SwSetDot> dots;
  final ValueChanged<int> onTap;
  final ValueChanged<int>? onLongPress;
  final VoidCallback onAdd;
  final String addLabel;

  static SwIconData? _icon(SwSetDot d) {
    if (d.done) return d.record ? SwIcons.record : SwIcons.check;
    return switch (d.kind) {
      SwDotKind.working => null,
      SwDotKind.warmup => SwIcons.fire,
      SwDotKind.drop => SwIcons.dropSet,
      SwDotKind.failure => SwIcons.circleAlert,
      SwDotKind.backoff => SwIcons.arrowDown,
    };
  }

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final c = sw.colors;
    final duration = SwMotion.duration(context, SwMotion.base);

    Widget dot(int i) {
      final d = dots[i];
      final done = d.done;
      final current = d.current;
      final round = d.kind == SwDotKind.working;
      final size = current ? 40.0 : 32.0;
      final icon = _icon(d);
      final fg = done ? c.onAccent : (current ? c.accent : c.muted);
      return SwPressable(
        onTap: () => onTap(i),
        onLongPress: onLongPress == null ? null : () => onLongPress!(i),
        borderRadius: SwRadius.fullAll,
        semanticLabel: d.semanticLabel,
        selected: current,
        pressedScale: 0.88,
        child: SizedBox(
          width: SwSize.touch,
          height: SwSize.touch,
          child: Center(
            child: AnimatedContainer(
              duration: duration,
              curve: SwMotion.emphasized,
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: done ? c.accent : (current ? c.accentSoft : c.raised),
                borderRadius: BorderRadius.circular(round ? size / 2 : 10),
                border: current ? Border.all(color: done ? c.ink : c.accent, width: 2.5) : null,
              ),
              alignment: Alignment.center,
              child: icon != null
                  ? SwIcon(icon, size: current ? 20 : 17, color: fg, strokeWidth: done ? 2.2 : null)
                  : Text(
                      '${d.number ?? ''}',
                      style: sw.text.numberM.copyWith(fontSize: current ? 18 : 15, color: fg),
                    ),
            ),
          ),
        ),
      );
    }

    final add = SwPressable(
      onTap: onAdd,
      borderRadius: SwRadius.fullAll,
      semanticLabel: addLabel,
      pressedScale: 0.88,
      child: SizedBox(
        width: SwSize.touch,
        height: SwSize.touch,
        child: Center(
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: c.lineStrong, width: 1.5),
            ),
            alignment: Alignment.center,
            child: SwIcon(SwIcons.plus, size: 16, color: c.muted),
          ),
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: constraints.maxWidth),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [for (var i = 0; i < dots.length; i++) dot(i), add],
          ),
        ),
      ),
    );
  }
}

/// The one main action of the workout screen: a full-width pill at the bottom. [filled] uses the
/// accent; otherwise it is a raised secondary pill (for undoing a tick).
class SwDoneButton extends StatelessWidget {
  const SwDoneButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.semanticLabel,
    this.filled = true,
  });

  final String label;
  final SwIconData icon;
  final VoidCallback? onPressed;
  final String? semanticLabel;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final c = sw.colors;
    final fg = filled ? c.onAccent : c.ink;
    return SwPressable(
      onTap: onPressed,
      borderRadius: SwRadius.fullAll,
      haptic: SwHaptic.medium,
      semanticLabel: semanticLabel ?? label,
      pressedScale: 0.96,
      child: AnimatedContainer(
        duration: SwMotion.duration(context, SwMotion.base),
        height: 64,
        decoration: BoxDecoration(color: filled ? c.accent : c.raised, borderRadius: SwRadius.fullAll),
        padding: const EdgeInsets.symmetric(horizontal: SwSpace.xl),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SwIcon(icon, size: 26, color: fg, strokeWidth: 2.2),
            const SizedBox(width: SwSpace.sm),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: sw.text.heading.copyWith(fontSize: 22, color: fg),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Labels for [SwRestPanel], from l10n.
class SwRestLabels {
  const SwRestLabels({required this.rest, required this.less, required this.more, required this.skip});

  final String rest;
  final String less;
  final String more;
  final String skip;
}

/// The rest countdown as a bar that drains from right to left behind a big clock, with −15, +15
/// and skip at the thumb.
class SwRestPanel extends StatelessWidget {
  const SwRestPanel({
    super.key,
    required this.clock,
    required this.fraction,
    required this.labels,
    required this.onLess,
    required this.onMore,
    required this.onSkip,
  });

  /// "1:23".
  final String clock;

  /// Remaining over total, 0..1.
  final double fraction;
  final SwRestLabels labels;
  final VoidCallback onLess;
  final VoidCallback onMore;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final c = sw.colors;

    Widget round(String label, String semantic, VoidCallback onTap, {SwIconData? icon}) => SwPressable(
          onTap: onTap,
          borderRadius: SwRadius.fullAll,
          semanticLabel: semantic,
          pressedScale: 0.9,
          child: SizedBox.square(
            dimension: SwSize.touch,
            child: Container(
              decoration: BoxDecoration(color: c.surface, shape: BoxShape.circle),
              alignment: Alignment.center,
              child: icon != null
                  ? SwIcon(icon, size: 20, color: c.ink)
                  : Text(label, style: sw.text.numberM.copyWith(fontSize: 15)),
            ),
          ),
        );

    return ClipRRect(
      borderRadius: SwRadius.lgAll,
      child: Container(
        color: c.raised,
        height: 64,
        child: Stack(
          children: [
            Positioned.fill(
              child: Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: fraction.clamp(0.0, 1.0),
                  heightFactor: 1,
                  child: ColoredBox(color: c.accentSoft),
                ),
              ),
            ),
            Positioned(
              left: 0,
              bottom: 0,
              right: 0,
              child: Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: fraction.clamp(0.0, 1.0),
                  child: Container(height: 3, color: c.accent),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: SwSpace.lg, right: SwSpace.sm),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      container: true,
                      liveRegion: false,
                      label: '${labels.rest} $clock',
                      excludeSemantics: true,
                      child: Row(
                        children: [
                          SwIcon(SwIcons.restTimer, size: 22, color: c.accent),
                          const SizedBox(width: SwSpace.sm),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(clock, style: sw.text.numberXL.copyWith(fontSize: 36, height: 1)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  round('−15', labels.less, onLess),
                  const SizedBox(width: SwSpace.xs),
                  round('+15', labels.more, onMore),
                  const SizedBox(width: SwSpace.xs),
                  round('', labels.skip, onSkip, icon: SwIcons.x),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
