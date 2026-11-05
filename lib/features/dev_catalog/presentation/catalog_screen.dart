import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../app/providers.dart';
import '../../settings/application/theme_mode_controller.dart';
import '../../settings/domain/settings.dart';

/// Debug-only catalog of every design-system component, in the active theme.
/// Values shown here are fixtures; nothing is saved.
class CatalogScreen extends ConsumerStatefulWidget {
  const CatalogScreen({super.key});

  @override
  ConsumerState<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends ConsumerState<CatalogScreen> {
  double _weight = 32.5;
  String _range = 'week';
  final _chips = <String>{'Chest'};
  bool _done = false;
  bool _switchOn = true;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final mode = ref.watch(themeModeProvider);
    final padLabels = SwNumberPadLabels(
      done: l.actionDone,
      backspace: l.actionBackspace,
      decrease: l.actionDecrease,
      increase: l.actionIncrease,
    );

    Widget section(String title, List<Widget> children) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SwSectionHeader(title: title),
            SwGutter(
              child: SwCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < children.length; i++) ...[
                      if (i > 0) const SizedBox(height: SwSpace.md),
                      children[i],
                    ],
                  ],
                ),
              ),
            ),
          ],
        );

    Widget swatch(String name, Color color) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 64,
              height: 40,
              decoration: BoxDecoration(
                color: color,
                borderRadius: SwRadius.smAll,
                border: Border.all(color: sw.colors.line),
              ),
            ),
            const SizedBox(height: SwSpace.xs),
            Text(name, style: sw.text.caption.copyWith(color: sw.colors.muted)),
          ],
        );

    return Scaffold(
      backgroundColor: sw.colors.ground,
      body: SwScrollPage(
        title: l.designSystem,
        leading: SwIconButton(
          icon: LucideIcons.arrowLeft,
          semanticLabel: l.actionBack,
          onPressed: () => context.pop(),
        ),
        slivers: [
          SliverToBoxAdapter(
            child: SwGutter(
              top: SwSpace.md,
              child: SwSegmented<ThemeMode>(
                segments: const [(ThemeMode.system, 'System'), (ThemeMode.light, 'Light'), (ThemeMode.dark, 'Dark')],
                value: mode,
                onChanged: (m) => ref.read(settingsRepositoryProvider).set(SettingsKeys.themeMode, m.name),
              ),
            ),
          ),
          SliverList.list(
            children: [
              section('Brand', [
                Row(
                  children: [
                    const SetwiseMark(size: 56),
                    const SizedBox(width: SwSpace.lg),
                    SetwiseMark(size: 56, color: sw.colors.accent),
                    const SizedBox(width: SwSpace.lg),
                    const SetwiseMark(size: 24),
                    const SizedBox(width: SwSpace.sm),
                    const SetwiseMark(size: 16),
                  ],
                ),
                Text(l.tagline, style: sw.text.heading),
              ]),
              section('Colour', [
                Wrap(
                  spacing: SwSpace.md,
                  runSpacing: SwSpace.md,
                  children: [
                    swatch('ground', sw.colors.ground),
                    swatch('surface', sw.colors.surface),
                    swatch('raised', sw.colors.raised),
                    swatch('ink', sw.colors.ink),
                    swatch('muted', sw.colors.muted),
                    swatch('faint', sw.colors.faint),
                    swatch('accent', sw.colors.accent),
                    swatch('accentSoft', sw.colors.accentSoft),
                    swatch('positive', sw.colors.positive),
                    swatch('negative', sw.colors.negative),
                  ],
                ),
              ]),
              section('Type', [
                Text('Train', style: sw.text.title),
                Text('Bench press', style: sw.text.heading),
                Text('Chest press, Machine A', style: sw.text.subheading),
                Text('Seat on 4, handles at the second notch. Keep elbows under the grips.', style: sw.text.body),
                Text('Field label', style: sw.text.label),
                Text('Last done 3 days ago', style: sw.text.caption.copyWith(color: sw.colors.muted)),
                Text('12,480 kg', style: sw.text.numberXL),
                Row(
                  children: [
                    Text('62.5', style: sw.text.numberL),
                    const SizedBox(width: SwSpace.lg),
                    Text('100.0', style: sw.text.numberL),
                    const SizedBox(width: SwSpace.lg),
                    Text('8 × 11', style: sw.text.numberM),
                  ],
                ),
              ]),
              section('Buttons', [
                SwButton(label: 'Start workout', icon: LucideIcons.play, expand: true, onPressed: () {}),
                SwButton(label: 'Finish workout', variant: SwButtonVariant.accent, expand: true, onPressed: () {}),
                Wrap(
                  spacing: SwSpace.sm,
                  runSpacing: SwSpace.sm,
                  children: [
                    SwButton(label: 'Add set', variant: SwButtonVariant.secondary, size: SwButtonSize.compact, icon: LucideIcons.plus, onPressed: () {}),
                    SwButton(label: 'Copy last time', variant: SwButtonVariant.ghost, size: SwButtonSize.compact, onPressed: () {}),
                    SwButton(label: 'Delete', variant: SwButtonVariant.destructive, size: SwButtonSize.compact, onPressed: () {}),
                    const SwButton(label: 'Disabled', size: SwButtonSize.compact, onPressed: null),
                    SwButton(label: 'Saving', size: SwButtonSize.compact, loading: true, onPressed: () {}),
                  ],
                ),
                Row(
                  children: [
                    SwIconButton(icon: LucideIcons.ellipsisVertical, semanticLabel: 'More', onPressed: () {}),
                    SwIconButton(icon: LucideIcons.pin, semanticLabel: 'Pin', filled: true, onPressed: () {}),
                    SwIconButton(icon: LucideIcons.star, semanticLabel: 'Favourite', color: sw.colors.accent, onPressed: () {}),
                  ],
                ),
              ]),
              section('Inputs', [
                SwSearchField(hint: 'Search exercises', clearLabel: l.actionClear),
                const SwTextField(label: 'Machine name', hint: 'e.g. Chest press, Machine A', helper: 'Shown next to the exercise when you log it.'),
                const SwTextField(label: 'Base weight', suffixText: 'kg', keyboardType: TextInputType.number, error: 'Enter a number between 0 and 500.'),
              ]),
              section('Chips and segments', [
                Wrap(
                  spacing: SwSpace.sm,
                  children: [
                    for (final m in ['Chest', 'Back', 'Legs', 'Shoulders'])
                      SwChip(
                        label: m,
                        selected: _chips.contains(m),
                        count: m == 'Chest' ? 18 : null,
                        onChanged: (v) => setState(() => v ? _chips.add(m) : _chips.remove(m)),
                      ),
                  ],
                ),
                SwSegmented<String>(
                  segments: const [('week', 'Week'), ('month', 'Month'), ('year', 'Year'), ('all', 'All')],
                  value: _range,
                  onChanged: (v) => setState(() => _range = v),
                ),
              ]),
              section('Switches', [
                SwSwitchRow(
                  title: 'Start after each set',
                  subtitle: 'The timer starts when you tick a set.',
                  value: _switchOn,
                  onChanged: (v) => setState(() => _switchOn = v),
                ),
                Row(
                  children: [
                    SwSwitch(value: !_switchOn, semanticLabel: 'Example', onChanged: (v) => setState(() => _switchOn = !v)),
                    const SwSwitch(value: true, semanticLabel: 'Disabled on', onChanged: null),
                    const SwSwitch(value: false, semanticLabel: 'Disabled off', onChanged: null),
                  ],
                ),
              ]),
              section('Number controls', [
                Center(
                  child: SwNumberStepper(
                    value: _weight,
                    step: 2.5,
                    unit: l.unitKg,
                    label: 'Weight',
                    decreaseLabel: l.actionDecrease,
                    increaseLabel: l.actionIncrease,
                    onChanged: (v) => setState(() => _weight = v),
                    onTapValue: () async {
                      final v = await showSwNumberPad(
                        context: context,
                        title: 'Weight',
                        initial: _weight,
                        unit: l.unitKg,
                        step: 2.5,
                        labels: padLabels,
                      );
                      if (v != null) setState(() => _weight = v);
                    },
                  ),
                ),
              ]),
              section('Set ledger', [
                SwSetLedgerHeader(setLabel: l.setLabel, lastLabel: l.lastTimeLabel, loadLabel: l.unitKg, repsLabel: l.repsLabel),
                SwSetRow(
                  badge: '1',
                  tone: SwSetTone.working,
                  previous: '60 × 8',
                  load: const SwSetValue(text: '62.5', delta: '+2.5', deltaIsBetter: true),
                  reps: const SwSetValue(text: '8'),
                  completed: true,
                  completeLabel: l.completeSet,
                  semanticSummary: 'Set 1. Last time 60 kg × 8. Today 62.5 kg × 8. Done.',
                  onToggleComplete: () {},
                ),
                SwSetRow(
                  badge: '2',
                  tone: SwSetTone.working,
                  previous: '60 × 8',
                  load: const SwSetValue(text: '60', isSuggestion: true),
                  reps: const SwSetValue(text: '8', isSuggestion: true),
                  completed: _done,
                  completeLabel: l.completeSet,
                  semanticSummary: 'Set 2. Last time 60 kg × 8. Suggested 60 kg × 8.',
                  onToggleComplete: () => setState(() => _done = !_done),
                ),
              ]),
              section('States', [
                SwEmptyState(
                  title: 'No sets on this machine yet',
                  message: 'Log a set and it will show here next time.',
                  actionLabel: 'Add set',
                  actionIcon: LucideIcons.plus,
                  onAction: () {},
                ),
                const Row(
                  children: [
                    SwSkeleton(width: 120, height: 22),
                    SizedBox(width: SwSpace.md),
                    SwSkeleton(width: 48, height: 22),
                  ],
                ),
                SwErrorBlock(message: "Couldn't load this workout.", retryLabel: l.actionRetry, onRetry: () {}),
              ]),
              section('Overlays', [
                Wrap(
                  spacing: SwSpace.sm,
                  runSpacing: SwSpace.sm,
                  children: [
                    SwButton(
                      label: 'Sheet',
                      variant: SwButtonVariant.secondary,
                      size: SwButtonSize.compact,
                      onPressed: () => showSwSheet<void>(
                        context: context,
                        title: 'Set type',
                        builder: (context) => Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (final t in ['Working set', 'Warm-up', 'Drop set', 'To failure'])
                              SwListRow(title: t, onTap: () => Navigator.pop(context)),
                            const SizedBox(height: SwSpace.lg),
                          ],
                        ),
                      ),
                    ),
                    SwButton(
                      label: 'Dialog',
                      variant: SwButtonVariant.secondary,
                      size: SwButtonSize.compact,
                      onPressed: () => showSwConfirm(
                        context: context,
                        title: 'Delete this workout?',
                        message: 'It moves to the trash for 30 days. You can restore it from History.',
                        confirmLabel: l.actionDelete,
                        cancelLabel: l.actionCancel,
                        destructive: true,
                      ),
                    ),
                    SwButton(
                      label: 'Toast',
                      variant: SwButtonVariant.secondary,
                      size: SwButtonSize.compact,
                      onPressed: () => SwToast.show(
                        context,
                        message: 'Set removed',
                        actionLabel: l.actionUndo,
                        onAction: () {},
                      ),
                    ),
                    SwButton(
                      label: 'Record toast',
                      variant: SwButtonVariant.secondary,
                      size: SwButtonSize.compact,
                      onPressed: () => SwToast.show(
                        context,
                        message: 'New record: 62.5 kg × 8 on bench press',
                        tone: SwToastTone.positive,
                      ),
                    ),
                  ],
                ),
              ]),
            ],
          ),
        ],
      ),
    );
  }
}
