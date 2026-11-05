import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../design_system/design_system.dart';

/// Stand-in for a route whose screen is still being built. Never shipped as a feature.
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({super.key, required this.name});

  final String name;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SwScrollPage(
          title: name,
          leading: SwIconButton(icon: LucideIcons.arrowLeft, semanticLabel: 'Back', onPressed: () => context.pop()),
          slivers: const [],
        ),
      );
}
