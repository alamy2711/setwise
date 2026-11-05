import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/router.dart';
import '../../../core/design_system/components/progress_visuals.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/l10n/labels.dart';
import '../../../core/time/clock.dart';
import '../../../core/units/number_format.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../health/presentation/steps_summary.dart';
import '../../recovery/application/recovery_providers.dart';
import '../../recovery/presentation/checkin_sheet.dart';
import '../../recovery/presentation/recovery_format.dart';
import '../../workout/presentation/workout_format.dart';
import '../application/body_providers.dart';
import '../domain/body.dart';
import 'body_format.dart';
import 'measurement_sheet.dart';
import 'photo_widgets.dart';

/// The Progress tab's Body view: measurements as tiles with their trend, steps, progress photos
/// and recovery. Works from the first day, with or without workouts.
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

/// A figure with an icon and label above it, e.g. the 7-day sleep average.
class BodyFigure extends StatelessWidget {
  const BodyFigure({super.key, required this.label, required this.value, this.icon, this.empty = false});

  final String label;
  final String value;
  final SwIconData? icon;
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
            Row(
              children: [
                if (icon != null) ...[
                  SwIcon(icon, size: SwSize.iconSmall, color: sw.colors.accent),
                  const SizedBox(width: SwSpace.xs),
                ],
                Expanded(
                  child: Text(
                    label,
                    style: sw.text.caption.copyWith(color: sw.colors.muted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: SwSpace.xxs),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: sw.text.numberXL.copyWith(color: empty ? sw.colors.faint : sw.colors.ink),
                maxLines: 1,
              ),
            ),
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
            AsyncData(value: final list) => _MeasurementGrid(list: list, units: units, now: now),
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
              icon: SwIcons.slidersHorizontal,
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

/// Types with readings as tiles, two to a row; the rest as chips that log a first reading.
class _MeasurementGrid extends StatelessWidget {
  const _MeasurementGrid({required this.list, required this.units, required this.now});

  final List<MeasurementSummary> list;
  final MeasurementUnits units;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tracked = [for (final s in list) if (s.latest != null) s];
    final untracked = [for (final s in list) if (s.latest == null) s];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (tracked.isNotEmpty)
          SwTileGrid(
            children: [for (final s in tracked) MeasurementTile(summary: s, units: units, now: now)],
          ),
        if (untracked.isNotEmpty) ...[
          if (tracked.isNotEmpty) const SizedBox(height: SwSpace.sm),
          Wrap(
            spacing: SwSpace.sm,
            children: [
              // Not tracked yet: one tap logs a first reading.
              for (final s in untracked)
                SwChip(
                  label: s.type.label(l),
                  icon: SwIcons.plus,
                  selected: false,
                  onChanged: (_) => showMeasurementSheet(context, typeId: s.type.id),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// One type with readings: the latest value big, a small trend line of the recent readings, and
/// the change since the reading before (muted: a change in the body is neither good nor bad).
/// Opens the type's chart.
class MeasurementTile extends ConsumerWidget {
  const MeasurementTile({super.key, required this.summary, required this.units, required this.now});

  /// Readings in the trend line.
  static const recent = 12;

  final MeasurementSummary summary;
  final MeasurementUnits units;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final c = sw.colors;
    final t = summary.type;
    final name = t.label(l);
    final latest = summary.latest!;
    final number = formatMeasurementNumber(units.toDisplay(t.kind, latest.value), t.kind, units);
    final value = formatMeasurement(latest.value, t.kind, units);
    final change = formatMeasurementChange(summary.change, t.kind, units, l);
    final date = formatShortDateStart(latest.measuredAt, now, l);
    final readings = ref.watch(measurementsProvider(t.id)).value ?? const <BodyMeasurement>[];
    final trend = [
      for (final m in readings.length > recent ? readings.sublist(readings.length - recent) : readings) m.value,
    ];
    final semantics = change == null
        ? l.bodyRowSemantics(name, value, date)
        : l.bodyRowSemanticsChange(name, value, change, date);
    return SwPressable(
      onTap: () => context.push(Routes.bodyMeasurementPath(t.id)),
      semanticLabel: semantics,
      borderRadius: SwRadius.lgAll,
      pressedScale: 0.98,
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.fromLTRB(SwSpace.lg, SwSpace.md, SwSpace.md, SwSpace.md),
          decoration: BoxDecoration(color: c.surface, borderRadius: SwRadius.lgAll),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      name,
                      style: sw.text.caption.copyWith(color: c.muted),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: SwSpace.xs),
                  Text(date, style: sw.text.caption.copyWith(color: c.faint), maxLines: 1),
                ],
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text.rich(
                  TextSpan(
                    text: number,
                    style: sw.text.numberL,
                    children: [
                      TextSpan(text: ' ${units.symbol(t.kind)}', style: sw.text.label.copyWith(color: c.muted)),
                    ],
                  ),
                  maxLines: 1,
                ),
              ),
              const SizedBox(height: SwSpace.sm),
              if (trend.length > 1) SwSparkline(values: trend, height: 34) else const SizedBox(height: 34),
              const SizedBox(height: SwSpace.sm),
              SizedBox(
                height: 22,
                child: change == null
                    ? null
                    : Align(alignment: Alignment.centerLeft, child: SwDeltaBadge(text: change, trend: SwTrend.neutral)),
              ),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwSectionHeader(
          title: l.photoSectionTitle,
          actionLabel: list.isEmpty ? null : l.photoAll,
          onAction: () => context.push(Routes.bodyPhotos),
        ),
        SwGutter(
          child: switch (photos) {
            AsyncError() => SwErrorBlock(message: l.genericError),
            AsyncData() when list.isEmpty => SwCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(height: 140, child: _AddPhotoTile(onTap: () => addPhotoFlow(context, ref), large: true)),
                    const SizedBox(height: SwSpace.md),
                    Text(l.photoEmpty, style: sw.text.caption.copyWith(color: sw.colors.muted)),
                  ],
                ),
              ),
            AsyncData() => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _PhotoStrip(photos: list.take(5).toList(), onAdd: () => addPhotoFlow(context, ref)),
                  if (list.length >= 2) ...[
                    const SizedBox(height: SwSpace.md),
                    SwButton(
                      label: l.photoCompare,
                      icon: SwIcons.columns2,
                      variant: SwButtonVariant.secondary,
                      expand: true,
                      onPressed: () => context.push(Routes.bodyCompare),
                    ),
                  ],
                ],
              ),
            _ => Semantics(label: l.loadingLabel, child: const SwSkeleton(width: double.infinity, height: 120)),
          },
        ),
      ],
    );
  }
}

