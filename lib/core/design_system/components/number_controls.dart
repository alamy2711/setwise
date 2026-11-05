import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../units/number_format.dart';
import '../theme/setwise_theme.dart';
import '../tokens/metrics.dart';
import 'button.dart';
import 'overlays.dart';
import 'pressable.dart';

/// −  value  +  stepper. Holding a button repeats, speeding up the longer it is held.
/// Exposed to screen readers as an adjustable value (swipe up/down).
class SwNumberStepper extends StatefulWidget {
  const SwNumberStepper({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
    required this.decreaseLabel,
    required this.increaseLabel,
    this.step = 1,
    this.min = 0,
    this.max,
    this.unit,
    this.onTapValue,
  });

  final double value;
  final ValueChanged<double> onChanged;
  final String label;
  final String decreaseLabel;
  final String increaseLabel;
  final double step;
  final double min;
  final double? max;
  final String? unit;

  /// Tapping the number itself, e.g. to open the keypad.
  final VoidCallback? onTapValue;

  @override
  State<SwNumberStepper> createState() => _SwNumberStepperState();
}

class _SwNumberStepperState extends State<SwNumberStepper> {
  Timer? _repeat;
  late double _value = widget.value;

  @override
  void didUpdateWidget(SwNumberStepper old) {
    super.didUpdateWidget(old);
    if (_repeat == null) _value = widget.value;
  }

  @override
  void dispose() {
    _repeat?.cancel();
    super.dispose();
  }

  void _step(int direction) {
    final next = stepValue(_value, widget.step, direction: direction, min: widget.min, max: widget.max);
    if (next == _value) return;
    swHaptic(SwHaptic.selection);
    setState(() => _value = next);
    widget.onChanged(next);
  }

  void _startRepeat(int direction) {
    var ticks = 0;
    _repeat?.cancel();
    _repeat = Timer.periodic(const Duration(milliseconds: 60), (t) {
      ticks++;
      // Slow for the first ~0.5s, then every tick.
      if (ticks < 8 && ticks % 3 != 0) return;
      _step(direction);
    });
  }

  void _stopRepeat() {
    _repeat?.cancel();
    _repeat = null;
  }

  Widget _button(IconData icon, String label, int direction, bool enabled) {
    final c = context.sw.colors;
    return GestureDetector(
      onLongPressStart: enabled ? (_) => _startRepeat(direction) : null,
      onLongPressEnd: (_) => _stopRepeat(),
      onLongPressCancel: _stopRepeat,
      child: SwPressable(
        onTap: enabled ? () => _step(direction) : null,
        borderRadius: SwRadius.mdAll,
        semanticLabel: label,
        pressedScale: 0.9,
        child: Container(
          width: SwSize.touch,
          height: SwSize.touch,
          decoration: BoxDecoration(color: c.raised, borderRadius: SwRadius.mdAll),
          child: Icon(icon, size: SwSize.icon, color: enabled ? c.ink : c.faint),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final text = formatLogNumber(_value);
    final canDec = _value > widget.min;
    final canInc = widget.max == null || _value < widget.max!;
    return Semantics(
      label: widget.label,
      value: widget.unit == null ? text : '$text ${widget.unit}',
      increasedValue: formatLogNumber(stepValue(_value, widget.step, direction: 1, min: widget.min, max: widget.max)),
      decreasedValue: formatLogNumber(stepValue(_value, widget.step, direction: -1, min: widget.min, max: widget.max)),
      onIncrease: canInc ? () => _step(1) : null,
      onDecrease: canDec ? () => _step(-1) : null,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(child: _button(LucideIcons.minus, widget.decreaseLabel, -1, canDec)),
          SwPressable(
            onTap: widget.onTapValue,
            borderRadius: SwRadius.smAll,
            isButton: widget.onTapValue != null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 88, minHeight: SwSize.touch),
              child: Center(
                child: Text.rich(
                  TextSpan(children: [
                    TextSpan(text: text, style: sw.text.numberL),
                    if (widget.unit != null)
                      TextSpan(text: ' ${widget.unit}', style: sw.text.caption.copyWith(color: sw.colors.muted)),
                  ]),
                ),
              ),
            ),
          ),
          ExcludeSemantics(child: _button(LucideIcons.plus, widget.increaseLabel, 1, canInc)),
        ],
      ),
    );
  }
}

/// Labels for [showSwNumberPad], supplied by the caller from l10n.
class SwNumberPadLabels {
  const SwNumberPadLabels({
    required this.done,
    required this.backspace,
    required this.decrease,
    required this.increase,
  });

  final String done;
  final String backspace;
  final String decrease;
  final String increase;
}

/// Opens Setwise's keypad sheet for one number (weight, reps, seconds). Returns the new value,
/// or null if dismissed. Faster than the system keyboard and never covers the set being edited.
Future<double?> showSwNumberPad({
  required BuildContext context,
  required String title,
  required double? initial,
  required SwNumberPadLabels labels,
  String? unit,
  double step = 1,
  bool allowDecimal = true,
  double? max,
}) {
  return showSwSheet<double>(
    context: context,
    title: title,
    builder: (context) => _NumberPad(
      initial: initial,
      unit: unit,
      step: step,
      allowDecimal: allowDecimal,
      max: max,
      labels: labels,
    ),
  );
}

class _NumberPad extends StatefulWidget {
  const _NumberPad({
    required this.initial,
    required this.unit,
    required this.step,
    required this.allowDecimal,
    required this.labels,
    this.max,
  });

