import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/providers.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/l10n/labels.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/exercise_providers.dart';
import '../domain/exercise.dart';
import '../domain/tracking_type.dart';
import 'exercise_picker_sheet.dart';
import 'exercise_row.dart';

/// Create a custom exercise, or edit one. For bundled exercises only the name (kept as the user's
/// rename), the user's own aliases and the rest default can change.
///
/// New exercises pop with their id, so the picker can add them to a workout straight away.
class ExerciseFormScreen extends ConsumerStatefulWidget {
  const ExerciseFormScreen({super.key, this.exerciseId, this.initialName});

  final String? exerciseId;
  final String? initialName;

  @override
  ConsumerState<ExerciseFormScreen> createState() => _ExerciseFormScreenState();
}

class _ExerciseFormScreenState extends ConsumerState<ExerciseFormScreen> {
  final _name = TextEditingController();
  final _aliases = TextEditingController();
  String? _categoryId;
  String? _equipmentKindId;
  TrackingType _tracking = TrackingType.weightReps;
  final Set<String> _primary = {};
  final Set<String> _secondary = {};
  Exercise? _variationOf;
  int? _rest;
  ExerciseDetail? _existing;
  bool _loading = false;
  bool _saving = false;
  bool _submitted = false;

  bool get _isEdit => widget.exerciseId != null;
  bool get _bundled => _existing?.exercise.source == ExerciseSource.bundled;

  @override
  void initState() {
    super.initState();
    _name.text = widget.initialName ?? '';
    if (_isEdit) {
      _loading = true;
      _load();
    }
  }

  Future<void> _load() async {
    final detail = await ref.read(exerciseRepositoryProvider).watchDetail(widget.exerciseId!).first;
    if (!mounted || detail == null) return;
    final e = detail.exercise;
    setState(() {
      _existing = detail;
      _name.text = e.displayName;
      _aliases.text = detail.userAliases.join(', ');
      _categoryId = e.categoryId;
      _equipmentKindId = e.equipmentKindId;
      _tracking = e.trackingType;
      _primary.addAll([for (final m in detail.muscles.entries) if (m.value == MuscleRole.primary) m.key]);
      _secondary.addAll([for (final m in detail.muscles.entries) if (m.value == MuscleRole.secondary) m.key]);
      _variationOf = detail.variationOf;
      _rest = e.defaultRestSeconds;
      _loading = false;
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _aliases.dispose();
    super.dispose();
  }

  String? _nameError(AppLocalizations l) => _submitted && _name.text.trim().isEmpty ? l.exerciseFormNameRequired : null;
  String? _categoryError(AppLocalizations l) => _submitted && _categoryId == null ? l.exerciseFormCategoryRequired : null;

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    setState(() => _submitted = true);
    if (_nameError(l) != null || _categoryError(l) != null) return;
    setState(() => _saving = true);
    final draft = ExerciseDraft(
      name: _name.text.trim(),
      categoryId: _categoryId!,
      equipmentKindId: _equipmentKindId,
      trackingType: _tracking,
      primaryMuscleIds: _primary.toList(),
      secondaryMuscleIds: _secondary.difference(_primary).toList(),
      aliases: _aliases.text.split(',').map((a) => a.trim()).where((a) => a.isNotEmpty).toList(),
      variationOfId: _variationOf?.id,
      defaultRestSeconds: _rest,
    );
    final repo = ref.read(exerciseRepositoryProvider);
    try {
      if (_isEdit) {
        await repo.update(widget.exerciseId!, draft);
        if (mounted) context.pop(widget.exerciseId);
      } else {
        final id = await repo.createCustom(draft);
        if (mounted) context.pop(id);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        SwToast.show(context, message: l.genericError, tone: SwToastTone.negative);
      }
    }
  }

  Future<void> _pickVariation() async {
    final result = await showExercisePicker(
      context,
      title: AppLocalizations.of(context).exerciseVariationOf,
      exclude: {?widget.exerciseId},
    );
    if (result is PickedExercise) {
      final e = await ref.read(exerciseRepositoryProvider).getExercise(result.exerciseId);
      if (mounted) setState(() => _variationOf = e);
    }
  }

  Future<void> _pickRest() async {
    final l = AppLocalizations.of(context);
    final v = await showSwNumberPad(
      context: context,
      title: l.exerciseFormRestPad,
      initial: _rest?.toDouble(),
      unit: l.unitSeconds,
      step: 15,
      allowDecimal: false,
      max: 3600,
      labels: numberPadLabels(l),
    );
    if (v != null) setState(() => _rest = v.round() <= 0 ? null : v.round());
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final taxonomy = ref.watch(exerciseTaxonomyProvider).value;
    final locked = _bundled; // dataset-owned fields

    Widget label(String text, {String? error}) => Padding(
          padding: const EdgeInsets.only(top: SwSpace.xl, bottom: SwSpace.xs),
          child: Text(text, style: sw.text.label.copyWith(color: error != null ? sw.colors.negative : sw.colors.muted)),
        );
    Widget errorText(String? error) => error == null
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: SwSpace.xs),
            child: Text(error, style: sw.text.caption.copyWith(color: sw.colors.negative)),
          );

