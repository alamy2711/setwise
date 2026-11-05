import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/router.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/l10n/labels.dart';
import '../../../core/time/clock.dart';
import '../../../core/units/number_format.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../recovery/application/recovery_providers.dart';
import '../../recovery/presentation/checkin_sheet.dart';
import '../../recovery/presentation/recovery_format.dart';
import '../../workout/presentation/workout_format.dart';
import '../application/body_providers.dart';
import '../domain/body.dart';
import 'body_format.dart';
import 'measurement_sheet.dart';
import 'photo_widgets.dart';
import '../../health/presentation/steps_summary.dart';

/// The Progress tab's Body view: measurements, progress photos and recovery. Works from the first
/// day, with or without workouts.
class BodySlivers extends StatelessWidget {
  const BodySlivers({super.key});

  @override
  Widget build(BuildContext context) {
    return const SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(child: _MeasurementsSection()),
        SliverToBoxAdapter(child: StepsSummaryCard()),
        SliverToBoxAdapter(child: _PhotosSection()),
        SliverToBoxAdapter(child: _RecoverySection()),
      ],
    );
  }
}

/// A label set above its value, as type rather than a tile.
class BodyFigure extends StatelessWidget {
  const BodyFigure({super.key, required this.label, required this.value, this.empty = false});

  final String label;
  final String value;
  final bool empty;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    return Semantics(
      container: true,
      label: '$label: $value',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: sw.text.caption.copyWith(color: sw.colors.muted)),
            const SizedBox(height: SwSpace.xxs),
            Text(value, style: sw.text.numberL.copyWith(color: empty ? sw.colors.faint : sw.colors.ink), maxLines: 1),
          ],
        ),
      ),
    );
  }
}

// -------------------------------------------------------------------------------------------------
// Measurements

class _MeasurementsSection extends ConsumerWidget {
  const _MeasurementsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final summaries = ref.watch(measurementSummariesProvider);
    final units = ref.watch(measurementUnitsProvider);
    final now = ref.watch(clockProvider).now();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwSectionHeader(
          title: l.bodyMeasurementsTitle,
          actionLabel: l.bodyLog,
          onAction: () => showMeasurementSheet(context),
        ),
        SwGutter(
          child: switch (summaries) {
            AsyncData(value: final list) => SwCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (var i = 0; i < list.length; i++) ...[
                      if (i > 0) const SwDivider(),
                      MeasurementSummaryRow(summary: list[i], units: units, now: now),
                    ],
                  ],
                ),
              ),
            AsyncError() => SwErrorBlock(message: l.genericError),
            _ => Semantics(label: l.loadingLabel, child: const SwSkeleton(width: double.infinity, height: 280)),
          },
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: SwSpace.sm),
          child: Align(
            alignment: Alignment.centerLeft,
            child: SwButton(
              label: l.bodyTypesTitle,
              variant: SwButtonVariant.ghost,
              size: SwButtonSize.compact,
              onPressed: () => context.push(Routes.bodyTypes),
            ),
          ),
        ),
      ],
    );
  }
}

/// One type: its latest value, the change since the reading before (muted: a change in the body
/// is neither good nor bad) and the date. Opens the type's chart.
class MeasurementSummaryRow extends StatelessWidget {
  const MeasurementSummaryRow({super.key, required this.summary, required this.units, required this.now});

  final MeasurementSummary summary;
  final MeasurementUnits units;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final t = summary.type;
    final name = t.label(l);
    final latest = summary.latest;
    final value = latest == null ? l.bodyNoValue : formatMeasurement(latest.value, t.kind, units);
    final change = formatMeasurementChange(summary.change, t.kind, units, l);
    final date = latest == null ? l.bodyNoReadings : formatShortDateStart(latest.measuredAt, now, l);
    final semantics = latest == null
        ? l.bodyRowSemanticsEmpty(name)
        : change == null
            ? l.bodyRowSemantics(name, value, date)
            : l.bodyRowSemanticsChange(name, value, change, date);
    return SwPressable(
      onTap: () => context.push(Routes.bodyMeasurementPath(t.id)),
      semanticLabel: semantics,
      pressedScale: 0.99,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: SwSize.setRow),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: SwSpace.lg, vertical: SwSpace.md),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: sw.text.subheading, maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: SwSpace.xxs),
                    Text(date, style: sw.text.caption.copyWith(color: sw.colors.muted)),
                  ],
                ),
              ),
              const SizedBox(width: SwSpace.md),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(value, style: sw.text.numberM.copyWith(color: latest == null ? sw.colors.faint : sw.colors.ink)),
                  if (change != null) Text(change, style: sw.text.numberS.copyWith(color: sw.colors.muted)),
                ],
              ),
              const SizedBox(width: SwSpace.sm),
              Icon(LucideIcons.chevronRight, size: SwSize.icon, color: sw.colors.faint),
            ],
          ),
        ),
      ),
    );
  }
}

// -------------------------------------------------------------------------------------------------
// Photos