  final double? initial;
  final String? unit;
  final double step;
  final bool allowDecimal;
  final SwNumberPadLabels labels;
  final double? max;

  @override
  State<_NumberPad> createState() => _NumberPadState();
}

class _NumberPadState extends State<_NumberPad> {
  late String _text = widget.initial == null ? '' : formatLogNumber(widget.initial!);

  /// The first key press replaces the pre-filled value instead of appending to it.
  bool _replaceOnType = true;

  double? get _value => parseLogNumber(_text);

  void _key(String k) {
    swHaptic(SwHaptic.selection);
    setState(() {
      if (_replaceOnType) {
        _text = '';
        _replaceOnType = false;
      }
      if (k == '.') {
        if (!widget.allowDecimal || _text.contains('.')) return;
        _text = _text.isEmpty ? '0.' : '$_text.';
        return;
      }
      final next = _text == '0' ? k : '$_text$k';
      final decimals = next.contains('.') ? next.split('.').last.length : 0;
      if (decimals > 2 || next.replaceAll('.', '').length > 6) return;
      final v = parseLogNumber(next);
      if (v != null && widget.max != null && v > widget.max!) return;
      _text = next;
    });
  }

  void _backspace() {
    swHaptic(SwHaptic.selection);
    setState(() {
      _replaceOnType = false;
      if (_text.isNotEmpty) _text = _text.substring(0, _text.length - 1);
    });
  }

  void _nudge(int direction) {
    swHaptic(SwHaptic.selection);
    setState(() {
      _replaceOnType = false;
      _text = formatLogNumber(stepValue(_value ?? 0, widget.step, direction: direction, max: widget.max));
    });
  }

  Widget _keyCell(String label, {VoidCallback? onTap, IconData? icon, String? semantic}) {
    final sw = context.sw;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(SwSpace.xs),
        child: SwPressable(
          onTap: onTap ?? () => _key(label),
          borderRadius: SwRadius.mdAll,
          semanticLabel: semantic ?? label,
          pressedScale: 0.94,
          child: Container(
            height: 56,
            decoration: BoxDecoration(color: sw.colors.raised, borderRadius: SwRadius.mdAll),
            alignment: Alignment.center,
            child: icon != null
                ? Icon(icon, size: 22, color: sw.colors.ink)
                : Text(label, style: sw.text.numberL.copyWith(fontSize: 24)),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final display = _text.isEmpty ? '0' : _text;
    return Shortcuts(
      shortcuts: {
        for (var d = 0; d <= 9; d++) SingleActivator(LogicalKeyboardKey(0x00000030 + d)): _DigitIntent('$d'),
        const SingleActivator(LogicalKeyboardKey.period): const _DigitIntent('.'),
        const SingleActivator(LogicalKeyboardKey.backspace): const _BackspaceIntent(),
        const SingleActivator(LogicalKeyboardKey.enter): const _DoneIntent(),
      },
      child: Actions(
        actions: {
          _DigitIntent: CallbackAction<_DigitIntent>(onInvoke: (i) => _key(i.digit)),
          _BackspaceIntent: CallbackAction<_BackspaceIntent>(onInvoke: (_) => _backspace()),
          _DoneIntent: CallbackAction<_DoneIntent>(onInvoke: (_) => Navigator.of(context).pop(_value)),
        },
        child: Focus(
          autofocus: true,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(SwSpace.md, 0, SwSpace.md, SwSpace.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: SwSpace.md),
                  child: Row(
                    children: [
                      SwIconButton(
                        icon: LucideIcons.minus,
                        semanticLabel: widget.labels.decrease,
                        filled: true,
                        onPressed: () => _nudge(-1),
                      ),
                      Expanded(
                        child: Semantics(
                          liveRegion: true,
                          child: Text.rich(
                            TextSpan(children: [
                              TextSpan(
                                text: display,
                                style: sw.text.numberXL.copyWith(
                                  fontSize: 44,
                                  height: 1.1,
                                  color: _replaceOnType ? sw.colors.muted : sw.colors.ink,
                                ),
                              ),
                              if (widget.unit != null)
                                TextSpan(
                                  text: ' ${widget.unit}',
                                  style: sw.text.body.copyWith(color: sw.colors.muted),
                                ),
                            ]),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                      SwIconButton(
                        icon: LucideIcons.plus,
                        semanticLabel: widget.labels.increase,
                        filled: true,
                        onPressed: () => _nudge(1),
                      ),
                    ],
                  ),
                ),
                for (final row in const [
                  ['1', '2', '3'],
                  ['4', '5', '6'],
                  ['7', '8', '9'],
                ])
                  Row(children: [for (final k in row) _keyCell(k)]),
                Row(
                  children: [
                    if (widget.allowDecimal) _keyCell('.') else const Expanded(child: SizedBox()),
                    _keyCell('0'),
                    _keyCell('', icon: LucideIcons.delete, onTap: _backspace, semantic: widget.labels.backspace),
                  ],
                ),
                const SizedBox(height: SwSpace.md),
                SwButton(
                  label: widget.labels.done,
                  expand: true,
                  onPressed: () => Navigator.of(context).pop(_value),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DigitIntent extends Intent {
  const _DigitIntent(this.digit);
  final String digit;
}

class _BackspaceIntent extends Intent {
  const _BackspaceIntent();
}

class _DoneIntent extends Intent {
  const _DoneIntent();
}
