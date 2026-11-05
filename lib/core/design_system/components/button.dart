import 'package:flutter/material.dart';

import '../theme/setwise_theme.dart';
import '../tokens/metrics.dart';
import 'pressable.dart';
import '../icons/sw_icons.dart';

enum SwButtonVariant {
  /// The one main action on a screen. Ink fill.
  primary,

  /// Reserved for completing or recording data (finish workout, save record).
  accent,

  /// Secondary actions. Raised tone fill.
  secondary,

  /// Low-emphasis text action.
  ghost,

  /// Destructive confirmation.
  destructive,
}

enum SwButtonSize { regular, compact }

/// Setwise button. A null [onPressed] renders it disabled; [loading] shows progress and blocks taps.
class SwButton extends StatelessWidget {
  const SwButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = SwButtonVariant.primary,
    this.size = SwButtonSize.regular,
    this.icon,
    this.expand = false,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final SwButtonVariant variant;
  final SwButtonSize size;
  final SwIconData? icon;
  final bool expand;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final c = sw.colors;
    final enabled = onPressed != null && !loading;
    final (Color bg, Color fg) = switch (variant) {
      SwButtonVariant.primary => (c.primary, c.onPrimary),
      SwButtonVariant.accent => (c.accent, c.onAccent),
      SwButtonVariant.secondary => (c.raised, c.ink),
      SwButtonVariant.ghost => (const Color(0x00000000), c.ink),
      SwButtonVariant.destructive => (c.negativeSoft, c.negative),
    };
    final height = size == SwButtonSize.regular ? SwSize.button : SwSize.buttonCompact;
    final hPad = size == SwButtonSize.regular ? SwSpace.xxl : SwSpace.lg;
    final radius = size == SwButtonSize.regular ? SwRadius.mdAll : SwRadius.smAll;
    final textStyle = sw.text.label.copyWith(color: fg);

    final content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading)
          SizedBox.square(
            dimension: SwSize.iconSmall,
            child: CircularProgressIndicator(strokeWidth: 2, color: fg),
          )
        else if (icon != null)
          SwIcon(icon, size: SwSize.icon, color: fg),
        if (loading || icon != null) const SizedBox(width: SwSpace.sm),
        Flexible(child: Text(label, style: textStyle, overflow: TextOverflow.ellipsis, maxLines: 1)),
      ],
    );

    final box = AnimatedOpacity(
      opacity: enabled || loading ? 1 : 0.4,
      duration: SwMotion.duration(context, SwMotion.fast),
      child: Container(
        constraints: BoxConstraints(minHeight: height, minWidth: height),
        padding: EdgeInsets.symmetric(horizontal: hPad),
        decoration: BoxDecoration(color: bg, borderRadius: radius),
        alignment: Alignment.center,
        child: content,
      ),
    );

    // Compact buttons keep a 48dp hit target even though they draw 40dp tall.
    final target = size == SwButtonSize.compact
        ? ConstrainedBox(
            constraints: const BoxConstraints(minHeight: SwSize.touch),
            child: Center(widthFactor: 1, child: box),
          )
        : box;

    return SwPressable(
      onTap: enabled ? onPressed : null,
      borderRadius: radius,
      haptic: variant == SwButtonVariant.accent ? SwHaptic.light : SwHaptic.none,
      semanticLabel: label,
      child: target,
    );
  }
}

/// A 48dp square icon button. [semanticLabel] is required: icon-only controls need a name.
class SwIconButton extends StatelessWidget {
  const SwIconButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.filled = false,
    this.color,
    this.size = SwSize.touch,
  });

  final SwIconData icon;
  final String semanticLabel;
  final VoidCallback? onPressed;
  final bool filled;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.sw.colors;
    return Tooltip(
      message: semanticLabel,
      excludeFromSemantics: true,
      child: SwPressable(
        onTap: onPressed,
        borderRadius: SwRadius.fullAll,
        semanticLabel: semanticLabel,
        pressedScale: 0.92,
        child: SizedBox.square(
          dimension: size,
          child: Center(
            child: Container(
              width: size - 8,
              height: size - 8,
              decoration: BoxDecoration(
                color: filled ? c.raised : null,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: SwIcon(
                icon,
                size: SwSize.icon,
                color: onPressed == null ? c.faint : (color ?? c.ink),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
