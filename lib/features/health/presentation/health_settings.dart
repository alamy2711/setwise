import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../settings/domain/settings.dart';
import '../../settings/presentation/settings_group.dart';
import '../application/health_providers.dart';
import '../application/health_service.dart';
import '../domain/health.dart';
import 'health_format.dart';

/// Settings → Health Connect: turn sync on or off, its status, and what it reads and writes.
///
/// Turning sync on checks that Health Connect is there and asks for its permissions first; the
/// setting is stored only once they are granted (D20).
class HealthSettingsGroup extends ConsumerStatefulWidget {
  const HealthSettingsGroup({super.key});

  @override
  ConsumerState<HealthSettingsGroup> createState() => _HealthSettingsGroupState();
}

class _HealthSettingsGroupState extends ConsumerState<HealthSettingsGroup> {
  late final AppLifecycleListener _lifecycle;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    // The user may come back from Health Connect with permissions changed.
    _lifecycle = AppLifecycleListener(onResume: () => ref.invalidate(healthAccessProvider));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _toast(String message, {SwToastTone tone = SwToastTone.neutral}) {
    if (mounted) SwToast.show(context, message: message, tone: tone);
  }

  Future<void> _busyWhile(Future<void> Function() body) async {
    setState(() => _busy = true);
    try {
      await body();
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        ref.invalidate(healthAccessProvider);
      }
    }
  }

  Future<void> _setEnabled(AppLocalizations l, bool on) async {
    final sync = ref.read(healthSyncProvider);
    if (!on) {
      await sync.disable();
      return _toast(l.healthDisabledToast);
    }
    await _busyWhile(() async {
      final problem = await sync.enable();
      if (problem == null) {
        _toast(l.healthEnabledToast, tone: SwToastTone.positive);
      } else {
        _toast(
          problem == HealthProblem.permissionMissing ? l.healthDeniedToast : healthProblemText(problem, l),
          tone: SwToastTone.negative,
        );
      }
    });
  }

  Future<void> _syncNow(AppLocalizations l) async {
    final status = await ref.read(healthSyncProvider).syncNow();
    if (!mounted) return;
    ref.invalidate(healthAccessProvider);
    final problem = status.problem;
    if (problem == null) {
      _toast(l.healthSyncedToast, tone: SwToastTone.positive);
    } else {
      _toast(healthProblemText(problem, l), tone: SwToastTone.negative);
    }
  }

  Future<void> _allowAccess(AppLocalizations l) => _busyWhile(() async {
        final granted = await ref.read(healthSyncProvider).requestAccess();
        if (!granted) _toast(l.healthStillDenied, tone: SwToastTone.negative);
      });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final settings = ref.watch(settingsProvider).value ?? const Settings();
    final enabled = settings.healthEnabled;
    final status = ref.watch(healthSyncStatusProvider).value ?? const HealthSyncStatus();
    final access = ref.watch(healthAccessProvider).value;
    final now = ref.watch(clockProvider).now();
    // Availability and permission are read live; a failed run comes from the sync itself.
    final problem = access?.problem ?? status.problem;

    // One status line. Tapping it does what the line needs: allow access, install, or sync.
    final String title;
    final String? hint;
    final VoidCallback? onTap;
    if (status.syncing) {
      (title, hint, onTap) = (l.healthStatusSyncing, null, null);
    } else if (problem == HealthProblem.permissionMissing) {
      (title, hint, onTap) = (l.healthProblemPermission, l.healthFixPermission, () => _allowAccess(l));
    } else if (problem != null && problem.needsInstall) {
      (title, hint, onTap) = (
        healthProblemText(problem, l),
        l.healthFixInstall,
        () => unawaited(ref.read(healthGatewayProvider).install()),
      );
    } else if (problem != null) {
      (title, hint, onTap) = (healthProblemText(problem, l), l.healthFixRetry, () => _syncNow(l));
    } else {
      (title, hint, onTap) = (healthLastSyncText(settings.healthLastSyncMs, now, l), null, () => _syncNow(l));
    }

    return SettingsGroup(
      title: l.healthSettingsTitle,
      children: [
        SwSwitchRow(
          title: l.healthSyncSwitch,
          subtitle: l.healthSyncHelp,
          value: enabled,
          onChanged: _busy ? null : (v) => _setEnabled(l, v),
        ),
        if (enabled) ...[
          SwListRow(
            title: title,
            subtitle: hint,
            trailing: status.syncing
                ? SizedBox.square(
                    dimension: SwSize.icon,
                    child: CircularProgressIndicator(strokeWidth: 2, color: sw.colors.ink),
                  )
                : Semantics(
                    label: l.healthSyncNow,
                    child: Icon(LucideIcons.refreshCw, size: SwSize.icon, color: sw.colors.faint),
                  ),
            onTap: _busy ? null : onTap,
          ),
          SwListRow(
            title: l.healthPrivacyRow,
            trailing: Icon(LucideIcons.chevronRight, size: SwSize.icon, color: sw.colors.faint),
            onTap: () => context.push(Routes.healthPrivacy),
          ),
        ],
      ],
    );
  }
}
