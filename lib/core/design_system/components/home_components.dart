import 'dart:async';

import 'package:flutter/material.dart';

import '../body/body_map.dart';
import '../icons/sw_icons.dart';
import '../theme/setwise_theme.dart';
import '../tokens/metrics.dart';
import 'pressable.dart';

export 'home_icons.dart';

/// The one main action, standing alone: full width, 56 tall, pill-shaped, filled with the accent.
class HomeActionButton extends StatelessWidget {
  const HomeActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.semanticLabel,
    this.leading,
    this.trailing,
    this.tone = HomeActionTone.accent,
  });

  final String label;
  final VoidCallback? onPressed;
  final SwIconData? icon;
  final String? semanticLabel;

  /// Replaces [icon], e.g. an exercise thumbnail.
  final Widget? leading;
  final Widget? trailing;
  final HomeActionTone tone;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final c = sw.colors;
    final (bg, fg) = switch (tone) {
      HomeActionTone.accent => (c.accent, c.onAccent),
      HomeActionTone.raised => (c.raised, c.ink),
    };
    return SwPressable(
      onTap: onPressed,
      haptic: SwHaptic.light,
      borderRadius: SwRadius.fullAll,
      semanticLabel: semanticLabel ?? label,
      pressedScale: 0.97,
      child: Opacity(
        opacity: onPressed == null ? 0.4 : 1,
        child: Container(
          height: SwSize.button,
          padding: EdgeInsets.only(left: leading != null ? SwSpace.xs : SwSpace.xxl, right: SwSpace.xl),
          decoration: BoxDecoration(color: bg, borderRadius: SwRadius.fullAll),
          child: Row(
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: SwSpace.md)],
              if (leading == null) const Spacer(),
              if (leading == null && icon != null) ...[
                SwIcon(icon, size: SwSize.icon, color: fg),
                const SizedBox(width: SwSpace.sm),
              ],
              if (leading == null)
                Text(label, style: sw.text.label.copyWith(color: fg, fontSize: 16))
              else
                Expanded(
                  child: Text(
                    label,
                    style: sw.text.label.copyWith(color: fg, fontSize: 16),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              if (leading == null) const Spacer(),
              ?trailing,
            ],
          ),
        ),
      ),
    );
  }
}

enum HomeActionTone { accent, raised }

/// A big figure with a small unit after it and a short label under it: "52 min", "Sets".
class HomeStat extends StatelessWidget {
  const HomeStat({super.key, required this.value, this.unit, this.label, this.large = false, this.color});

  final String value;
  final String? unit;
  final String? label;
  final bool large;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final number = (large ? sw.text.numberL : sw.text.numberM.copyWith(fontSize: 22, height: 26 / 22));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text.rich(
          TextSpan(children: [
            TextSpan(text: value, style: number.copyWith(color: color ?? sw.colors.ink)),
            if (unit != null)
              TextSpan(
                text: ' $unit',
                style: sw.text.caption.copyWith(color: sw.colors.muted, fontWeight: FontWeight.w600),
              ),
          ]),
          maxLines: 1,
          overflow: TextOverflow.fade,
          softWrap: false,
        ),
        if (label != null) Text(label!, style: sw.text.caption.copyWith(color: sw.colors.muted), maxLines: 1),
      ],
    );
  }
}

/// The body map in a rounded tile: a workout's or plan's muscles as heat (0..1 per muscle).
class HomeHeatThumb extends StatelessWidget {
  const HomeHeatThumb({
    super.key,
    required this.heat,
    this.size = 56,
    this.width,
    this.view = BodyMapView.both,
    this.focus = false,
    this.color,
  });

  final Map<String, double> heat;
  final double size;

  /// Wider than tall, e.g. front and back side by side. Defaults to [size].
  final double? width;
  final BodyMapView view;
  final bool focus;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    return ExcludeSemantics(
      child: Container(
        width: width ?? size,
        height: size,
        padding: EdgeInsets.all(size * 0.06),
        decoration: BoxDecoration(color: color ?? sw.colors.raised, borderRadius: BorderRadius.circular(size * 0.26)),
        child: SwBodyMap(intensity: heat, view: view, focus: focus),
      ),
    );
  }
}

/// A section title in v2: heading-sized, with an optional compact action at the right.
class HomeSectionTitle extends StatelessWidget {
  const HomeSectionTitle({super.key, required this.title, this.actionLabel, this.onAction, this.trailing, this.top});

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Widget? trailing;
  final double? top;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    return Padding(
      padding: EdgeInsets.fromLTRB(SwSpace.gutter, top ?? SwSpace.md, SwSpace.xs, SwSpace.xs),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: SwSize.touch),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  style: sw.text.heading.copyWith(fontSize: 19),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            ?trailing,
            if (actionLabel != null)
              SwPressable(
                onTap: onAction,
                borderRadius: SwRadius.fullAll,
                semanticLabel: actionLabel,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: SwSize.touch),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: SwSpace.md),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(actionLabel!, style: sw.text.label.copyWith(color: sw.colors.accent)),
                        const SizedBox(width: SwSpace.xxs),
                        SwIcon(SwIcons.chevronRight, size: SwSize.iconSmall, color: sw.colors.accent),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// −  value  +  for values that aren't plain numbers (a clock, hours slept) or may be empty.
