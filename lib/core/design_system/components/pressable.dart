import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/setwise_theme.dart';
import '../tokens/metrics.dart';

/// Haptic feedback levels used across components.
enum SwHaptic { none, selection, light, medium }

void swHaptic(SwHaptic h) {
  switch (h) {
    case SwHaptic.none:
      return;
    case SwHaptic.selection:
      HapticFeedback.selectionClick();
    case SwHaptic.light:
      HapticFeedback.lightImpact();
    case SwHaptic.medium:
      HapticFeedback.mediumImpact();
  }
}

/// The interaction primitive behind every tappable Setwise component.
///
/// Gives press feedback (a slight scale), a visible focus ring for keyboard users, activation with
/// Enter/Space, optional haptics, and button semantics. A null [onTap] disables it.
class SwPressable extends StatefulWidget {
  const SwPressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.borderRadius = SwRadius.mdAll,
    this.haptic = SwHaptic.none,
    this.semanticLabel,
    this.isButton = true,
    this.selected,
    this.pressedScale = 0.97,
    this.focusNode,
    this.autofocus = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final BorderRadius borderRadius;
  final SwHaptic haptic;
  final String? semanticLabel;
  final bool isButton;
  final bool? selected;
  final double pressedScale;
  final FocusNode? focusNode;
  final bool autofocus;

  @override
  State<SwPressable> createState() => _SwPressableState();
}

class _SwPressableState extends State<SwPressable> {
  bool _pressed = false;
  bool _focused = false;

  bool get _enabled => widget.onTap != null || widget.onLongPress != null;

  void _activate() {
    if (widget.onTap == null) return;
    swHaptic(widget.haptic);
    widget.onTap!();
  }

  void _setPressed(bool v) {
    if (_pressed != v && mounted) setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.sw.colors;
    final duration = SwMotion.duration(context, SwMotion.fast);
    Widget child = AnimatedScale(
      scale: _pressed ? widget.pressedScale : 1,
      duration: duration,
      curve: SwMotion.standard,
      child: widget.child,
    );
    child = DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: widget.borderRadius,
        border: _focused
            ? Border.all(color: colors.accent, width: SwSize.focusRing)
            : Border.all(color: const Color(0x00000000), width: SwSize.focusRing),
      ),
      child: child,
    );
    return Semantics(
      container: true,
      button: widget.isButton,
      enabled: _enabled,
      focusable: _enabled,
      selected: widget.selected,
      label: widget.semanticLabel,
      onTap: widget.onTap == null ? null : _activate,
      onLongPress: widget.onLongPress,
      excludeSemantics: widget.semanticLabel != null,
      child: FocusableActionDetector(
        enabled: _enabled,
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
        mouseCursor: _enabled ? SystemMouseCursors.click : MouseCursor.defer,
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
            _activate();
            return null;
          }),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTapDown: _enabled ? (_) => _setPressed(true) : null,
          onTapUp: _enabled ? (_) => _setPressed(false) : null,
          onTapCancel: _enabled ? () => _setPressed(false) : null,
          onTap: widget.onTap == null ? null : _activate,
          onLongPress: widget.onLongPress == null
              ? null
              : () {
                  _setPressed(false);
                  swHaptic(SwHaptic.medium);
                  widget.onLongPress!();
                },
          child: child,
        ),
      ),
    );
  }
}
