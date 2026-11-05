import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/design_system/components/home_components.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/recovery_providers.dart';
import '../domain/recovery.dart';
import 'checkin_sheet.dart';
import 'energy_faces.dart';
import 'recovery_format.dart';

/// Train tab: today's check-in, all taps. Sleep on a stepper (last night's guess shown faint until
/// touched), energy as five faces, and the rest (soreness, rest day, note) behind one button.
/// Every tap is saved at once. Comes with its own gutter.
class RecoveryTodayCard extends ConsumerStatefulWidget {
  const RecoveryTodayCard({super.key});

  @override
  ConsumerState<RecoveryTodayCard> createState() => _RecoveryTodayCardState();
}

class _RecoveryTodayCardState extends ConsumerState<RecoveryTodayCard> {
  /// Taps not yet reflected by the stream. Null means "follow the stream".
  ({Duration? sleep, bool clearSleep})? _sleep;
  ({int? energy})? _energy;
  Future<void> _writes = Future.value();

  static const _sleepStep = Duration(minutes: 15);
  static const _sleepMax = Duration(hours: 16);
  static const _sleepGuess = Duration(hours: 7);

  String get _day => dayKey(ref.read(clockProvider).now());

  /// Writes the stored check-in with this card's pending sleep and energy on top, in order.
  void _write() {
    final sleep = _sleep;
    final energy = _energy;
    _writes = _writes.then((_) async {
      final stored = ref.read(checkinForDayProvider(_day)).value ?? DailyCheckin(day: _day);
      var next = stored;
      if (sleep != null) {
        next = sleep.clearSleep ? next.copyWith(clearSleep: true) : next.copyWith(sleep: sleep.sleep);
      }
      if (energy != null) {
        next = energy.energy == null ? next.copyWith(clearEnergy: true) : next.copyWith(energy: energy.energy);
      }
      await ref.read(recoveryRepositoryProvider).save(next);
    });
  }

  void _stepSleep(Duration current, int direction) {
    var next = current + _sleepStep * direction;
    if (next > _sleepMax) next = _sleepMax;
    setState(() => _sleep = next <= Duration.zero ? (sleep: null, clearSleep: true) : (sleep: next, clearSleep: false));
    _write();
  }

  void _setSleep(Duration value) {
    setState(() => _sleep = (sleep: value, clearSleep: false));
    _write();
  }

  void _setEnergy(int? current, int e) {
    setState(() => _energy = (energy: current == e ? null : e));
    _write();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final c = sw.colors;
    final day = dayKey(ref.watch(clockProvider).now());
    final stored = ref.watch(checkinForDayProvider(day));
    if (stored is! AsyncData<DailyCheckin?>) return const SizedBox.shrink();
    final checkin = stored.value;

    // Drop pending values once the stream has caught up with them.
    final pendingSleep = _sleep;
    if (pendingSleep != null &&
        (pendingSleep.clearSleep ? checkin?.sleep == null : checkin?.sleep == pendingSleep.sleep)) {
      _sleep = null;
    }
    if (_energy != null && checkin?.energy == _energy!.energy) _energy = null;

    final sleep = _sleep == null ? checkin?.sleep : (_sleep!.clearSleep ? null : _sleep!.sleep);
    final energy = _energy == null ? checkin?.energy : _energy!.energy;
    final recent = ref.watch(checkinsProvider).value ?? const [];
    final guess = recent.where((x) => x.day != day && x.sleep != null).firstOrNull?.sleep ?? _sleepGuess;
    final shownSleep = sleep ?? guess;
    final sore = checkin?.soreness.length ?? 0;

    return SwGutter(
      top: SwSpace.md,
      child: SwCard(
        padding: const EdgeInsets.fromLTRB(SwSpace.md, SwSpace.sm, SwSpace.xs, SwSpace.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                HomeIconBadge(icon: HomeIcons.moon, size: 36, color: sleep == null ? c.muted : c.accent),
                const SizedBox(width: SwSpace.xs),
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: HomeStepper(
                        value: formatSleep(shownSleep),
                        unit: l.checkinHoursUnit,
                        ghost: sleep == null,
                        label: l.checkinSleep,
                        decreaseLabel: l.homeV2SleepLess,
                        increaseLabel: l.homeV2SleepMore,
                        canDecrease: sleep == null || sleep > Duration.zero,
                        canIncrease: shownSleep < _sleepMax,
                        onStep: (d) => sleep == null ? _setSleep(guess + _sleepStep * d) : _stepSleep(sleep, d),
                        onTapValue: sleep == null ? () => _setSleep(guess) : null,
                        valueWidth: 72,
                        compact: true,
                      ),
                    ),
                  ),
                ),
                _MoreButton(
                  sore: sore,
                  restDay: checkin?.isRestDay ?? false,
                  label: l.homeV2CheckinMore,
                  onTap: () => showCheckinSheet(context, day: day, existing: checkin),
                ),
              ],
            ),
            const SizedBox(height: SwSpace.sm),
            Padding(
              padding: const EdgeInsets.only(right: SwSpace.sm),
              child: EnergyFaces(value: energy, onSelect: (e) => _setEnergy(energy, e)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Opens the full check-in. Shows a count of sore muscles, or a bed on a rest day.
class _MoreButton extends StatelessWidget {
  const _MoreButton({required this.sore, required this.restDay, required this.label, required this.onTap});

  final int sore;
  final bool restDay;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final c = sw.colors;
    final active = sore > 0 || restDay;
    return SwPressable(
      onTap: onTap,
      borderRadius: SwRadius.fullAll,
      semanticLabel: label,
      child: SizedBox(
        height: SwSize.touch,
        child: Center(
          widthFactor: 1,
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: SwSpace.md),
            decoration: BoxDecoration(color: active ? c.accentSoft : c.raised, borderRadius: SwRadius.fullAll),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SwIcon(restDay ? HomeIcons.bed : HomeIcons.muscle, size: 20, color: active ? c.accent : c.ink),
                if (sore > 0) ...[
                  const SizedBox(width: SwSpace.xs + 2),
                  Text('$sore', style: sw.text.numberS.copyWith(color: c.accent, fontWeight: FontWeight.w700)),
                ],
                const SizedBox(width: SwSpace.xs),
                SwIcon(SwIcons.chevronRight, size: 16, color: active ? c.accent : c.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
