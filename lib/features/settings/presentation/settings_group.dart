import 'package:flutter/material.dart';

import '../../../core/design_system/components/home_components.dart';
import '../../../core/design_system/design_system.dart';

/// One settings group: an icon and a short title, then a card of rows separated by rules.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({super.key, required this.title, required this.children, this.icon});

  final String title;
  final SwIconData? icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final c = sw.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(SwSpace.gutter, SwSpace.xl, SwSpace.gutter, SwSpace.sm),
          child: Row(
            children: [
              if (icon != null) ...[
                HomeIconBadge(icon: icon!, size: 30, color: c.accent, background: c.accentSoft),
                const SizedBox(width: SwSpace.sm),
              ],
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(title, style: sw.text.subheading.copyWith(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
        SwGutter(
          child: SwCard(
            padding: const EdgeInsets.symmetric(vertical: SwSpace.xs),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  if (i > 0) const SwDivider(),
                  children[i],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// A settings row with its control at the right: a segmented choice, a stepper or a chevron.
/// The control carries its own semantics; the title names it.
class SettingsControlRow extends StatelessWidget {
  const SettingsControlRow({super.key, required this.title, required this.control, this.below});

  final String title;
  final Widget control;

  /// At most one short line under the row, for a choice that isn't clear on its own.
  final String? below;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    return Padding(
      padding: const EdgeInsets.fromLTRB(SwSpace.lg, SwSpace.xs, SwSpace.sm, SwSpace.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: SwSize.setRow - SwSpace.sm),
            child: Row(
              children: [
                Expanded(child: Text(title, style: sw.text.subheading)),
                const SizedBox(width: SwSpace.sm),
                control,
              ],
            ),
          ),
          if (below != null)
            Padding(
              padding: const EdgeInsets.only(right: SwSpace.sm, bottom: SwSpace.sm),
              child: Text(below!, style: sw.text.caption.copyWith(color: sw.colors.muted)),
            ),
        ],
      ),
    );
  }
}
