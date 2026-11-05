import 'package:flutter/material.dart';

import '../../../core/design_system/design_system.dart';

/// One settings group: a section header and a card of rows separated by rules.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwSectionHeader(title: title),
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
