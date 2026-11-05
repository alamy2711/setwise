import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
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
import '../domain/settings.dart';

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
        leading: SwIconButton(icon: LucideIcons.arrowLeft, semanticLabel: l.actionBack, onPressed: () => context.pop()),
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
    Widget value(String text) => Text(text, style: sw.text.numberM.copyWith(color: sw.colors.muted));
    Widget chevron() => Icon(LucideIcons.chevronRight, size: SwSize.icon, color: sw.colors.faint);
    Widget busyOr(_Busy which, Widget other) => _busy == which
        ? SizedBox.square(
            dimension: SwSize.icon,
            child: CircularProgressIndicator(strokeWidth: 2, color: sw.colors.ink),
          )
        : other;

    return [
      _Group(title: l.settingsUnitsSection, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(SwSpace.lg, SwSpace.md, SwSpace.lg, SwSpace.xs),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.settingsDefaultUnit, style: sw.text.subheading),
              const SizedBox(height: SwSpace.sm),
              SwSegmented<LoadUnit>(
                segments: [(LoadUnit.kg, l.unitKg), (LoadUnit.lb, l.unitLb)],
                value: s.defaultUnit,
                onChanged: (u) => _repo.set(SettingsKeys.defaultUnit, u.dbValue),
              ),
              const SizedBox(height: SwSpace.sm),
              Text(l.settingsDefaultUnitHelp, style: sw.text.caption.copyWith(color: sw.colors.muted)),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(SwSpace.lg, SwSpace.md, SwSpace.lg, SwSpace.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.bodyLengthUnit, style: sw.text.subheading),
              const SizedBox(height: SwSpace.sm),
              SwSegmented<LengthUnit>(
                segments: [(LengthUnit.cm, l.bodyUnitCm), (LengthUnit.inch, l.bodyUnitIn)],
                value: s.lengthUnit,
                onChanged: (u) => _repo.set(SettingsKeys.lengthUnit, u.dbValue),
              ),
              const SizedBox(height: SwSpace.sm),
              Text(l.bodyLengthUnitHelp, style: sw.text.caption.copyWith(color: sw.colors.muted)),
            ],
          ),
        ),
        SwListRow(
          title: l.settingsIncrementKg,
          subtitle: l.settingsIncrementHelp,
          trailing: value('${formatLogNumber(s.incrementKg)} ${l.unitKg}'),
          onTap: () => _editIncrement(l, LoadUnit.kg, s.incrementKg),
        ),
        SwListRow(
          title: l.settingsIncrementLb,
          trailing: value('${formatLogNumber(s.incrementLb)} ${l.unitLb}'),
          onTap: () => _editIncrement(l, LoadUnit.lb, s.incrementLb),
        ),
      ]),
      _Group(title: l.settingsRestSection, children: [
        SwListRow(
          title: l.settingsRestDefault,
          subtitle: l.settingsRestDefaultHelp,
          trailing: value(formatRest(s.restSeconds)),
          onTap: () => _editRest(l, s.restSeconds),
        ),
        SwSwitchRow(
          title: l.settingsRestAutoStart,
          subtitle: l.settingsRestAutoStartHelp,
          value: s.restAutoStart,
          onChanged: (v) => _repo.set(SettingsKeys.restAutoStart, v),
        ),
        SwSwitchRow(
          title: l.settingsRestNotify,
          subtitle: l.settingsRestNotifyHelp,
          value: s.restNotify,
          onChanged: (v) => _setNotify(l, v),
        ),
      ]),
      _Group(title: l.settingsWorkoutSection, children: [
        SwSwitchRow(
          title: l.settingsKeepScreenOn,
          subtitle: l.settingsKeepScreenOnHelp,
          value: s.keepScreenOn,
          onChanged: (v) => _repo.set(SettingsKeys.keepScreenOn, v),
        ),
      ]),
      _Group(title: l.settingsProgressSection, children: [
        Padding(
          padding: const EdgeInsets.all(SwSpace.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.settingsE1rmFormula, style: sw.text.subheading),
              const SizedBox(height: SwSpace.xxs),
              Text(l.settingsE1rmHelp, style: sw.text.caption.copyWith(color: sw.colors.muted)),
              const SizedBox(height: SwSpace.md),
              SwSegmented<E1rmFormula>(
                segments: [for (final f in E1rmFormula.values) (f, formulaName(f, l))],
                value: s.e1rmFormula,
                onChanged: (f) => _repo.set(SettingsKeys.e1rmFormula, f.dbValue),
              ),
              const SizedBox(height: SwSpace.sm),
              Text(formulaText(s.e1rmFormula, l), style: sw.text.caption.copyWith(color: sw.colors.muted)),
            ],
          ),
        ),
      ]),
      _Group(title: l.settingsAppearanceSection, children: [
        Padding(
          padding: const EdgeInsets.all(SwSpace.lg),
          child: SwSegmented<ThemeMode>(
            segments: [
              (ThemeMode.system, l.settingsThemeSystem),
              (ThemeMode.light, l.settingsThemeLight),
              (ThemeMode.dark, l.settingsThemeDark),
            ],
            value: s.themeMode,
            onChanged: (m) => _repo.set(SettingsKeys.themeMode, m.name),
          ),
        ),
      ]),
      _Group(title: l.settingsDataSection, children: [
        SwListRow(
          title: l.backupExport,
          subtitle: l.backupExportHelp,
          trailing: busyOr(_Busy.export, Icon(LucideIcons.share, size: SwSize.icon, color: sw.colors.faint)),
          onTap: _busy == null ? () => _export(l) : null,
        ),
        SwListRow(
          title: l.backupRestore,
          subtitle: l.backupRestoreHelp,
          trailing: busyOr(_Busy.restore, Icon(LucideIcons.archiveRestore, size: SwSize.icon, color: sw.colors.faint)),
          onTap: _busy == null ? () => _restore(l) : null,
        ),
        SwListRow(
          title: l.settingsTrash,
          subtitle: l.settingsTrashHelp,
          trailing: chevron(),
          onTap: () => context.push(Routes.trash),
        ),
        SwListRow(title: l.settingsCredits, trailing: chevron(), onTap: () => context.push(Routes.credits)),
      ]),
    ];
  }
}

/// One settings group: a section header and a card of rows separated by rules.
class _Group extends StatelessWidget {
  const _Group({required this.title, required this.children});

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