/// The newest photos, three to a row, after a tile that adds one.
class _PhotoStrip extends StatelessWidget {
  const _PhotoStrip({required this.photos, required this.onAdd});

  final List<ProgressPhoto> photos;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        const columns = 3;
        final w = (c.maxWidth - SwSpace.sm * (columns - 1)) / columns;
        return Wrap(
          spacing: SwSpace.sm,
          runSpacing: SwSpace.sm,
          children: [
            SizedBox(width: w, height: w * 4 / 3, child: _AddPhotoTile(onTap: onAdd)),
            for (final p in photos)
              SizedBox(
                width: w,
                height: w * 4 / 3,
                child: PhotoThumb(photo: p, aspectRatio: 3 / 4),
              ),
          ],
        );
      },
    );
  }
}

class _AddPhotoTile extends StatelessWidget {
  const _AddPhotoTile({required this.onTap, this.large = false});

  final VoidCallback onTap;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    return SwPressable(
      onTap: onTap,
      borderRadius: SwRadius.lgAll,
      pressedScale: 0.97,
      semanticLabel: l.photoAdd,
      child: Container(
        decoration: BoxDecoration(color: sw.colors.accentSoft, borderRadius: SwRadius.lgAll),
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SwIcon(SwIcons.camera, size: large ? 36 : 28, color: sw.colors.accent),
            const SizedBox(height: SwSpace.sm),
            ExcludeSemantics(
              child: Text(
                l.photoAdd,
                style: sw.text.label.copyWith(color: sw.colors.accent),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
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
      icon: today == null ? SwIcons.plus : SwIcons.pencil,
      variant: SwButtonVariant.secondary,
      size: SwButtonSize.compact,
      expand: true,
      onPressed: () => showCheckinSheet(context, day: days.last, existing: today),
    );
    final nights = [
      for (final d in days)
        if (byDay[d]?.sleep != null) d,
    ].length;
    final energies = [for (final d in days) byDay[d]?.energy ?? 0];
    final small = sw.text.caption.copyWith(color: sw.colors.muted);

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
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        SwIconBadge(icon: SwIcons.sleep, background: sw.colors.raised, color: sw.colors.muted),
                        const SizedBox(width: SwSpace.md),
                        Expanded(
                          child: Text(l.checkinRecentEmpty, style: sw.text.body.copyWith(color: sw.colors.muted)),
                        ),
                      ],
                    ),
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
                            icon: SwIcons.sleep,
                            label: l.checkinSleepAverage,
                            value: week.sleep == null ? l.bodyNoValue : formatSleep(week.sleep!),
                            empty: week.sleep == null,
                          ),
                        ),
                        const SizedBox(width: SwSpace.lg),
                        Expanded(
                          child: BodyFigure(
                            icon: SwIcons.energy,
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
                    Text(l.checkinSleepChartTitle, style: small),
                    const SizedBox(height: SwSpace.sm),
                    SwBarChart(
                      height: 112,
                      showYAxis: false,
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
                    const SizedBox(height: SwSpace.lg),
                    Text(l.checkinEnergy, style: small),
                    const SizedBox(height: SwSpace.sm),
                    Semantics(
                      label: l.progressV2EnergySemantics(
                        days.length,
                        [for (final e in energies) e == 0 ? l.bodyNoValue : '$e'].join(', '),
                      ),
                      child: SwWeekGrid(
                        counts: energies,
                        highlight: {for (var i = 0; i < days.length; i++) i},
                        rows: 5,
                      ),
                    ),
                    const SizedBox(height: SwSpace.lg),
                    checkIn,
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
