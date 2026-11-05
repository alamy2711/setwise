import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/providers.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/notifications/notification_permission.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../settings/domain/settings.dart';
import '../../settings/presentation/settings_group.dart';

/// Settings → Reminders (D22): a switch per reminder, the workout days as seven chips and each
/// time as a chip, with one help line.
///
/// Turning a reminder on asks for notification permission first; if it is refused the switch
/// stays off and a toast says where to allow it. Days and time show only while their reminder is
/// on. The reminder service re-plans on its own when these settings change.
class ReminderSettingsGroup extends ConsumerWidget {
  const ReminderSettingsGroup({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider).value;
    if (s == null) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final repo = ref.read(settingsRepositoryProvider);

    Future<void> setEnabled(String key, bool on) async {
      if (!on) return repo.set(key, false);
      // Permission is asked for only now, when the user turns a reminder on.
      final granted = await ref.read(notificationPermissionProvider).request();
      if (!granted) {
        if (context.mounted) SwToast.show(context, message: l.reminderDenied);
        return;
      }
      await repo.set(key, true);
    }

    Widget timeChip(String key, int minutes, String pickerTitle) => _TimeChip(
          minutes: minutes,
          onTap: () async {
            final picked = await showTimePicker(
              context: context,
              initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
              helpText: pickerTitle,
            );
            if (picked != null) await repo.set(key, picked.hour * 60 + picked.minute);
          },
        );

    const controlsPadding = EdgeInsets.fromLTRB(SwSpace.lg, 0, SwSpace.lg, SwSpace.md);

    return SettingsGroup(title: l.reminderSection, children: [
      SwSwitchRow(
        title: l.reminderWorkout,
        value: s.workoutReminderEnabled,
        onChanged: (v) => setEnabled(SettingsKeys.workoutReminderEnabled, v),
      ),
      if (s.workoutReminderEnabled)
        Padding(
          padding: controlsPadding,
          child: Wrap(
            spacing: SwSpace.xs,
            children: [
              ..._weekdayChips(context, s.workoutReminderDays, (days) {
                repo.set(SettingsKeys.workoutReminderDays, formatWeekdays(days));
              }),
              timeChip(SettingsKeys.workoutReminderMinutes, s.workoutReminderMinutes, l.reminderWorkoutTimeTitle),
            ],
          ),
        ),
      SwSwitchRow(
        title: l.reminderCheckin,
        value: s.checkinReminderEnabled,
        onChanged: (v) => setEnabled(SettingsKeys.checkinReminderEnabled, v),
      ),
      if (s.checkinReminderEnabled)
        Padding(
          padding: controlsPadding,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: timeChip(SettingsKeys.checkinReminderMinutes, s.checkinReminderMinutes, l.reminderCheckinTimeTitle),
          ),
        ),
      Padding(
        padding: const EdgeInsets.all(SwSpace.lg),
        child: Text(l.reminderHelp, style: sw.text.caption.copyWith(color: sw.colors.muted)),
      ),
    ]);
  }
}

/// Seven day chips, starting on the locale's first day of the week. Each shows the short day
/// name and is read out with the full name and its selected state.
List<Widget> _weekdayChips(BuildContext context, Set<int> selected, ValueChanged<Set<int>> onChanged) {
  final locale = AppLocalizations.of(context).localeName;
  // MaterialLocalizations counts from Sunday = 0; ISO weekdays run Monday = 1 to Sunday = 7.
  final first = MaterialLocalizations.of(context).firstDayOfWeekIndex;
  final days = [for (var i = 0; i < 7; i++) (first + i + 6) % 7 + 1];
  // 2024-01-01 was a Monday, so day d of that week has ISO weekday d.
  String name(int weekday, String pattern) => DateFormat(pattern, locale).format(DateTime(2024, 1, weekday));
  return [
    for (final d in days)
      _Chip(
        label: name(d, 'E'),
        semanticLabel: name(d, 'EEEE'),
        selected: selected.contains(d),
        onTap: () => onChanged(selected.contains(d) ? ({...selected}..remove(d)) : {...selected, d}),
      ),
  ];
}

/// The reminder time as a chip; tapping it opens the time picker. Follows the phone's 24-hour
/// setting, as the picker does.
class _TimeChip extends StatelessWidget {
  const _TimeChip({required this.minutes, required this.onTap});

  final int minutes;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final time = MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    return _Chip(
      label: time,
      semanticLabel: AppLocalizations.of(context).reminderTimeSemantics(time),
      icon: LucideIcons.clock,
      selected: false,
      numeric: true,
      onTap: onTap,
    );
  }
}

/// A chip at least 48 dp square. Selected chips invert to ink, never the accent: a setting is
/// chrome.
class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.semanticLabel,
    required this.selected,
    required this.onTap,
    this.icon,
    this.numeric = false,
  });

  final String label;
  final String semanticLabel;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final bool numeric;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final c = sw.colors;
    final fg = selected ? c.onPrimary : c.ink;
    return SwPressable(
      onTap: onTap,
      haptic: SwHaptic.selection,
      borderRadius: SwRadius.fullAll,
      selected: icon == null ? selected : null,
      semanticLabel: semanticLabel,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: SwSize.touch, minWidth: SwSize.touch),
        child: Center(
          widthFactor: 1,
          child: AnimatedContainer(
            duration: SwMotion.duration(context, SwMotion.fast),
            height: SwSize.chip,
            constraints: const BoxConstraints(minWidth: SwSize.touch),
            padding: const EdgeInsets.symmetric(horizontal: SwSpace.md),
            alignment: Alignment.center,
            decoration: BoxDecoration(color: selected ? c.primary : c.raised, borderRadius: SwRadius.fullAll),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: SwSize.iconSmall, color: fg),
                  const SizedBox(width: SwSpace.xs + 2),
                ],
                Text(label, style: (numeric ? sw.text.numberS : sw.text.label).copyWith(color: fg)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
