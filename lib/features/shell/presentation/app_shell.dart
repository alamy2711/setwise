import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';

/// The four top-level destinations. Each tab keeps its own navigation stack.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: context.sw.colors.ground,
      body: navigationShell,
      bottomNavigationBar: SwBottomNav(
        currentIndex: navigationShell.currentIndex,
        onSelect: (i) => navigationShell.goBranch(i, initialLocation: i == navigationShell.currentIndex),
        items: [
          SwNavItem(icon: LucideIcons.dumbbell, label: l.navTrain),
          SwNavItem(icon: LucideIcons.calendarDays, label: l.navHistory),
          SwNavItem(icon: LucideIcons.chartLine, label: l.navProgress),
          SwNavItem(icon: LucideIcons.libraryBig, label: l.navLibrary),
        ],
      ),
    );
  }
}
