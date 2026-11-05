import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design_system/components/home_components.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/notifications/notification_permission.dart';
import '../../../core/units/load.dart';
import '../../../core/units/number_format.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../backup/application/backup_providers.dart';
import '../../backup/domain/backup.dart';
import '../../body/domain/body.dart';
import '../../progress/domain/e1rm.dart';
import '../../progress/presentation/progress_format.dart';
import '../../health/presentation/health_settings.dart';
import '../../home_widget/presentation/home_widget_settings.dart';
import '../../reminders/presentation/reminder_settings.dart';
import '../domain/settings.dart';
import 'settings_group.dart';

/// Rest defaults outside this range are almost certainly typos.
const int minRestSeconds = 15;
const int maxRestSeconds = 600;

/// "1:30" for 90 seconds.
String formatRest(int seconds) => '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

/// Settings: units, rest timer, workout, appearance and data. Every value is stored in the
/// database (D9), so it is part of every backup.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

enum _Busy { export, restore }

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  _Busy? _busy;

  SettingsRepository get _repo => ref.read(settingsRepositoryProvider);

  SwNumberPadLabels _padLabels(AppLocalizations l) => SwNumberPadLabels(
        done: l.actionDone,
        backspace: l.actionBackspace,
        decrease: l.actionDecrease,
        increase: l.actionIncrease,
      );

  void _toast(String message, {SwToastTone tone = SwToastTone.neutral}) {
    if (mounted) SwToast.show(context, message: message, tone: tone);
  }

  Future<void> _editIncrement(AppLocalizations l, LoadUnit unit, double current) async {
    final value = await showSwNumberPad(
      context: context,
      title: l.settingsIncrementPadTitle(unit == LoadUnit.kg ? l.unitKg : l.unitLb),
      initial: current,
      unit: unit == LoadUnit.kg ? l.unitKg : l.unitLb,
      step: unit == LoadUnit.kg ? 0.25 : 0.5,
      labels: _padLabels(l),
      max: 100,
    );
    if (value == null) return;
    if (value <= 0) return _toast(l.settingsIncrementInvalid, tone: SwToastTone.negative);
    await _repo.set(unit == LoadUnit.kg ? SettingsKeys.incrementKg : SettingsKeys.incrementLb, value);
  }

  Future<void> _editRest(AppLocalizations l, int current) async {
    final value = await showSwNumberPad(
      context: context,
      title: l.settingsRestPadTitle,
      initial: current.toDouble(),
      unit: l.unitSeconds,
      step: 15,
      allowDecimal: false,
      labels: _padLabels(l),
      max: maxRestSeconds.toDouble(),
    );
    if (value == null) return;
    final seconds = value.round();
    if (seconds < minRestSeconds || seconds > maxRestSeconds) {
      return _toast(l.settingsRestRange(minRestSeconds, maxRestSeconds ~/ 60), tone: SwToastTone.negative);
    }
    await _repo.set(SettingsKeys.restSeconds, seconds);
  }

  Future<void> _setNotify(AppLocalizations l, bool on) async {
    if (!on) return _repo.set(SettingsKeys.restNotify, false);
    // Permission is asked for only now, when the user turns the feature on.
    final granted = await ref.read(notificationPermissionProvider).request();
    if (!granted) return _toast(l.settingsRestNotifyDenied);
    await _repo.set(SettingsKeys.restNotify, true);
  }

  Future<void> _export(AppLocalizations l) async {
    setState(() => _busy = _Busy.export);
    try {
      await ref.read(backupControllerProvider).exportAndShare();
    } catch (_) {
      _toast(l.backupExportFailed, tone: SwToastTone.negative);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _restore(AppLocalizations l) async {
    final controller = ref.read(backupControllerProvider);
    setState(() => _busy = _Busy.restore);
    try {
      final PendingRestore? pending;
      try {
        pending = await controller.pickAndValidate();
      } on BackupException catch (e) {
        return _toast(backupProblemMessage(l, e.problem), tone: SwToastTone.negative);
      }
      if (pending == null) return;
      if (!mounted) return await pending.discard();
      final confirmed = await showSwConfirm(
        context: context,
        title: l.backupConfirmTitle,
        message: l.backupConfirmMessage(pending.data.workoutCount, pending.photoCount),
        confirmLabel: l.backupConfirmAction,
        cancelLabel: l.actionCancel,
        destructive: true,
      );
      if (!confirmed) return await pending.discard();
      await controller.restore(pending);
      _toast(l.backupRestored, tone: SwToastTone.positive);
    } on BackupException catch (e) {
      _toast(backupProblemMessage(l, e.problem), tone: SwToastTone.negative);
    } catch (_) {
      _toast(l.backupRestoreFailed, tone: SwToastTone.negative);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final settings = ref.watch(settingsProvider);

    return Scaffold(
      backgroundColor: sw.colors.ground,
      body: SwScrollPage(
        title: l.settingsTitle,
        leading: SwIconButton(icon: SwIcons.arrowLeft, semanticLabel: l.actionBack, onPressed: () => context.pop()),
        slivers: [
          settings.when(
            loading: () => const SliverToBoxAdapter(child: SizedBox.shrink()),
            error: (_, _) => SliverToBoxAdapter(
              child: SwGutter(top: SwSpace.lg, child: SwCard(child: SwErrorBlock(message: l.genericError))),
            ),
            data: (s) => SliverList.list(children: _sections(l, sw, s)),
          ),
        ],
      ),
    );
  }

  List<Widget> _sections(AppLocalizations l, SetwiseTheme sw, Settings s) {
    final c = sw.colors;
    Widget chevron() => SwIcon(SwIcons.chevronRight, size: SwSize.icon, color: c.faint);
    Widget segments<T>(List<(T, String)> options, T value, ValueChanged<T> onChanged, {double width = 124}) =>
        SizedBox(width: width, child: SwSegmented<T>(segments: options, value: value, onChanged: onChanged));
    Widget increment(LoadUnit unit, double value) {
      final step = unit == LoadUnit.kg ? 0.25 : 0.5;
      final label = unit == LoadUnit.kg ? l.unitKg : l.unitLb;
      return HomeStepper(
        value: formatLogNumber(value),
        unit: label,
        label: unit == LoadUnit.kg ? l.settingsIncrementKg : l.settingsIncrementLb,
        decreaseLabel: l.actionDecrease,
        increaseLabel: l.actionIncrease,
        compact: true,
        valueWidth: 72,
        canDecrease: value > step,
        canIncrease: value < 100,
        onStep: (d) => _repo.set(
          unit == LoadUnit.kg ? SettingsKeys.incrementKg : SettingsKeys.incrementLb,
          stepValue(value, step, direction: d, min: step, max: 100),
        ),
        onTapValue: () => _editIncrement(l, unit, value),
      );
    }

    return [
      SettingsGroup(title: l.settingsUnitsSection, icon: HomeIcons.scale, children: [
        SettingsControlRow(
          title: l.settingsDefaultUnit,
          control: segments<LoadUnit>(
            [(LoadUnit.kg, l.unitKg), (LoadUnit.lb, l.unitLb)],
            s.defaultUnit,
            (u) => _repo.set(SettingsKeys.defaultUnit, u.dbValue),
          ),
        ),
        SettingsControlRow(
          title: l.bodyLengthUnit,
          control: segments<LengthUnit>(
            [(LengthUnit.cm, l.bodyUnitCm), (LengthUnit.inch, l.bodyUnitIn)],
            s.lengthUnit,
            (u) => _repo.set(SettingsKeys.lengthUnit, u.dbValue),
          ),
        ),
        SettingsControlRow(title: l.settingsIncrementKg, control: increment(LoadUnit.kg, s.incrementKg)),
        SettingsControlRow(title: l.settingsIncrementLb, control: increment(LoadUnit.lb, s.incrementLb)),
      ]),
      SettingsGroup(title: l.settingsRestSection, icon: SwIcons.restTimer, children: [
        SettingsControlRow(
          title: l.settingsRestDefault,
          control: HomeStepper(
            value: formatRest(s.restSeconds),
            label: l.settingsRestDefault,
            decreaseLabel: l.actionDecrease,
            increaseLabel: l.actionIncrease,
            compact: true,
            valueWidth: 64,
            canDecrease: s.restSeconds > minRestSeconds,
            canIncrease: s.restSeconds < maxRestSeconds,
            onStep: (d) => _repo.set(
              SettingsKeys.restSeconds,
              (s.restSeconds + 15 * d).clamp(minRestSeconds, maxRestSeconds),
            ),
            onTapValue: () => _editRest(l, s.restSeconds),
          ),
        ),
        SwSwitchRow(
          title: l.settingsRestAutoStart,
          value: s.restAutoStart,
          onChanged: (v) => _repo.set(SettingsKeys.restAutoStart, v),
        ),
        SwSwitchRow(
          title: l.settingsRestNotify,
          value: s.restNotify,
          onChanged: (v) => _setNotify(l, v),
        ),
      ]),
      SettingsGroup(title: l.settingsWorkoutSection, icon: SwIcons.dumbbell, children: [
        SwSwitchRow(
          title: l.settingsKeepScreenOn,
          value: s.keepScreenOn,
          onChanged: (v) => _repo.set(SettingsKeys.keepScreenOn, v),
        ),
      ]),
      SettingsGroup(title: l.settingsProgressSection, icon: SwIcons.progress, children: [
        SettingsControlRow(
          title: l.settingsE1rmFormula,
          control: segments<E1rmFormula>(
            [for (final f in E1rmFormula.values) (f, formulaName(f, l))],
            s.e1rmFormula,
            (f) => _repo.set(SettingsKeys.e1rmFormula, f.dbValue),
            width: 168,
          ),
          below: formulaText(s.e1rmFormula, l),
        ),
        SwSwitchRow(
          title: l.settingsInsights,
          value: s.insightsEnabled,
          onChanged: (v) => _repo.set(SettingsKeys.insightsEnabled, v),
        ),
      ]),
      SettingsGroup(title: l.settingsAppearanceSection, icon: HomeIcons.palette, children: [
        Padding(
          padding: const EdgeInsets.all(SwSpace.md),
          child: SwSegmented<ThemeMode>(
            segments: [
              (ThemeMode.dark, l.settingsThemeDark),
              (ThemeMode.light, l.settingsThemeLight),
              (ThemeMode.system, l.settingsThemeSystem),
            ],
            value: s.themeMode,
            onChanged: (m) => _repo.set(SettingsKeys.themeMode, m.name),
          ),
        ),
      ]),
      const ReminderSettingsGroup(),
      const HomeWidgetSettingsGroup(),
      const HealthSettingsGroup(),
      SettingsGroup(title: l.settingsDataSection, icon: HomeIcons.database, children: [
        Padding(
          padding: const EdgeInsets.all(SwSpace.sm),
          child: Row(
            children: [
              Expanded(
                child: _DataTile(
                  icon: HomeIcons.backup,
                  label: l.backupExport,
                  busy: _busy == _Busy.export,
                  onTap: _busy == null ? () => _export(l) : null,
                ),
              ),
              const SizedBox(width: SwSpace.sm),
              Expanded(
                child: _DataTile(
                  icon: HomeIcons.restore,
                  label: l.backupRestore,
                  busy: _busy == _Busy.restore,
                  onTap: _busy == null ? () => _restore(l) : null,
                ),
              ),
            ],
          ),
        ),
        SwListRow(
          title: l.settingsTrash,
          leading: SwIcon(SwIcons.trash2, size: SwSize.icon, color: c.muted),
          trailing: chevron(),
          onTap: () => context.push(Routes.trash),
        ),
        SwListRow(
          title: l.settingsCredits,
          leading: SwIcon(HomeIcons.license, size: SwSize.icon, color: c.muted),
          trailing: chevron(),
          onTap: () => context.push(Routes.credits),
        ),
      ]),
    ];
  }
}

/// A square-ish tile for a data action: a big icon over a short label.
class _DataTile extends StatelessWidget {
  const _DataTile({required this.icon, required this.label, required this.busy, required this.onTap});

  final SwIconData icon;
  final String label;
  final bool busy;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final c = sw.colors;
    return SwPressable(
      onTap: onTap,
      borderRadius: SwRadius.mdAll,
      semanticLabel: label,
      child: Container(
        height: 96,
        padding: const EdgeInsets.all(SwSpace.md),
        decoration: BoxDecoration(color: c.raised, borderRadius: SwRadius.mdAll),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (busy)
              SizedBox.square(
                dimension: 26,
                child: Padding(
                  padding: const EdgeInsets.all(3),
                  child: CircularProgressIndicator(strokeWidth: 2, color: c.accent),
                ),
              )
            else
              SwIcon(icon, size: 26, color: c.accent),
            const Spacer(),
            Text(label, style: sw.text.label, maxLines: 2, overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}

/// The message for a refused backup.
String backupProblemMessage(AppLocalizations l, BackupProblem p) => switch (p) {
      BackupProblem.unreadable => l.backupProblemUnreadable,
      BackupProblem.missingData => l.backupProblemMissingData,
      BackupProblem.malformed => l.backupProblemMalformed,
      BackupProblem.notSetwise => l.backupProblemNotSetwise,
      BackupProblem.unsupportedFormat || BackupProblem.newerSchema => l.backupProblemNewer,
      BackupProblem.unknownTable || BackupProblem.unknownColumn => l.backupProblemUnknown,
      BackupProblem.integrity => l.backupProblemIntegrity,
    };
