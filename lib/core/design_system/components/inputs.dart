import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/setwise_theme.dart';
import '../tokens/metrics.dart';
import 'button.dart';
import 'pressable.dart';

/// Text field with a visible label above it, helper or error text below, and an optional unit
/// suffix. The label is never a placeholder.
class SwTextField extends StatefulWidget {
  const SwTextField({
    super.key,
    required this.label,
    this.controller,
    this.hint,
    this.helper,
    this.error,
    this.suffixText,
    this.keyboardType,
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
    this.inputFormatters,
    this.maxLines = 1,
    this.autofocus = false,
    this.enabled = true,
    this.textCapitalization = TextCapitalization.sentences,
  });

  final String label;
  final TextEditingController? controller;
  final String? hint;
  final String? helper;
  final String? error;
  final String? suffixText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final List<TextInputFormatter>? inputFormatters;
  final int? maxLines;
  final bool autofocus;
  final bool enabled;
  final TextCapitalization textCapitalization;

  @override
  State<SwTextField> createState() => _SwTextFieldState();
}

class _SwTextFieldState extends State<SwTextField> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final c = sw.colors;
    final hasError = widget.error != null;
    final borderColor = hasError
        ? c.negative
        : _focus.hasFocus
            ? c.accent
            : const Color(0x00000000);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.label, style: sw.text.label.copyWith(color: c.muted)),
        const SizedBox(height: SwSpace.sm - 2),
        AnimatedContainer(
          duration: SwMotion.duration(context, SwMotion.fast),
          constraints: const BoxConstraints(minHeight: SwSize.field),
          padding: const EdgeInsets.symmetric(horizontal: SwSpace.md + 2),
          decoration: BoxDecoration(
            color: c.raised,
            borderRadius: SwRadius.mdAll,
            border: Border.all(color: borderColor, width: 1.5),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focus,
                  enabled: widget.enabled,
                  autofocus: widget.autofocus,
                  keyboardType: widget.keyboardType,
                  textInputAction: widget.textInputAction,
                  textCapitalization: widget.textCapitalization,
                  inputFormatters: widget.inputFormatters,
                  maxLines: widget.maxLines,
                  onChanged: widget.onChanged,
                  onSubmitted: widget.onSubmitted,
                  style: sw.text.body,
                  cursorColor: c.accent,
                  decoration: InputDecoration.collapsed(
                    hintText: widget.hint,
                    hintStyle: sw.text.body.copyWith(color: c.faint),
                  ).copyWith(
                    contentPadding: const EdgeInsets.symmetric(vertical: SwSpace.md),
                    isDense: true,
                  ),
                ),
              ),
              if (widget.suffixText != null)
                Padding(
                  padding: const EdgeInsets.only(left: SwSpace.sm),
                  child: Text(widget.suffixText!, style: sw.text.body.copyWith(color: c.muted)),
                ),
            ],
          ),
        ),
        if (hasError || widget.helper != null) ...[
          const SizedBox(height: SwSpace.xs + 2),
          Semantics(
            liveRegion: hasError,
            child: Text(
              widget.error ?? widget.helper!,
              style: sw.text.caption.copyWith(color: hasError ? c.negative : c.muted),
            ),
          ),
        ],
      ],
    );
  }
}

/// Search field: raised fill, leading search icon, clear button once there is text.
class SwSearchField extends StatefulWidget {
  const SwSearchField({
    super.key,
    required this.hint,
    required this.clearLabel,
    this.controller,
    this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
  });

  final String hint;
  final String clearLabel;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;

  @override
  State<SwSearchField> createState() => _SwSearchFieldState();
}

class _SwSearchFieldState extends State<SwSearchField> {
  late final TextEditingController _controller = widget.controller ?? TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onText);
  }

  void _onText() => setState(() {});

  @override
  void dispose() {
    _controller.removeListener(_onText);
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final c = sw.colors;
    return Container(
      height: SwSize.field,
      padding: const EdgeInsets.only(left: SwSpace.md),
      decoration: BoxDecoration(color: c.raised, borderRadius: SwRadius.mdAll),
      child: Row(
        children: [
          Icon(LucideIcons.search, size: SwSize.icon, color: c.muted),
          const SizedBox(width: SwSpace.sm),
          Expanded(
            child: TextField(
              controller: _controller,
              autofocus: widget.autofocus,
              onChanged: widget.onChanged,
              onSubmitted: widget.onSubmitted,
              textInputAction: TextInputAction.search,
              style: sw.text.body,
              cursorColor: c.accent,
              decoration: InputDecoration.collapsed(
                hintText: widget.hint,
                hintStyle: sw.text.body.copyWith(color: c.faint),
              ),
            ),
          ),
          if (_controller.text.isNotEmpty)
            SwIconButton(
              icon: LucideIcons.x,
              semanticLabel: widget.clearLabel,
              color: c.muted,
              onPressed: () {
                _controller.clear();
                widget.onChanged?.call('');
              },
            )
          else
            const SizedBox(width: SwSpace.md),
        ],
      ),
    );
  }
}

/// Filter chip. Selected chips invert to ink; nothing here uses the accent (chrome stays neutral).
class SwChip extends StatelessWidget {
  const SwChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onChanged,
    this.icon,
    this.count,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool>? onChanged;
  final IconData? icon;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final c = sw.colors;
    final fg = selected ? c.onPrimary : c.ink;
    return SwPressable(
      onTap: onChanged == null ? null : () => onChanged!(!selected),
      haptic: SwHaptic.selection,
      borderRadius: SwRadius.fullAll,
      selected: selected,
      semanticLabel: count == null ? label : '$label, $count',
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: SwSize.touch),
        child: Center(
          widthFactor: 1,
          child: AnimatedContainer(
            duration: SwMotion.duration(context, SwMotion.fast),
            height: SwSize.chip,
            padding: const EdgeInsets.symmetric(horizontal: SwSpace.md + 2),
            decoration: BoxDecoration(color: selected ? c.primary : c.raised, borderRadius: SwRadius.fullAll),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[Icon(icon, size: SwSize.iconSmall, color: fg), const SizedBox(width: SwSpace.xs + 2)],
                Text(label, style: sw.text.label.copyWith(color: fg)),
                if (count != null) ...[
                  const SizedBox(width: SwSpace.xs + 2),
                  Text('$count', style: sw.text.numberS.copyWith(color: selected ? c.onPrimary : c.muted)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Segmented control for 2–4 peer options (tabs within a screen, time ranges, units).
class SwSegmented<T> extends StatelessWidget {
  const SwSegmented({super.key, required this.segments, required this.value, required this.onChanged});

  final List<(T, String)> segments;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final c = sw.colors;
    final index = segments.indexWhere((s) => s.$1 == value);
    final duration = SwMotion.duration(context, SwMotion.base);
    return Container(
      height: 44,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: c.raised, borderRadius: SwRadius.mdAll),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth / segments.length;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: duration,
                curve: SwMotion.emphasized,
                left: w * (index < 0 ? 0 : index),
                top: 0,
                bottom: 0,
                width: w,
                child: Container(
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(SwRadius.md - 3),
                  ),
                ),
              ),
              Row(
                children: [
                  for (final (v, label) in segments)
                    Expanded(
                      child: SwPressable(
                        onTap: () => onChanged(v),
                        haptic: SwHaptic.selection,
                        selected: v == value,
                        semanticLabel: label,
                        pressedScale: 0.96,
                        child: Center(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: sw.text.label.copyWith(color: v == value ? c.ink : c.muted),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