///
/// [value] is what shows; [ghost] draws it faint, a suggestion one tap on the value accepts.
/// Holding a button repeats. Screen readers get the value and both buttons.
class HomeStepper extends StatefulWidget {
  const HomeStepper({
    super.key,
    required this.value,
    required this.label,
    required this.decreaseLabel,
    required this.increaseLabel,
    required this.onStep,
    this.unit,
    this.ghost = false,
    this.onTapValue,
    this.canDecrease = true,
    this.canIncrease = true,
    this.compact = false,
    this.valueWidth,
    this.large = false,
  });

  final String value;
  final String? unit;
  final String label;
  final String decreaseLabel;
  final String increaseLabel;

  /// −1 or +1.
  final ValueChanged<int> onStep;
  final bool ghost;
  final VoidCallback? onTapValue;
  final bool canDecrease;
  final bool canIncrease;

  /// 40 wide buttons instead of 48 (still 48 tall), for rows of steppers.
  final bool compact;
  final double? valueWidth;

  /// The value in [SwTypography.numberL] instead of numberM.
  final bool large;

  @override
  State<HomeStepper> createState() => _HomeStepperState();
}

class _HomeStepperState extends State<HomeStepper> {
  Timer? _repeat;

  @override
  void dispose() {
    _repeat?.cancel();
    super.dispose();
  }

  void _step(int direction) {
    swHaptic(SwHaptic.selection);
    widget.onStep(direction);
  }

  void _startRepeat(int direction) {
    var ticks = 0;
    _repeat?.cancel();
    _repeat = Timer.periodic(const Duration(milliseconds: 90), (_) {
      ticks++;
      if (ticks < 6 && ticks % 3 != 0) return;
      if ((direction < 0 && !widget.canDecrease) || (direction > 0 && !widget.canIncrease)) return;
      _step(direction);
    });
  }

  void _stopRepeat() {
    _repeat?.cancel();
    _repeat = null;
  }

  Widget _button(SwIconData icon, String label, int direction, bool enabled) {
    final c = context.sw.colors;
    final w = widget.compact ? 40.0 : SwSize.touch;
    return GestureDetector(
      onLongPressStart: enabled ? (_) => _startRepeat(direction) : null,
      onLongPressEnd: (_) => _stopRepeat(),
      onLongPressCancel: _stopRepeat,
      child: SwPressable(
        onTap: enabled ? () => _step(direction) : null,
        borderRadius: SwRadius.fullAll,
        semanticLabel: label,
        pressedScale: 0.88,
        child: SizedBox(
          width: w,
          height: SwSize.touch,
          child: Center(
            child: Container(
              width: widget.compact ? 36 : 40,
              height: widget.compact ? 36 : 40,
              decoration: BoxDecoration(color: c.raised, shape: BoxShape.circle),
              child: SwIcon(icon, size: widget.compact ? 16 : 18, color: enabled ? c.ink : c.faint),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final c = sw.colors;
    final base = widget.large ? sw.text.numberL : sw.text.numberM.copyWith(fontSize: 22, height: 26 / 22);
    final shown = widget.unit == null ? widget.value : '${widget.value} ${widget.unit}';
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _button(SwIcons.minus, widget.decreaseLabel, -1, widget.canDecrease),
          Semantics(
            label: widget.onTapValue == null ? '${widget.label}, $shown' : null,
            excludeSemantics: widget.onTapValue == null,
            child: SwPressable(
              onTap: widget.onTapValue,
              borderRadius: SwRadius.smAll,
              isButton: widget.onTapValue != null,
              semanticLabel: widget.onTapValue == null ? null : '${widget.label}, $shown',
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: widget.valueWidth ?? 56, minHeight: SwSize.touch),
                child: Center(
                  child: Text.rich(
                    TextSpan(children: [
                      TextSpan(text: widget.value, style: base.copyWith(color: widget.ghost ? c.faint : c.ink)),
                      if (widget.unit != null)
                        TextSpan(
                          text: ' ${widget.unit}',
                          style: sw.text.caption.copyWith(color: c.muted, fontWeight: FontWeight.w600),
                        ),
                    ]),
                    maxLines: 1,
                  ),
                ),
              ),
            ),
          ),
          _button(SwIcons.plus, widget.increaseLabel, 1, widget.canIncrease),
        ],
      ),
    );
  }
}

/// A round icon badge on a tinted disc, for group headers and rows.
class HomeIconBadge extends StatelessWidget {
  const HomeIconBadge({super.key, required this.icon, this.size = 36, this.color, this.background});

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
      decoration: BoxDecoration(color: background ?? c.raised, borderRadius: BorderRadius.circular(size * 0.34)),
      alignment: Alignment.center,
      child: SwIcon(icon, size: size * 0.55, color: color ?? c.ink),
    );
  }
}
