import 'package:flutter/material.dart';

import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Progress tab. First-run state only until its phase lands (see docs/ROADMAP.md).
class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SwScrollPage(
      title: l.progressTitle,
      slivers: [
        SliverToBoxAdapter(
          child: SwGutter(
            top: SwSpace.lg,
            child: SwCard(
              padding: EdgeInsets.zero,
              child: SwEmptyState(title: l.progressEmptyTitle, message: l.progressEmptyMessage),
            ),
          ),
        ),
      ],
    );
  }
}
