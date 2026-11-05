import 'package:flutter/material.dart';

import '../theme/setwise_theme.dart';
import '../tokens/metrics.dart';
import 'pressable.dart';

/// A surface one tone step above the ground. No border, no shadow at rest.
class SwCard extends StatelessWidget {
  const SwCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(SwSpace.lg),
    this.onTap,
    this.semanticLabel,
    this.color,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final box = Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? context.sw.colors.surface,
        borderRadius: SwRadius.lgAll,
      ),
      child: child,
    );
    if (onTap == null) return box;
    return SwPressable(
      onTap: onTap,
      borderRadius: SwRadius.lgAll,
      pressedScale: 0.985,
      semanticLabel: semanticLabel,
      child: box,
    );
  }
}

/// A list row: optional leading, title, meta line, optional trailing. 56dp minimum.
class SwListRow extends StatelessWidget {
  const SwListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.onLongPress,
    this.padding = const EdgeInsets.symmetric(horizontal: SwSpace.lg, vertical: SwSpace.md),
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: SwSize.setRow),
      child: Padding(
        padding: padding,
        child: Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: SwSpace.md)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: sw.text.subheading, maxLines: 2, overflow: TextOverflow.ellipsis),
                  if (subtitle != null) ...[
                    const SizedBox(height: SwSpace.xxs),
                    Text(
                      subtitle!,
                      style: sw.text.caption.copyWith(color: sw.colors.muted),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: SwSpace.md), trailing!],
          ],
        ),
      ),
    );
    if (onTap == null && onLongPress == null) return Semantics(container: true, child: row);
    return SwPressable(
      onTap: onTap,
      onLongPress: onLongPress,
      pressedScale: 0.99,
      borderRadius: SwRadius.mdAll,
      child: row,
    );
  }
}

/// A 1px rule between rows. Lines separate rows, never surfaces.
class SwDivider extends StatelessWidget {
  const SwDivider({super.key, this.indent = SwSpace.lg});

  final double indent;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(left: indent),
        child: SizedBox(
          height: 1,
          child: ColoredBox(color: context.sw.colors.line),
        ),
      );
}

/// Section heading with an optional text action at the right.
class SwSectionHeader extends StatelessWidget {
  const SwSectionHeader({super.key, required this.title, this.actionLabel, this.onAction});

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    return Padding(
      padding: const EdgeInsets.fromLTRB(SwSpace.gutter, SwSpace.xxl, SwSpace.sm, SwSpace.sm),
      child: Row(
        children: [
          Expanded(child: Semantics(header: true, child: Text(title, style: sw.text.subheading))),
          if (actionLabel != null)
            SwPressable(
              onTap: onAction,
              borderRadius: SwRadius.smAll,
              semanticLabel: actionLabel,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: SwSize.touch),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: SwSpace.sm),
                  child: Center(
                    widthFactor: 1,
                    child: Text(actionLabel!, style: sw.text.label.copyWith(color: sw.colors.muted)),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Screen top bar: a noun title at 24, optional leading control and trailing actions.
class SwTopBar extends StatelessWidget {
  const SwTopBar({super.key, required this.title, this.leading, this.actions = const [], this.subtitle});

  final String title;
  final String? subtitle;
  final Widget? leading;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(leading == null ? SwSpace.gutter : SwSpace.xs, SwSpace.md, SwSpace.xs, SwSpace.xs),
        child: Row(
          children: [
            ?leading,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Semantics(
                    header: true,
                    child: Text(title, style: sw.text.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                  if (subtitle != null)
                    Text(subtitle!, style: sw.text.caption.copyWith(color: sw.colors.muted)),
                ],
              ),
            ),
            ...actions,
          ],
        ),
      ),
    );
  }
}
