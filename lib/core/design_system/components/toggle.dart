import 'package:flutter/material.dart';

import '../theme/setwise_theme.dart';
import '../tokens/metrics.dart';
import 'pressable.dart';

/// On/off switch. On is an ink track: a setting is chrome, so it never takes the data accent.
///
/// Exposed to screen readers as a toggle with [semanticLabel]; Enter/Space toggle it from the
/// keyboard. A null [onChanged] disables it.
class SwSwitch extends StatelessWidget {
  const SwSwitch({super.key, required this.value, required this.onChanged, required this.semanticLabel});

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return _ToggleArea(
      value: value,
      onChanged: onChanged,
      label: semanticLabel,
      borderRadius: SwRadius.fullAll,
      child: SizedBox(
        width: SwSize.touch + SwSpace.sm,
        height: SwSize.touch,
        child: Center(child: _SwitchTrack(value: value, enabled: onChanged != null)),
      ),
    );
  }
}

/// A settings row: title, optional explanation, and a switch. The whole row toggles.
class SwSwitchRow extends StatelessWidget {
  const SwSwitchRow({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final enabled = onChanged != null;
    return _ToggleArea(
      value: value,
      onChanged: onChanged,
      label: title,
      hint: subtitle,
      borderRadius: SwRadius.mdAll,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: SwSize.setRow),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: SwSpace.lg, vertical: SwSpace.md),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: sw.text.subheading.copyWith(color: enabled ? sw.colors.ink : sw.colors.faint),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: SwSpace.xxs),
                      Text(subtitle!, style: sw.text.caption.copyWith(color: sw.colors.muted)),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: SwSpace.md),
              _SwitchTrack(value: value, enabled: enabled),
            ],
          ),
        ),
      ),
    );
  }
}

/// Semantics, focus ring, keyboard and pointer handling shared by the switch and the switch row.
class _ToggleArea extends StatefulWidget {
  const _ToggleArea({
    required this.value,
    required this.onChanged,
    required this.label,
    required this.borderRadius,
    required this.child,
    this.hint,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String label;
  final String? hint;
  final BorderRadius borderRadius;
  final Widget child;

  @override
  State<_ToggleArea> createState() => _ToggleAreaState();
}

class _ToggleAreaState extends State<_ToggleArea> {
  bool _focused = false;

  bool get _enabled => widget.onChanged != null;

  void _toggle() {
    if (!_enabled) return;
    swHaptic(SwHaptic.selection);
    widget.onChanged!(!widget.value);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.sw.colors;
    return Semantics(
      container: true,
      toggled: widget.value,
      enabled: _enabled,
      focusable: _enabled,
      label: widget.label,
      hint: widget.hint,
      onTap: _enabled ? _toggle : null,
      excludeSemantics: true,
      child: FocusableActionDetector(
        enabled: _enabled,
        mouseCursor: _enabled ? SystemMouseCursors.click : MouseCursor.defer,
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
            _toggle();
            return null;
          }),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: _enabled ? _toggle : null,
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: widget.borderRadius,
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

class _SwitchTrack extends StatelessWidget {
  const _SwitchTrack({required this.value, required this.enabled});

  final bool value;
  final bool enabled;

  static const double _width = 48;
  static const double _height = 28;
  static const double _thumb = 20;

  @override
  Widget build(BuildContext context) {
    final c = context.sw.colors;
    final duration = SwMotion.duration(context, SwMotion.fast);
    // Off is outlined with a faint thumb, on is a filled ink track: both clear 3:1 against the
    // surface (WCAG 1.4.11), and the thumb's size and position change too, not only colour.
    final thumbSize = value ? _thumb : _thumb - 6;
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: AnimatedContainer(
        duration: duration,
        curve: SwMotion.standard,
        width: _width,
        height: _height,
        padding: const EdgeInsets.symmetric(horizontal: 3),
        decoration: BoxDecoration(
          color: value ? c.primary : const Color(0x00000000),
          border: Border.all(color: value ? c.primary : c.faint, width: 2),
          borderRadius: SwRadius.fullAll,
        ),
        child: AnimatedAlign(
          duration: duration,
          curve: SwMotion.emphasized,
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: AnimatedContainer(
            duration: duration,
            width: thumbSize,
            height: thumbSize,
            decoration: BoxDecoration(color: value ? c.onPrimary : c.faint, shape: BoxShape.circle),
          ),
        ),
      ),
    );
  }
}
