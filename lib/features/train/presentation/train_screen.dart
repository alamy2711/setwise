import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/router.dart';
import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Train tab. Phase 2 fills it with the active workout, pinned exercises and last sessions.
class TrainScreen extends StatelessWidget {
  const TrainScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    return SwScrollPage(
      title: l.trainTitle,
      leading: Padding(
        padding: const EdgeInsets.only(left: SwSpace.md, right: SwSpace.md),
        child: SetwiseMark(size: 28, semanticLabel: l.appName),
      ),
      slivers: [
        SliverToBoxAdapter(
          child: SwGutter(
            top: SwSpace.lg,
            child: SwCard(
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SwEmptyState(title: l.trainEmptyTitle, message: l.trainEmptyMessage),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(SwSpace.xl, 0, SwSpace.xl, SwSpace.xl),
                    child: SwButton(
                      label: l.startWorkout,
                      icon: LucideIcons.play,
                      expand: true,
                      onPressed: () => SwToast.show(context, message: l.notBuiltYet),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (kDebugMode) ...[
          SliverToBoxAdapter(child: SwSectionHeader(title: l.designSystem)),
          SliverToBoxAdapter(
            child: SwGutter(
              child: SwCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    SwListRow(
                      title: l.designSystem,
                      subtitle: l.designSystemSubtitle,
                      trailing: Icon(LucideIcons.chevronRight, size: SwSize.icon, color: sw.colors.faint),
                      onTap: () => context.push(Routes.catalog),
                    ),
                    const SwDivider(),
                    SwListRow(
                      title: 'Workout logging preview',
                      subtitle: 'Fixture data, not saved',
                      trailing: Icon(LucideIcons.chevronRight, size: SwSize.icon, color: sw.colors.faint),
                      onTap: () => context.push(Routes.workoutPreview),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
