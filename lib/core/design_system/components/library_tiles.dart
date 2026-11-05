import 'package:flutter/material.dart';

import '../icons/sw_icons.dart';
import '../theme/setwise_theme.dart';
import '../tokens/metrics.dart';
import 'pressable.dart';

/// A square icon-only toggle, for choices the icon says on its own (equipment in the library's
/// filter row). The name is its tooltip and semantics label. Selected fills with the accent.
class SwIconChip extends StatelessWidget {
  const SwIconChip({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onChanged,
    this.size = SwSize.touch,
  });

  final SwIconData icon;
  final String label;
  final bool selected;
  final ValueChanged<bool>? onChanged;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.sw.colors;
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: SwPressable(
        onTap: onChanged == null ? null : () => onChanged!(!selected),
        haptic: SwHaptic.selection,
        borderRadius: SwRadius.mdAll,
        selected: selected,
        semanticLabel: label,
        pressedScale: 0.92,
        child: AnimatedContainer(
          duration: SwMotion.duration(context, SwMotion.fast),
          width: size,
          height: size,
          decoration: BoxDecoration(color: selected ? c.accent : c.raised, borderRadius: SwRadius.mdAll),
          alignment: Alignment.center,
          child: SwIcon(icon, size: SwSize.icon + 2, color: selected ? c.onAccent : c.ink),
        ),
      ),
    );
  }
}

/// A filter chip with a picture in front of the label (a small body map for a category).
class SwVisualChip extends StatelessWidget {
  const SwVisualChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onChanged,
    this.leading,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool>? onChanged;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final c = sw.colors;
    return SwPressable(
      onTap: onChanged == null ? null : () => onChanged!(!selected),
      haptic: SwHaptic.selection,
      borderRadius: SwRadius.fullAll,
      selected: selected,
      semanticLabel: label,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: SwSize.touch),
        child: Center(
          widthFactor: 1,
          child: AnimatedContainer(
            duration: SwMotion.duration(context, SwMotion.fast),
            height: SwSize.chip + 4,
            padding: EdgeInsets.only(left: leading == null ? SwSpace.md + 2 : SwSpace.xs, right: SwSpace.md + 2),
            decoration: BoxDecoration(color: selected ? c.primary : c.raised, borderRadius: SwRadius.fullAll),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (leading != null) ...[
                  Container(
                    width: SwSize.chip - 4,
                    height: SwSize.chip - 4,
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(color: c.surface, shape: BoxShape.circle),
                    child: leading,
                  ),
                  const SizedBox(width: SwSpace.sm),
                ],
                Text(label, style: sw.text.label.copyWith(color: selected ? c.onPrimary : c.ink)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A grid tile: a big icon over a short name. For picking one of a few kinds by picture
/// (equipment, what a set records). Selected gets the accent outline and a tinted fill.
class SwIconTile extends StatelessWidget {
  const SwIconTile({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.height = 80,
  });

  final SwIconData icon;
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final double height;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final c = sw.colors;
    final fg = selected ? c.accent : c.ink;
    return SwPressable(
      onTap: onTap,
      haptic: SwHaptic.selection,
      borderRadius: SwRadius.mdAll,
      selected: selected,
      semanticLabel: label,
      pressedScale: 0.95,
      child: AnimatedContainer(
        duration: SwMotion.duration(context, SwMotion.fast),
        height: height,
        padding: const EdgeInsets.symmetric(horizontal: SwSpace.xs, vertical: SwSpace.sm),
        decoration: BoxDecoration(
          color: selected ? c.accentSoft : c.raised,
          borderRadius: SwRadius.mdAll,
          border: Border.all(color: selected ? c.accent : const Color(0x00000000), width: 1.5),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SwIcon(icon, size: 28, color: fg),
            const SizedBox(height: SwSpace.xs + 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: sw.text.label.copyWith(fontSize: 12, color: selected ? c.accent : c.muted),
            ),
          ],
        ),
      ),
    );
  }
}

/// Lays [children] out in rows of [columns] equal cells.
class SwTileGrid extends StatelessWidget {
  const SwTileGrid({super.key, required this.children, this.columns = 4, this.spacing = SwSpace.sm});

  final List<Widget> children;
  final int columns;
  final double spacing;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          for (var r = 0; r * columns < children.length; r++)
            Padding(
              padding: EdgeInsets.only(top: r == 0 ? 0 : spacing),
              child: Row(
                children: [
                  for (var i = 0; i < columns; i++) ...[
                    if (i > 0) SizedBox(width: spacing),
                    Expanded(child: r * columns + i < children.length ? children[r * columns + i] : const SizedBox()),
                  ],
                ],
              ),
            ),
        ],
      );
}
