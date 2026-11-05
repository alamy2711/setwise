import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system/components/home_components.dart';
import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../settings/presentation/settings_group.dart';
import '../application/home_widget_service.dart';

/// Settings → Home screen: add the Setwise widget.
///
/// When the launcher can add widgets for an app, the row asks it to (the launcher confirms).
/// Otherwise the row says where to find the widget instead.
class HomeWidgetSettingsGroup extends ConsumerWidget {
  const HomeWidgetSettingsGroup({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final canPin = ref.watch(homeWidgetPinSupportedProvider).value ?? false;
    return SettingsGroup(
      title: l.homeWidgetSettingsSection,
      icon: HomeIcons.smartphone,
      children: [
        SwListRow(
          title: l.homeWidgetAdd,
          subtitle: canPin ? l.homeWidgetAddHelp : l.homeWidgetAddSteps,
          trailing: canPin ? SwIcon(SwIcons.plus, size: SwSize.icon, color: sw.colors.faint) : null,
          onTap: canPin ? () => unawaited(_pin(ref)) : null,
        ),
      ],
    );
  }

  Future<void> _pin(WidgetRef ref) async {
    try {
      await ref.read(homeWidgetGatewayProvider).requestPin();
    } catch (e) {
      debugPrint('Home widget: pin request failed: $e');
    }
  }
}
