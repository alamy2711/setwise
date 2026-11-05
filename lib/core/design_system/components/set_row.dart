import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/setwise_theme.dart';
import '../tokens/metrics.dart';
import 'pressable.dart';

/// Visual tone of a set's badge.
enum SwSetTone { working, warmup, drop, failure }

/// A value in the ledger: either today's entry or a suggestion carried from last time.
class SwSetValue {
  const SwSetValue({required this.text, this.isSuggestion = false, this.delta, this.deltaIsBetter});

  /// Already formatted, e.g. "32.5" or "10".
  final String text;

  /// True when the value is last time's, not yet confirmed by the user. Drawn faint.
  final bool isSuggestion;

  /// Difference from last time, e.g. "+2.5". Shown only when the value is the user's own.
  final String? delta;
  final bool? deltaIsBetter;
}

/// Column headers for the set ledger. Keep widths in sync with [SwSetRow].
class SwSetLedgerHeader extends StatelessWidget {
  const SwSetLedgerHeader({
    super.key,
    required this.setLabel,
    required this.lastLabel,
    required this.loadLabel,
    required this.repsLabel,
  });

  final String setLabel;
  final String lastLabel;

  /// Null for exercises without a load (reps only, time only): the column is left out.
  final String? loadLabel;
  final String repsLabel;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final style = sw.text.caption.copyWith(color: sw.colors.faint);
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final cols = _SetCols.forWidth(constraints.maxWidth);
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: SwSpace.sm),
            child: Row(
              children: [
                SizedBox(
                  width: cols.badge,
                  child: Text(setLabel, style: style, textAlign: TextAlign.center, maxLines: 1),
                ),
                const SizedBox(width: SwSpace.sm),
                Expanded(
                  child: Text(lastLabel, style: style, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
                if (loadLabel != null)
                  SizedBox(
                    width: cols.load,
                    child: Text(loadLabel!, style: style, textAlign: TextAlign.center, maxLines: 1),
                  ),
                SizedBox(
                  width: cols.reps,
                  child: Text(repsLabel, style: style, textAlign: TextAlign.center, maxLines: 1),
                ),
                SizedBox(width: cols.check),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Column widths for the ledger. Narrow phones (under ~340dp) get the compact set, so the
/// "last time" column never collapses.
class _SetCols {
  const _SetCols(this.badge, this.load, this.reps, this.check);

  final double badge;
  final double load;
  final double reps;
  final double check;

  static const regular = _SetCols(32, 92, 68, 52);
  static const compact = _SetCols(24, 72, 50, 48);

  static _SetCols forWidth(double width) => width < 320 ? compact : regular;
}

/// One row of the set ledger: set badge · last time · today's load · today's reps · complete.
///
/// Last time's values appear faint with a pin dot. When today's values are still suggestions,
/// completing the set accepts them in one tap.
class SwSetRow extends StatelessWidget {
  const SwSetRow({
    super.key,
    required this.badge,
    required this.tone,
    required this.load,
    required this.reps,
    required this.completed,
    required this.onToggleComplete,
    required this.semanticSummary,
    required this.completeLabel,
    this.previous,
    this.onTapPrevious,
    this.onTapLoad,
    this.onTapReps,
    this.onLongPress,
    this.showLoad = true,
    this.recordLabel,
  });

  /// A short mark ("PR") shown under the badge in the accent colour when this set is a
  /// personal record. Records are data, so they get the accent. Include it in [semanticSummary].
  final String? recordLabel;

  /// False for exercises without a load; matches a header with a null `loadLabel`.
  final bool showLoad;

  /// "1", "2"… for working sets, a letter for warm-up / drop / failure.
  final String badge;
  final SwSetTone tone;

  /// Last time's set, already formatted ("30 kg × 12"), or null if there is none.
  final String? previous;
  final SwSetValue? load;
  final SwSetValue? reps;
  final bool completed;
  final VoidCallback? onToggleComplete;
  final VoidCallback? onTapPrevious;
  final VoidCallback? onTapLoad;
  final VoidCallback? onTapReps;
  final VoidCallback? onLongPress;

  /// Full sentence for screen readers, e.g. "Set 2. Last time 35 kg × 10. Today 37.5 kg × 8."
  final String semanticSummary;
  final String completeLabel;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final c = sw.colors;
    final duration = SwMotion.duration(context, SwMotion.base);
    final badgeColor = switch (tone) {
      SwSetTone.working => c.muted,
      SwSetTone.warmup => c.warning,
      SwSetTone.drop => c.accent,
      SwSetTone.failure => c.negative,
    };

    return Semantics(
      container: true,
      label: semanticSummary,
      child: GestureDetector(
        onLongPress: onLongPress,
        child: AnimatedContainer(
          duration: duration,
          curve: SwMotion.standard,
          constraints: const BoxConstraints(minHeight: SwSize.setRow),
          padding: const EdgeInsets.symmetric(horizontal: SwSpace.sm),
          decoration: BoxDecoration(
            color: completed ? c.accentSoft : const Color(0x00000000),
            borderRadius: SwRadius.mdAll,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final cols = _SetCols.forWidth(constraints.maxWidth);
              return Row(
                children: [
                  SizedBox(
                    width: cols.badge,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          badge,
                          textAlign: TextAlign.center,
                          style: sw.text.numberM.copyWith(color: completed ? c.ink : badgeColor),
                        ),
                        if (recordLabel != null)
                          Text(
                            recordLabel!,
                            maxLines: 1,
                            textAlign: TextAlign.center,
                            style: sw.text.caption.copyWith(
                              fontSize: 11,
                              height: 1.1,
                              fontWeight: FontWeight.w700,
                              fontVariations: const [FontVariation('wght', 700), FontVariation('wdth', 100)],
                              color: c.accent,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: SwSpace.sm),
                  Expanded(
                    child: previous == null
                        ? Text('—', style: sw.text.numberS.copyWith(color: c.faint))
                        : SwPressable(
                            onTap: onTapPrevious,
                            borderRadius: SwRadius.smAll,
                            isButton: onTapPrevious != null,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: SwSize.touch),
                              child: Row(
                                children: [
                                  Container(
                                    width: 5,
                                    height: 5,
                                    decoration: BoxDecoration(color: c.faint, shape: BoxShape.circle),
                                  ),
                                  const SizedBox(width: SwSpace.xs + 2),
                                  Flexible(
                                    // Scale down rather than truncate: last time's value must stay readable.
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        previous!,
                                        maxLines: 1,
                                        style: sw.text.numberS.copyWith(color: c.faint),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                  ),
                  if (showLoad) _ValueCell(width: cols.load, value: load, onTap: onTapLoad),
                  _ValueCell(width: cols.reps, value: reps, onTap: onTapReps),
                  SizedBox(
                    width: cols.check,
                    child: Center(
                      child: _CompleteToggle(
                        completed: completed,
                        label: completeLabel,
                        onTap: onToggleComplete,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ValueCell extends StatelessWidget {
  const _ValueCell({required this.width, required this.value, required this.onTap});

  final double width;
  final SwSetValue? value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final c = sw.colors;
    final v = value;
    return SizedBox(
      width: width,
      child: SwPressable(
        onTap: onTap,
        borderRadius: SwRadius.smAll,
        child: ExcludeSemantics(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: SwSize.touch),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  v?.text ?? '–',
                  style: sw.text.numberL.copyWith(color: v == null || v.isSuggestion ? c.faint : c.ink),
                ),
                if (v?.delta != null && !v!.isSuggestion)
                  Text(
                    v.delta!,
                    style: sw.text.numberS.copyWith(
                      fontSize: 11.5,
                      color: switch (v.deltaIsBetter) {
                        true => c.positive,
                        false => c.negative,
                        null => c.faint,
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CompleteToggle extends StatelessWidget {
  const _CompleteToggle({required this.completed, required this.label, required this.onTap});

  final bool completed;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.sw.colors;
    final duration = SwMotion.duration(context, SwMotion.base);
    return SwPressable(
      onTap: onTap,
      haptic: completed ? SwHaptic.selection : SwHaptic.medium,
      borderRadius: SwRadius.fullAll,
      semanticLabel: label,
      selected: completed,
      pressedScale: 0.88,
      child: SizedBox.square(
        dimension: SwSize.touch,
        child: Center(
          child: AnimatedContainer(
            duration: duration,
            curve: SwMotion.emphasized,
            width: SwSize.completeToggle,
            height: SwSize.completeToggle,
            decoration: BoxDecoration(shape: BoxShape.circle, color: completed ? c.accent : c.raised),
            child: AnimatedSwitcher(
              duration: duration,
              transitionBuilder: (child, a) => ScaleTransition(scale: a, child: child),
              child: Icon(
                LucideIcons.check,
                key: ValueKey(completed),
                size: SwSize.icon,
                color: completed ? c.onAccent : c.faint,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
