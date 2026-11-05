import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/setwise_theme.dart';
import '../tokens/metrics.dart';
import 'button.dart';

/// An empty block keeps its frame: one sentence of direction and, usually, the first action.
/// No illustrations.
class SwEmptyState extends StatelessWidget {
  const SwEmptyState({
    super.key,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.actionIcon,
  });

  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final IconData? actionIcon;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    return Padding(
      padding: const EdgeInsets.all(SwSpace.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, style: sw.text.subheading),
          const SizedBox(height: SwSpace.xs),
          Text(message, style: sw.text.body.copyWith(color: sw.colors.muted)),
          if (actionLabel != null) ...[
            const SizedBox(height: SwSpace.lg),
            SwButton(
              label: actionLabel!,
              icon: actionIcon,
              onPressed: onAction,
              variant: SwButtonVariant.secondary,
              size: SwButtonSize.compact,
            ),
          ],
        ],
      ),
    );
  }
}

/// Loading placeholder: a flat bar at the real size of the value it stands for. No shimmer.
class SwSkeleton extends StatelessWidget {
  const SwSkeleton({super.key, required this.width, required this.height});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Container(
          width: width,
          height: height,
          decoration: BoxDecoration(color: context.sw.colors.raised, borderRadius: SwRadius.smAll),
        ),
      );
}

/// An error shown inside the block that failed: what failed, and a retry.
class SwErrorBlock extends StatelessWidget {
  const SwErrorBlock({super.key, required this.message, this.retryLabel, this.onRetry});

  final String message;
  final String? retryLabel;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.all(SwSpace.lg),
        child: Row(
          children: [
            Icon(LucideIcons.circleAlert, size: SwSize.iconSmall, color: sw.colors.negative),
            const SizedBox(width: SwSpace.sm),
            Expanded(child: Text(message, style: sw.text.body)),
            if (retryLabel != null)
              SwButton(
                label: retryLabel!,
                onPressed: onRetry,
                variant: SwButtonVariant.ghost,
                size: SwButtonSize.compact,
              ),
          ],
        ),
      ),
    );
  }
}

/// The Setwise plate mark. Uses the small-size cut below 28 logical pixels.
class SetwiseMark extends StatelessWidget {
  const SetwiseMark({super.key, this.size = 32, this.color, this.semanticLabel});

  final double size;
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final asset = size < 28 ? 'assets/branding/mark-small.svg' : 'assets/branding/mark.svg';
    return SvgPicture.asset(
      asset,
      width: size,
      height: size,
      semanticsLabel: semanticLabel,
      excludeFromSemantics: semanticLabel == null,
      colorFilter: ColorFilter.mode(color ?? context.sw.colors.ink, BlendMode.srcIn),
    );
  }
}
