import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/providers.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/l10n/labels.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../workout/presentation/workout_format.dart';
import '../../workout/presentation/workout_sheets.dart';
import '../application/body_providers.dart';
import '../domain/body.dart';
import 'body_format.dart';
import 'measurement_sheet.dart';

enum _ReadingAction { edit, delete }

/// One measurement type over time: the latest value, a line of every reading in the user's
/// units, and the readings newest first to edit or delete.
class MeasurementScreen extends ConsumerWidget {
  const MeasurementScreen({super.key, required this.typeId});

  final String typeId;

  Future<void> _readingMenu(BuildContext context, WidgetRef ref, BodyMeasurement m, String title) async {
    final l = AppLocalizations.of(context);
    if (m.isImported) return _importedInfo(context, m, title);
    final action = await showActionSheet<_ReadingAction>(
      context,
      title: title,
      actions: [
        (value: _ReadingAction.edit, label: l.actionEdit, icon: LucideIcons.pencil, destructive: false),
        (value: _ReadingAction.delete, label: l.actionDelete, icon: LucideIcons.trash2, destructive: true),
      ],
    );
    if (action == null || !context.mounted) return;
    switch (action) {
      case _ReadingAction.edit:
        await showMeasurementSheet(context, editing: m);
      case _ReadingAction.delete:
        final repo = ref.read(bodyRepositoryProvider);
        final deleted = await repo.deleteMeasurement(m.id);
        if (!context.mounted) return;
        SwToast.show(
          context,
          message: l.bodyReadingDeleted,
          actionLabel: l.actionUndo,
          onAction: () => unawaited(repo.restoreMeasurement(deleted)),
        );
    }
  }