class _PhotosSection extends ConsumerWidget {
  const _PhotosSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final photos = ref.watch(progressPhotosProvider);
    final list = photos.value ?? const <ProgressPhoto>[];
    final add = SwButton(
      label: l.photoAdd,
      icon: LucideIcons.camera,
      variant: SwButtonVariant.secondary,
      size: SwButtonSize.compact,
      onPressed: () => addPhotoFlow(context, ref),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwSectionHeader(
          title: l.photoSectionTitle,
          actionLabel: list.isEmpty ? null : l.photoAll,
          onAction: () => context.push(Routes.bodyPhotos),
        ),
        SwGutter(
          child: SwCard(
            child: switch (photos) {
              AsyncError() => SwErrorBlock(message: l.genericError),
              AsyncData() when list.isEmpty => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.photoEmpty, style: sw.text.body.copyWith(color: sw.colors.muted)),
                    const SizedBox(height: SwSpace.md),
                    add,
                  ],
                ),
              AsyncData() => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PhotoGrid(photos: list.take(6).toList()),
                    const SizedBox(height: SwSpace.md),
                    Wrap(
                      spacing: SwSpace.sm,
                      runSpacing: SwSpace.sm,
                      children: [
                        add,
                        if (list.length >= 2)
                          SwButton(
                            label: l.photoCompare,
                            icon: LucideIcons.columns2,
                            variant: SwButtonVariant.secondary,
                            size: SwButtonSize.compact,
                            onPressed: () => context.push(Routes.bodyCompare),
                          ),
                      ],
                    ),
                  ],
                ),
              _ => Semantics(label: l.loadingLabel, child: const SwSkeleton(width: double.infinity, height: 120)),
            },
          ),
        ),
      ],
    );
  }
}

// -------------------------------------------------------------------------------------------------
// Recovery

class _RecoverySection extends ConsumerWidget {
  const _RecoverySection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final now = ref.watch(clockProvider).now();
    final days = lastDays(now, 14);
    final data = ref.watch(checkinsSinceProvider(days.first));
    final list = data.value ?? const [];
    final byDay = {for (final c in list) c.day: c};
    final week = recoveryAverages(list, days.skip(7));
    final today = byDay[days.last];
    final checkIn = SwButton(
      label: today == null ? l.checkinAction : l.checkinEditToday,
      variant: SwButtonVariant.secondary,
      size: SwButtonSize.compact,
      onPressed: () => showCheckinSheet(context, day: days.last, existing: today),
    );
    final nights = [
      for (final d in days)
        if (byDay[d]?.sleep != null) d
    ].length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwSectionHeader(
          title: l.checkinRecoveryTitle,
          actionLabel: l.checkinAll,
          onAction: () => context.push(Routes.recovery),
        ),
        SwGutter(
          child: SwCard(
            child: switch (data) {
              AsyncError() => SwErrorBlock(message: l.genericError),
              AsyncData() when list.isEmpty => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.checkinRecentEmpty, style: sw.text.body.copyWith(color: sw.colors.muted)),
                    const SizedBox(height: SwSpace.md),
                    checkIn,
                  ],
                ),
              AsyncData() => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: BodyFigure(
                            label: l.checkinSleepAverage,
                            value: week.sleep == null ? l.bodyNoValue : formatSleep(week.sleep!),
                            empty: week.sleep == null,
                          ),
                        ),
                        const SizedBox(width: SwSpace.lg),
                        Expanded(
                          child: BodyFigure(
                            label: l.checkinEnergyAverage,
                            value: week.energy == null
                                ? l.bodyNoValue
                                : l.checkinEnergyOutOf(formatLogNumber(double.parse(week.energy!.toStringAsFixed(1)))),
                            empty: week.energy == null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: SwSpace.lg),
                    Text(l.checkinSleepChartTitle, style: sw.text.caption.copyWith(color: sw.colors.muted)),
                    const SizedBox(height: SwSpace.sm),
                    SwBarChart(
                      height: 140,
                      bars: [
                        for (final d in days)
                          SwBarDatum(
                            label: formatDay(dayFromKey(d), now, l),
                            value: (byDay[d]?.sleep?.inMinutes ?? 0) / 60,
                            axisLabel: DateFormat('d', l.localeName).format(dayFromKey(d)),
                          ),
                      ],
                      formatY: (v) => l.checkinHoursValue(formatLogNumber(double.parse(v.toStringAsFixed(1)))),
                      highlightIndex: days.length - 1,
                      detail: (i) {
                        final s = byDay[days[i]]?.sleep;
                        return s == null ? l.checkinNoSleep : l.checkinSummarySlept(formatSleep(s));
                      },
                      semanticLabel: l.checkinSleepChartSemantics(days.length, nights),
                    ),
                    const SizedBox(height: SwSpace.md),
                    Align(alignment: Alignment.centerLeft, child: checkIn),
                  ],
                ),
              _ => Semantics(label: l.loadingLabel, child: const SwSkeleton(width: double.infinity, height: 200)),
            },
          ),
        ),
      ],
    );
  }
}
