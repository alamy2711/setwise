import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/l10n/labels.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../workout/presentation/workout_format.dart';
import '../application/body_providers.dart';
import '../domain/body.dart';
import 'body_format.dart';

SwNumberPadLabels swPadLabels(AppLocalizations l) => SwNumberPadLabels(
      done: l.actionDone,
      backspace: l.actionBackspace,
      decrease: l.actionDecrease,
      increase: l.actionIncrease,
    );

/// Logs a reading, or edits [editing]. [typeId] preselects the type when opened from one.
Future<void> showMeasurementSheet(BuildContext context, {String? typeId, BodyMeasurement? editing}) {
  final l = AppLocalizations.of(context);
  return showSwSheet<void>(
    context: context,
    title: editing == null ? l.bodyLogTitle : l.bodyEditReadingTitle,
    builder: (_) => _MeasurementSheet(typeId: editing?.typeId ?? typeId, editing: editing),
  );
}

class _MeasurementSheet extends ConsumerStatefulWidget {
  const _MeasurementSheet({this.typeId, this.editing});

  final String? typeId;
  final BodyMeasurement? editing;

  @override
  ConsumerState<_MeasurementSheet> createState() => _MeasurementSheetState();
}

class _MeasurementSheetState extends ConsumerState<_MeasurementSheet> {
  String? _typeId;

  /// In display units.
  double? _value;
  bool _valueChanged = false;
  late DateTime _at;
  late final TextEditingController _note;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _typeId = widget.typeId;
    final e = widget.editing;
    _at = e?.measuredAt ?? ref.read(clockProvider).now();
    _note = TextEditingController(text: e?.note ?? '');
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _editValue(MeasurementType type, MeasurementUnits units, AppLocalizations l) async {
    final v = await showSwNumberPad(
      context: context,
      title: type.label(l),
      initial: _value,
      unit: units.symbol(type.kind),
      step: units.step(type.kind),
      max: measurementMax(type.kind, units),
      labels: swPadLabels(l),
    );
    if (v == null || !mounted) return;
    setState(() {
      _value = v;
      _valueChanged = true;
    });
  }

  Future<void> _editDate() async {
    final now = ref.read(clockProvider).now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _at.isAfter(now) ? now : _at,
      firstDate: DateTime(2000),
      lastDate: now,
    );
    if (picked == null || !mounted) return;
    final today = DateUtils.isSameDay(picked, now);
    setState(() => _at = today ? now : DateTime(picked.year, picked.month, picked.day, _at.hour, _at.minute));
  }

  Future<void> _save(MeasurementType type, MeasurementUnits units) async {
    final repo = ref.read(bodyRepositoryProvider);
    final value = _value;
    if (value == null || value <= 0) return;
    setState(() => _saving = true);
    final e = widget.editing;
    if (e == null) {
      await repo.addMeasurement(type.id, value: units.toCanonical(type.kind, value), at: _at, note: _note.text);
    } else {
      await repo.updateMeasurement(
        e.id,
        // An untouched value is not written back, so 180 lb stays 81.6466 kg exactly.
        value: _valueChanged ? units.toCanonical(type.kind, value) : null,
        at: _at == e.measuredAt ? null : _at,
        note: _note.text,
      );
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final units = ref.watch(measurementUnitsProvider);
    final now = ref.watch(clockProvider).now();
    final all = ref.watch(measurementTypesProvider(true)).value ?? const <MeasurementType>[];
    final types = [
      for (final t in all)
        if (!t.archived || t.id == _typeId) t
    ];
    final type = types.where((t) => t.id == _typeId).firstOrNull ?? types.firstOrNull;
    if (type == null) return const SizedBox(height: 240);
    final e = widget.editing;
    if (e != null && _value == null && !_valueChanged) {
      _value = double.parse(units.toDisplay(type.kind, e.value).toStringAsFixed(measurementDecimals(type.kind, units)));
    }

    return ListView(
      shrinkWrap: true,
      padding: EdgeInsets.fromLTRB(0, 0, 0, SwSpace.lg + MediaQuery.paddingOf(context).bottom),
      children: [
        if (e == null) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: SwSpace.gutter),
            child: Text(l.bodyFieldType, style: sw.text.caption.copyWith(color: sw.colors.muted)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: SwSpace.gutter),
            child: Wrap(
              spacing: SwSpace.sm,
              children: [
                for (final t in types)
                  SwChip(
                    label: t.label(l),
                    selected: t.id == type.id,
                    onChanged: (_) => setState(() => _typeId = t.id),
                  ),
              ],
            ),
          ),
          const SizedBox(height: SwSpace.sm),
        ],
        SwListRow(
          title: l.bodyFieldValue,
          trailing: Semantics(
            label: _value == null ? l.bodyNoValueLabel : null,
            child: Text(
              _value == null
                  ? l.bodyNoValue
                  : '${formatMeasurementNumber(_value!, type.kind, units)} ${units.symbol(type.kind)}',
              style: sw.text.numberM.copyWith(color: _value == null ? sw.colors.faint : sw.colors.ink),
            ),
          ),
          onTap: () => _editValue(type, units, l),
        ),
        const SwDivider(),
        SwListRow(
          title: l.bodyFieldDate,
          trailing: Text(formatDay(_at, now, l), style: sw.text.label),
          onTap: _editDate,
        ),
        const SwDivider(),
        Padding(
          padding: const EdgeInsets.fromLTRB(SwSpace.gutter, SwSpace.md, SwSpace.gutter, 0),
          child: SwTextField(label: l.bodyFieldNote, hint: l.bodyNoteHint, controller: _note, maxLines: 2),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(SwSpace.gutter, SwSpace.lg, SwSpace.gutter, 0),
          child: SwButton(
            label: l.actionSave,
            expand: true,
            loading: _saving,
            onPressed: _value == null || _saving ? null : () => _save(type, units),
          ),
        ),
      ],
    );
  }
}
