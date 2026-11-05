import 'package:flutter/material.dart';

import '../theme/setwise_theme.dart';
import '../tokens/metrics.dart';
import 'surfaces.dart';

/// Standard scrolling screen: a [SwTopBar] followed by content slivers on the ground colour.
class SwScrollPage extends StatelessWidget {
  const SwScrollPage({
    super.key,
    required this.title,
    required this.slivers,
    this.subtitle,
    this.leading,
    this.actions = const [],
    this.bottomPadding = SwSpace.x3,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final List<Widget> actions;
  final List<Widget> slivers;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    final ground = context.sw.colors.ground;
    return ColoredBox(
      color: ground,
      child: Stack(
        children: [
          CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: SwTopBar(title: title, subtitle: subtitle, leading: leading, actions: actions),
              ),
              ...slivers,
              SliverToBoxAdapter(child: SizedBox(height: bottomPadding)),
            ],
          ),
          // Edge-to-edge: keep the status bar legible over scrolled content.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: MediaQuery.paddingOf(context).top,
            child: ColoredBox(color: ground),
          ),
        ],
      ),
    );
  }
}

/// Pads a box child to the screen gutter inside a sliver list.
class SwGutter extends StatelessWidget {
  const SwGutter({super.key, required this.child, this.top = 0, this.bottom = 0});

  final Widget child;
  final double top;
  final double bottom;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(SwSpace.gutter, top, SwSpace.gutter, bottom),
        child: child,
      );
}