    return Scaffold(
      body: SwScrollPage(
        title: _isEdit ? l.exerciseFormEditTitle : l.exerciseFormNewTitle,
        leading: SwIconButton(icon: LucideIcons.x, semanticLabel: l.actionCancel, onPressed: () => context.pop()),
        slivers: [
          if (_loading || taxonomy == null)
            const SliverToBoxAdapter(child: SwGutter(top: SwSpace.lg, child: SwSkeleton(width: double.infinity, height: 48)))
          else
            SliverToBoxAdapter(
              child: SwGutter(
                top: SwSpace.md,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (locked)
                      Padding(
                        padding: const EdgeInsets.only(bottom: SwSpace.md),
                        child: SwCard(
                          color: sw.colors.raised,
                          child: Text(l.exerciseFormBundledNote, style: sw.text.body.copyWith(color: sw.colors.muted)),
                        ),
                      ),
                    SwTextField(
                      label: l.exerciseFormName,
                      controller: _name,
                      error: _nameError(l),
                      autofocus: !_isEdit && (widget.initialName?.isEmpty ?? true),
                      onChanged: (_) => _submitted ? setState(() {}) : null,
                    ),
                    label(l.exerciseFormCategory, error: _categoryError(l)),
                    _ChipWrap(
                      enabled: !locked,
                      items: [for (final c in taxonomy.categories) (c.id, c.name)],
                      isSelected: (id) => _categoryId == id,
                      onTap: (id, on) => setState(() => _categoryId = on ? id : _categoryId),
                    ),
                    errorText(_categoryError(l)),
                    label(l.exerciseFormEquipment),
                    _ChipWrap(
                      enabled: !locked,
                      items: [for (final k in taxonomy.equipmentKinds) (k.id, k.name)],
                      isSelected: (id) => _equipmentKindId == id,
                      onTap: (id, on) => setState(() => _equipmentKindId = on ? id : null),
                    ),
                    if (!locked)
                      Padding(
                        padding: const EdgeInsets.only(top: SwSpace.xs),
                        child: Text(l.exerciseFormEquipmentHelper, style: sw.text.caption.copyWith(color: sw.colors.faint)),
                      ),
                    label(l.exerciseFormTracking),
                    _ChipWrap(
                      enabled: !locked,
                      items: [for (final t in TrackingType.values) (t.dbValue, t.label(l))],
                      isSelected: (id) => _tracking.dbValue == id,
                      onTap: (id, on) => setState(() => _tracking = TrackingType.fromDb(id)),
                    ),
                    label(l.exerciseMusclesPrimary),
                    _ChipWrap(
                      enabled: !locked,
                      items: [for (final m in taxonomy.muscles) (m.id, m.name)],
                      isSelected: _primary.contains,
                      onTap: (id, on) => setState(() {
                        if (on) {
                          _primary.add(id);
                          _secondary.remove(id);
                        } else {
                          _primary.remove(id);
                        }
                      }),
                    ),
                    label(l.exerciseMusclesSecondary),
                    _ChipWrap(
                      enabled: !locked,
                      items: [
                        for (final m in taxonomy.muscles)
                          if (!_primary.contains(m.id)) (m.id, m.name),
                      ],
                      isSelected: _secondary.contains,
                      onTap: (id, on) => setState(() => on ? _secondary.add(id) : _secondary.remove(id)),
                    ),
                    const SizedBox(height: SwSpace.xl),
                    SwTextField(
                      label: l.exerciseFormAliases,
                      controller: _aliases,
                      helper: l.exerciseFormAliasesHelper,
                    ),
                    if (locked && _existing != null)
                      Builder(builder: (context) {
                        final shipped = _existing!.aliases.where((a) => !_existing!.userAliases.contains(a)).toList();
                        if (shipped.isEmpty) return const SizedBox.shrink();
                        return Padding(
                          padding: const EdgeInsets.only(top: SwSpace.xs),
                          child: Text(
                            l.exerciseFormDatasetAliases(shipped.join(', ')),
                            style: sw.text.caption.copyWith(color: sw.colors.faint),
                          ),
                        );
                      }),
                    label(l.exerciseVariationOf),
                    SwCard(
                      padding: EdgeInsets.zero,
                      color: sw.colors.raised,
                      child: SwListRow(
                        title: _variationOf?.displayName ?? l.exerciseFormVariationNone,
                        onTap: locked ? null : _pickVariation,
                        trailing: !locked && _variationOf != null
                            ? SwIconButton(
                                icon: LucideIcons.x,
                                semanticLabel: l.libraryClearValue,
                                onPressed: () => setState(() => _variationOf = null),
                              )
                            : null,
                      ),
                    ),
                    label(l.exerciseRest),
                    SwCard(
                      padding: EdgeInsets.zero,
                      color: sw.colors.raised,
                      child: SwListRow(
                        title: _rest == null ? l.exerciseRestDefault : l.exerciseRestValue(_rest!),
                        onTap: _pickRest,
                        trailing: _rest != null
                            ? SwIconButton(
                                icon: LucideIcons.x,
                                semanticLabel: l.libraryClearValue,
                                onPressed: () => setState(() => _rest = null),
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: SwSpace.x3),
                    SwButton(label: l.actionSave, expand: true, loading: _saving, onPressed: _save),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A wrap of single- or multi-select chips. Disabled chips still show the current choice.
class _ChipWrap extends StatelessWidget {
  const _ChipWrap({required this.items, required this.isSelected, required this.onTap, this.enabled = true});

  final List<(String, String)> items;
  final bool Function(String id) isSelected;
  final void Function(String id, bool on) onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: SwSpace.sm,
        children: [
          for (final (id, name) in items)
            if (enabled || isSelected(id))
              SwChip(
                label: name,
                selected: isSelected(id),
                onChanged: enabled ? (on) => onTap(id, on) : null,
              ),
        ],
      );
}
