import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/units/number_format.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Debug-only, high-fidelity preview of the workout logging screen, built from real components
/// with fixture data held in memory. It is the visual spec for Phase 2; nothing here is saved.
class WorkoutPreviewScreen extends StatefulWidget {
  const WorkoutPreviewScreen({super.key});

  @override
  State<WorkoutPreviewScreen> createState() => _WorkoutPreviewScreenState();
}

class _PreviewSet {
  _PreviewSet({this.tone = SwSetTone.working, this.lastLoad, this.lastReps, this.load, this.reps, this.done = false});

  SwSetTone tone;
  double? lastLoad;
  int? lastReps;
  double? load;
  int? reps;
  bool done;
}

class _PreviewExercise {
  _PreviewExercise(this.name, this.machine, this.note, this.step, this.sets);

  final String name;
  final String machine;
  final String? note;
  final double step;
  final List<_PreviewSet> sets;
}

class _WorkoutPreviewScreenState extends State<WorkoutPreviewScreen> {
  final _started = DateTime.now().subtract(const Duration(minutes: 31, seconds: 40));
  Timer? _tick;
  DateTime? _restEnds;
  static const _restFor = Duration(seconds: 90);

  final _exercises = [
    _PreviewExercise('Bench press', 'Barbell, rack 3', null, 2.5, [
      _PreviewSet(tone: SwSetTone.warmup, lastLoad: 40, lastReps: 10, load: 40, reps: 10, done: true),
      _PreviewSet(lastLoad: 60, lastReps: 8, load: 62.5, reps: 8, done: true),
      _PreviewSet(lastLoad: 60, lastReps: 8, load: 62.5, reps: 7, done: true),
      _PreviewSet(lastLoad: 60, lastReps: 7),
    ]),
    _PreviewExercise('Chest press', 'Machine A', 'Seat on 4, handles at the second notch.', 5, [
      _PreviewSet(lastLoad: 45, lastReps: 12),
      _PreviewSet(lastLoad: 50, lastReps: 10),
      _PreviewSet(lastLoad: 50, lastReps: 9),
    ]),
    _PreviewExercise('Lat pulldown', 'Cable station 2', null, 5, [
      _PreviewSet(lastLoad: 55, lastReps: 10),
      _PreviewSet(lastLoad: 55, lastReps: 10),
      _PreviewSet(lastLoad: 55, lastReps: 8),
    ]),
  ];

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_restEnds != null && DateTime.now().isAfter(_restEnds!)) _restEnds = null;
      setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  String _clock(Duration d) {
    final m = d.inMinutes;
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  SwSetValue? _loadValue(_PreviewSet s) {
    final value = s.load ?? s.lastLoad;
    if (value == null) return null;
    if (s.load == null) return SwSetValue(text: formatLogNumber(value), isSuggestion: true);
    final delta = s.lastLoad == null ? null : s.load! - s.lastLoad!;
    return SwSetValue(
      text: formatLogNumber(value),
      delta: delta == null || delta == 0 ? null : '${delta > 0 ? '+' : '−'}${formatLogNumber(delta.abs())}',
      deltaIsBetter: delta == null || delta == 0 ? null : delta > 0,
    );
  }

  SwSetValue? _repsValue(_PreviewSet s) {
    final value = s.reps ?? s.lastReps;
    if (value == null) return null;
    if (s.reps == null) return SwSetValue(text: '$value', isSuggestion: true);
    final delta = s.lastReps == null ? null : s.reps! - s.lastReps!;
    return SwSetValue(
      text: '$value',
      delta: delta == null || delta == 0 ? null : '${delta > 0 ? '+' : '−'}${delta.abs()}',
      deltaIsBetter: delta == null || delta == 0 ? null : delta > 0,
    );
  }

  void _toggle(_PreviewSet s) {
    setState(() {
      if (!s.done) {
        // Completing a suggested set accepts last time's values.
        s.load ??= s.lastLoad;
        s.reps ??= s.lastReps;
        s.done = true;
        _restEnds = DateTime.now().add(_restFor);
      } else {
        s.done = false;
      }
    });
  }

  Future<void> _editLoad(_PreviewExercise e, _PreviewSet s, AppLocalizations l) async {
    final v = await showSwNumberPad(
      context: context,
      title: '${e.name}, ${e.machine}',
      initial: s.load ?? s.lastLoad,
      unit: l.unitKg,
      step: e.step,
      labels: _padLabels(l),
    );
    if (v != null) setState(() => s.load = v);
  }

  Future<void> _editReps(_PreviewExercise e, _PreviewSet s, AppLocalizations l) async {
    final v = await showSwNumberPad(
      context: context,
      title: '${e.name}, ${l.repsLabel.toLowerCase()}',
      initial: (s.reps ?? s.lastReps)?.toDouble(),
      allowDecimal: false,
      labels: _padLabels(l),
    );
    if (v != null) setState(() => s.reps = v.round());
  }

  SwNumberPadLabels _padLabels(AppLocalizations l) => SwNumberPadLabels(
        done: l.actionDone,
        backspace: l.actionBackspace,
        decrease: l.actionDecrease,
        increase: l.actionIncrease,
      );

  void _removeSet(_PreviewExercise e, int index) {
    final removed = e.sets.removeAt(index);
    setState(() {});
    SwToast.show(
      context,
      message: 'Set removed',
      actionLabel: AppLocalizations.of(context).actionUndo,
      onAction: () => setState(() => e.sets.insert(index, removed)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final elapsed = DateTime.now().difference(_started);
    final rest = _restEnds?.difference(DateTime.now());

    return Scaffold(
      backgroundColor: sw.colors.ground,
      body: Column(
        children: [
          Expanded(
            child: SwScrollPage(
              title: 'Upper body',
              subtitle: '${elapsed.inMinutes} min in',
              leading: SwIconButton(
                icon: LucideIcons.chevronDown,
                semanticLabel: l.actionBack,
                onPressed: () => context.pop(),
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: SwSpace.md),
                  child: SwButton(
                    label: 'Finish',
                    variant: SwButtonVariant.accent,
                    size: SwButtonSize.compact,
                    onPressed: () => SwToast.show(context, message: 'Preview only, nothing was saved'),
                  ),
                ),
              ],
              bottomPadding: 120,
              slivers: [
                SliverList.list(
                  children: [
                    for (final e in _exercises)
                      SwGutter(
                        top: SwSpace.md,
                        child: _ExerciseBlock(
                          exercise: e,
                          l: l,
                          loadValue: _loadValue,
                          repsValue: _repsValue,
                          onToggle: _toggle,
                          onEditLoad: (s) => _editLoad(e, s, l),
                          onEditReps: (s) => _editReps(e, s, l),
                          onRemove: (i) => _removeSet(e, i),
                          onAddSet: () => setState(() {
                            final last = e.sets.isEmpty ? null : e.sets.last;
                            e.sets.add(_PreviewSet(lastLoad: last?.load ?? last?.lastLoad, lastReps: last?.reps ?? last?.lastReps));
                          }),
                        ),
                      ),
                    SwGutter(
                      top: SwSpace.lg,
                      child: SwButton(
                        label: 'Add exercise',
                        icon: LucideIcons.plus,
                        variant: SwButtonVariant.secondary,
                        expand: true,
                        onPressed: () {},
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          AnimatedSize(
            duration: SwMotion.duration(context, SwMotion.base),
            curve: SwMotion.emphasized,
            child: rest == null
                ? const SizedBox(width: double.infinity)
                : _RestBar(
                    remaining: rest,
                    total: _restFor,
                    label: _clock(rest + const Duration(milliseconds: 999)),
                    onAdjust: (s) => setState(() => _restEnds = _restEnds!.add(Duration(seconds: s))),
                    onSkip: () => setState(() => _restEnds = null),
                  ),
          ),
        ],
      ),
    );
  }
}

class _ExerciseBlock extends StatelessWidget {
  const _ExerciseBlock({
    required this.exercise,
    required this.l,
    required this.loadValue,
    required this.repsValue,
    required this.onToggle,
    required this.onEditLoad,
    required this.onEditReps,
    required this.onRemove,
    required this.onAddSet,
  });

  final _PreviewExercise exercise;
  final AppLocalizations l;
  final SwSetValue? Function(_PreviewSet) loadValue;
  final SwSetValue? Function(_PreviewSet) repsValue;
  final void Function(_PreviewSet) onToggle;
  final void Function(_PreviewSet) onEditLoad;
  final void Function(_PreviewSet) onEditReps;
  final void Function(int) onRemove;
  final VoidCallback onAddSet;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final e = exercise;
    var working = 0;
    return SwCard(
      padding: const EdgeInsets.fromLTRB(SwSpace.sm, SwSpace.md, SwSpace.sm, SwSpace.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: SwSpace.sm),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(e.name, style: sw.text.subheading),
                      Text(e.machine, style: sw.text.caption.copyWith(color: sw.colors.muted)),
                    ],
                  ),
                ),
                SwIconButton(icon: LucideIcons.ellipsis, semanticLabel: 'Exercise options', onPressed: () {}),
              ],
            ),
          ),
          if (e.note != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(SwSpace.sm, SwSpace.xs, SwSpace.sm, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(LucideIcons.pin, size: 14, color: sw.colors.muted),
                  ),
                  const SizedBox(width: SwSpace.xs + 2),
                  Expanded(child: Text(e.note!, style: sw.text.caption.copyWith(color: sw.colors.muted))),
                ],
              ),
            ),
          const SizedBox(height: SwSpace.md),
          SwSetLedgerHeader(setLabel: l.setLabel, lastLabel: l.lastTimeLabel, loadLabel: l.unitKg, repsLabel: l.repsLabel),
          for (var i = 0; i < e.sets.length; i++)
            Builder(builder: (context) {
              final s = e.sets[i];
              final badge = switch (s.tone) {
                SwSetTone.warmup => 'W',
                SwSetTone.drop => 'D',
                SwSetTone.failure => 'F',
                SwSetTone.working => '${++working}',
              };
              final last = s.lastLoad == null ? null : '${formatLogNumber(s.lastLoad!)} × ${s.lastReps}';
              return SwSetRow(
                badge: badge,
                tone: s.tone,
                previous: last,
                load: loadValue(s),
                reps: repsValue(s),
                completed: s.done,
                completeLabel: l.completeSet,
                semanticSummary: 'Set $badge. Last time ${last ?? 'none'}.',
                onToggleComplete: () => onToggle(s),
                onTapLoad: () => onEditLoad(s),
                onTapReps: () => onEditReps(s),
                onLongPress: () => onRemove(i),
              );
            }),
          Padding(
            padding: const EdgeInsets.only(top: SwSpace.xs),
            child: Row(
              children: [
                SwButton(
                  label: 'Add set',
                  icon: LucideIcons.plus,
                  variant: SwButtonVariant.ghost,
                  size: SwButtonSize.compact,
                  onPressed: onAddSet,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RestBar extends StatelessWidget {
  const _RestBar({
    required this.remaining,
    required this.total,
    required this.label,
    required this.onAdjust,
    required this.onSkip,
  });

  final Duration remaining;
  final Duration total;
  final String label;
  final ValueChanged<int> onAdjust;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final progress = (remaining.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0);
    return Container(
      decoration: BoxDecoration(
        color: sw.colors.surface,
        border: Border(top: BorderSide(color: sw.colors.line)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: progress,
                child: Container(height: 3, color: sw.colors.accent),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(SwSpace.gutter, SwSpace.sm, SwSpace.sm, SwSpace.sm),
              child: Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Rest', style: sw.text.caption.copyWith(color: sw.colors.muted)),
                      Semantics(liveRegion: false, child: Text(label, style: sw.text.numberL)),
                    ],
                  ),
                  const Spacer(),
                  SwButton(label: '−15', variant: SwButtonVariant.secondary, size: SwButtonSize.compact, onPressed: () => onAdjust(-15)),
                  const SizedBox(width: SwSpace.sm),
                  SwButton(label: '+15', variant: SwButtonVariant.secondary, size: SwButtonSize.compact, onPressed: () => onAdjust(15)),
                  const SizedBox(width: SwSpace.xs),
                  SwButton(label: 'Skip', variant: SwButtonVariant.ghost, size: SwButtonSize.compact, onPressed: onSkip),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