  /// Imported readings are read-only (D20): the sheet says where to change them instead.
  Future<void> _importedInfo(BuildContext context, BodyMeasurement m, String title) {
    final l = AppLocalizations.of(context);
    final origin = m.externalOrigin;
    return showSwSheet<void>(
      context: context,
      title: title,
      builder: (sheet) {
        final sw = sheet.sw;
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            SwSpace.gutter,
            0,
            SwSpace.gutter,
            SwSpace.lg + MediaQuery.paddingOf(sheet).bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.healthImportedLabel, style: sw.text.subheading),
              const SizedBox(height: SwSpace.xs),
              Text(l.healthImportedMessage, style: sw.text.body.copyWith(color: sw.colors.muted)),
              if (origin != null) ...[
                const SizedBox(height: SwSpace.sm),
                Text(l.healthImportedOrigin(origin), style: sw.text.caption.copyWith(color: sw.colors.faint)),
              ],
              const SizedBox(height: SwSpace.lg),
              SwButton(
                label: l.actionClose,
                variant: SwButtonVariant.secondary,
                onPressed: () => Navigator.of(sheet).pop(),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final types = ref.watch(measurementTypesProvider(true));
    final readings = ref.watch(measurementsProvider(typeId));
    final units = ref.watch(measurementUnitsProvider);
    final now = ref.watch(clockProvider).now();
    final type = types.value?.where((t) => t.id == typeId).firstOrNull;

    final slivers = <Widget>[];
    if (types.hasValue && type == null) {
      slivers.add(SliverToBoxAdapter(
        child: SwGutter(top: SwSpace.lg, child: SwCard(child: Text(l.bodyTypeMissing, style: sw.text.body))),
      ));
    } else if (type != null && readings.hasValue) {
      slivers.addAll(_body(context, ref, type, readings.value!, units, now));
    } else if (types.hasError || readings.hasError) {
      slivers.add(SliverToBoxAdapter(child: SwGutter(top: SwSpace.lg, child: SwErrorBlock(message: l.genericError))));
    } else {
      slivers.add(SliverToBoxAdapter(
        child: SwGutter(
          top: SwSpace.lg,
          child: Semantics(label: l.loadingLabel, child: const SwSkeleton(width: double.infinity, height: 240)),
        ),
      ));
    }

    return Scaffold(
      backgroundColor: sw.colors.ground,
      body: SwScrollPage(
        title: type?.label(l) ?? '',
        subtitle: l.bodyMeasurementsTitle,
        leading: SwIconButton(icon: LucideIcons.arrowLeft, semanticLabel: l.actionBack, onPressed: () => context.pop()),
        actions: [
          if (type != null)
            SwIconButton(
              icon: LucideIcons.plus,
              semanticLabel: l.bodyLogType(type.label(l)),
              onPressed: () => showMeasurementSheet(context, typeId: type.id),
            ),
          const SizedBox(width: SwSpace.xs),
        ],
        slivers: slivers,
      ),
    );
  }

  List<Widget> _body(
    BuildContext context,
    WidgetRef ref,
    MeasurementType type,
    List<BodyMeasurement> readings,
    MeasurementUnits units,
    DateTime now,
  ) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final name = type.label(l);
    String format(double canonical) => formatMeasurement(canonical, type.kind, units);

    if (readings.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: SwGutter(
            top: SwSpace.lg,
            child: SwCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.bodyMeasurementEmpty, style: sw.text.body.copyWith(color: sw.colors.muted)),
                  const SizedBox(height: SwSpace.md),
                  SwButton(
                    label: l.bodyLog,
                    variant: SwButtonVariant.secondary,
                    size: SwButtonSize.compact,
                    onPressed: () => showMeasurementSheet(context, typeId: type.id),
                  ),
                ],
              ),
            ),
          ),
        ),
      ];
    }

    final latest = readings.last;
    final first = readings.first;
    final change = readings.length < 2 ? null : latest.value - readings[readings.length - 2].value;
    final changeText = formatMeasurementChange(change, type.kind, units, l);
    final newestFirst = readings.reversed.toList();

    return [
      SliverToBoxAdapter(
        child: SwGutter(
          top: SwSpace.sm,
          child: SwCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  container: true,
                  label: '${l.progressLatest(formatShortDate(latest.measuredAt, now, l))}: ${format(latest.value)}'
                      '${changeText == null ? '' : ', $changeText'}',
                  child: ExcludeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l.progressLatest(formatShortDate(latest.measuredAt, now, l)),
                            style: sw.text.caption.copyWith(color: sw.colors.muted)),
                        Text(format(latest.value), style: sw.text.numberXL),
                        if (changeText != null)
                          Text(l.bodyChangeSincePrevious(changeText), style: sw.text.numberS.copyWith(color: sw.colors.muted)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: SwSpace.lg),
                SwLineChart(
                  series: [
                    SwChartSeries(
                      label: name,
                      points: [for (final m in readings) SwChartPoint(m.measuredAt, units.toDisplay(type.kind, m.value))],
                    ),
                  ],
                  formatX: (d) => formatShortDate(d, now, l),
                  formatY: (v) => '${formatMeasurementNumber(v, type.kind, units)} ${units.symbol(type.kind)}',
                  detail: (_, i) => readings[i].note,
                  semanticLabel: l.bodyChartSemantics(
                    name,
                    readings.length,
                    formatShortDate(first.measuredAt, now, l),
                    formatShortDate(latest.measuredAt, now, l),
                    format(latest.value),
                  ),
                ),
                if (readings.length == 1) ...[
                  const SizedBox(height: SwSpace.sm),
                  Text(l.bodyMeasurementOnePoint, style: sw.text.caption.copyWith(color: sw.colors.muted)),
                ],
              ],
            ),
          ),
        ),
      ),
      SliverToBoxAdapter(child: SwSectionHeader(title: l.bodyReadingsTitle)),
      SliverToBoxAdapter(
        child: SwGutter(
          child: SwCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < newestFirst.length; i++) ...[
                  if (i > 0) const SwDivider(),
                  _ReadingRow(
                    reading: newestFirst[i],
                    value: format(newestFirst[i].value),
                    date: formatDay(newestFirst[i].measuredAt, now, l),
                    onTap: () => _readingMenu(
                      context,
                      ref,
                      newestFirst[i],
                      '${formatDay(newestFirst[i].measuredAt, now, l)} · ${format(newestFirst[i].value)}',
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ];
  }
}

class _ReadingRow extends StatelessWidget {
  const _ReadingRow({required this.reading, required this.value, required this.date, required this.onTap});

  final BodyMeasurement reading;
  final String value;
  final String date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final note = reading.note;
    final imported = reading.isImported;
    return SwPressable(
      onTap: onTap,
      pressedScale: 0.99,
      semanticLabel: [date, value, ?note, imported ? l.healthImportedSemantics : l.bodyReadingOptions].join(', '),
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
                    Text(date, style: sw.text.subheading),
                    if (imported) ...[
                      const SizedBox(height: SwSpace.xxs),
                      Text(l.healthImportedLabel, style: sw.text.caption.copyWith(color: sw.colors.muted)),
                    ],
                    if (note != null) ...[
                      const SizedBox(height: SwSpace.xxs),
                      Text(note, style: sw.text.caption.copyWith(color: sw.colors.muted), maxLines: 2, overflow: TextOverflow.ellipsis),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: SwSpace.md),
              Text(value, style: sw.text.numberM),
            ],
          ),
        ),
      ),
    );
  }
}
