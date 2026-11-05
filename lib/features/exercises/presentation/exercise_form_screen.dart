import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../core/design_system/components/library_body_picker.dart';
import '../../../core/design_system/components/library_tiles.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/l10n/labels.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/exercise_providers.dart';
import '../domain/exercise.dart';
import '../domain/tracking_type.dart';
import 'exercise_filters.dart';
import 'exercise_picker_sheet.dart';
import 'exercise_row.dart';
import 'exercise_thumb.dart';

enum _MuscleRoleMode { primary, secondary }

/// Create a custom exercise, or edit one. Everything but the name is chosen by tapping: muscles
/// on the figure, equipment and what you log from icon grids, the category from chips. For
/// bundled exercises only the name (kept as the user's rename), the user's own aliases and the
/// rest default can change.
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
  _MuscleRoleMode _mode = _MuscleRoleMode.primary;
  Exercise? _variationOf;
  int? _rest;
  ExerciseDetail? _existing;
  bool _loading = false;
  bool _saving = false;
  bool _submitted = false;
  bool _more = false;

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
      _more = detail.userAliases.isNotEmpty || detail.variationOf != null || e.defaultRestSeconds != null || _bundled;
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

  /// In "main" mode a tap toggles a main muscle; in "also works" mode, a secondary one. A muscle
  /// is never both.
  void _toggleMuscle(String id) => setState(() {
        final (mine, other) = _mode == _MuscleRoleMode.primary ? (_primary, _secondary) : (_secondary, _primary);
        if (!mine.remove(id)) {
          mine.add(id);
          other.remove(id);
        }
      });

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
    final c = sw.colors;
    final taxonomy = ref.watch(exerciseTaxonomyProvider).value;
    final locked = _bundled; // dataset-owned fields
    final bottom = MediaQuery.paddingOf(context).bottom;

    Widget label(String text, {String? error, Widget? trailing}) => Padding(
          padding: const EdgeInsets.only(top: SwSpace.xxl, bottom: SwSpace.sm),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  text,
                  style: sw.text.heading.copyWith(fontSize: 18, color: error != null ? c.negative : c.ink),
                ),
              ),
              ?trailing,
            ],
          ),
        );
    Widget errorText(String? error) => error == null
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: SwSpace.xs),
            child: Semantics(liveRegion: true, child: Text(error, style: sw.text.caption.copyWith(color: c.negative))),
          );
    Widget dim(bool on, Widget child) => locked && !on ? Opacity(opacity: 0.35, child: child) : child;

    String names(Set<String> ids) => [
          for (final (i, m) in [...?taxonomy?.muscles.where((m) => ids.contains(m.id))].indexed)
            i == 0 ? m.name : m.name.toLowerCase(),
        ].join(', ');
    final primaryNames = names(_primary);
    final secondaryNames = names(_secondary);

    return Scaffold(
      backgroundColor: c.ground,
      body: Stack(
        children: [
          SwScrollPage(
            title: _isEdit ? l.exerciseFormEditTitle : l.exerciseFormNewTitle,
            leading: SwIconButton(icon: SwIcons.x, semanticLabel: l.actionCancel, onPressed: () => context.pop()),
            bottomPadding: SwSize.button + SwSpace.x4 + bottom,
            slivers: [
              if (_loading || taxonomy == null)
                const SliverToBoxAdapter(
                  child: SwGutter(top: SwSpace.lg, child: SwSkeleton(width: double.infinity, height: 48)),
                )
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
                              color: c.raised,
                              child: Text(l.exerciseFormBundledNote, style: sw.text.body.copyWith(color: c.muted)),
                            ),
                          ),
                        SwTextField(
                          label: l.exerciseFormName,
                          controller: _name,
                          error: _nameError(l),
                          autofocus: !_isEdit && (widget.initialName?.isEmpty ?? true),
                          textCapitalization: TextCapitalization.sentences,
                          onChanged: (_) => _submitted ? setState(() {}) : null,
                        ),

                        // Muscles
                        label(l.libraryFilterMuscles),
                        if (!locked)
                          SwSegmented<_MuscleRoleMode>(
                            segments: [
                              (_MuscleRoleMode.primary, l.exerciseMusclesPrimary),
                              (_MuscleRoleMode.secondary, l.exerciseMusclesSecondary),
                            ],
                            value: _mode,
                            onChanged: (m) => setState(() => _mode = m),
                          ),
                        const SizedBox(height: SwSpace.sm),
                        Container(
                          height: 300,
                          padding: const EdgeInsets.symmetric(vertical: SwSpace.md),
                          decoration: BoxDecoration(color: c.surface, borderRadius: SwRadius.lgAll),
                          child: SwBodyPicker(
                            muscles: [for (final m in taxonomy.muscles) m.id],
                            labelOf: (id) => taxonomy.muscle(id)?.name ?? id,
                            primary: _primary,
                            secondary: _secondary,
                            enabled: !locked,
                            onToggle: _toggleMuscle,
                          ),
                        ),
                        const SizedBox(height: SwSpace.sm),
                        if (primaryNames.isEmpty && secondaryNames.isEmpty)
                          Text(
                            locked ? l.libraryV2NoMuscles : l.libraryV2FormMusclesHint,
                            textAlign: TextAlign.center,
                            style: sw.text.caption.copyWith(color: c.faint),
                          )
                        else
                          Center(child: MuscleLegend(primary: primaryNames, secondary: secondaryNames)),

                        // Equipment
                        label(l.exerciseFormEquipment),
                        SwTileGrid(
                          columns: 3,
                          children: [
                            for (final k in byCommonness(taxonomy.equipmentKinds))
                              dim(
                                _equipmentKindId == k.id,
                                SwIconTile(
                                  icon: SwIcons.forEquipmentKind(k.id),
                                  label: k.name,
                                  selected: _equipmentKindId == k.id,
                                  onTap: locked
                                      ? null
                                      : () => setState(() => _equipmentKindId = _equipmentKindId == k.id ? null : k.id),
                                ),
                              ),
                          ],
                        ),

                        // Category
                        label(l.exerciseFormCategory, error: _categoryError(l)),
                        Wrap(
                          spacing: SwSpace.sm,
                          children: [
                            for (final cat in taxonomy.categories)
                              dim(
                                _categoryId == cat.id,
                                SwVisualChip(
                                  label: cat.name,
                                  selected: _categoryId == cat.id,
                                  leading: categoryMuscles[cat.id] == null
                                      ? null
                                      : SwBodyMap(primary: categoryMuscles[cat.id]!, focus: true),
                                  onChanged: locked ? null : (_) => setState(() => _categoryId = cat.id),
                                ),
                              ),
                          ],
                        ),
                        errorText(_categoryError(l)),

                        // Tracking
                        label(l.exerciseFormTracking),
                        SwTileGrid(
                          columns: 2,
                          children: [
                            for (final t in TrackingType.values)
                              dim(
                                _tracking == t,
                                _TrackingTile(
                                  icon: _trackingIcon(t),
                                  label: t.label(l),
                                  selected: _tracking == t,
                                  onTap: locked ? null : () => setState(() => _tracking = t),
                                ),
                              ),
                          ],
                        ),

                        // Names, variation, rest: rarely needed, folded away.
                        const SizedBox(height: SwSpace.xl),
                        SwPressable(
                          onTap: () => setState(() => _more = !_more),
                          borderRadius: SwRadius.mdAll,
                          semanticLabel: l.libraryV2MoreDetails,
                          selected: _more,
                          child: SizedBox(
                            height: SwSize.touch,
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(l.libraryV2MoreDetails, style: sw.text.heading.copyWith(fontSize: 18)),
                                ),
                                AnimatedRotation(
                                  turns: _more ? 0.5 : 0,
                                  duration: SwMotion.duration(context, SwMotion.base),
                                  child: SwIcon(SwIcons.chevronDown, size: SwSize.icon, color: c.muted),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (_more) ...[
                          const SizedBox(height: SwSpace.sm),
                          SwTextField(
                            label: l.exerciseFormAliases,
                            controller: _aliases,
                            helper: l.exerciseFormAliasesHelper,
                          ),
                          if (locked && _existing != null)
                            Builder(builder: (context) {
                              final mine = _existing!.userAliases;
                              final shipped = _existing!.aliases.where((a) => !mine.contains(a)).toList();
                              if (shipped.isEmpty) return const SizedBox.shrink();
                              return Padding(
                                padding: const EdgeInsets.only(top: SwSpace.xs),
                                child: Text(
                                  l.exerciseFormDatasetAliases(shipped.join(', ')),
                                  style: sw.text.caption.copyWith(color: c.faint),
                                ),
                              );
                            }),
                          const SizedBox(height: SwSpace.lg),
                          _ValueRow(
                            icon: SwIcons.link,
                            label: l.exerciseVariationOf,
                            value: _variationOf?.displayName ?? l.exerciseFormVariationNone,
                            onTap: locked ? null : _pickVariation,
                            onClear: !locked && _variationOf != null ? () => setState(() => _variationOf = null) : null,
                          ),
                          const SizedBox(height: SwSpace.sm),
                          _ValueRow(
                            icon: SwIcons.restTimer,
                            label: l.exerciseRest,
                            value: _rest == null ? l.exerciseRestDefault : l.exerciseRestValue(_rest!),
                            numeric: _rest != null,
                            onTap: _pickRest,
                            onClear: _rest != null ? () => setState(() => _rest = null) : null,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
            ],
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [c.ground.withValues(alpha: 0), c.ground, c.ground],
                  stops: const [0, 0.3, 1],
                ),
              ),
              child: Padding(
                padding: EdgeInsets.fromLTRB(SwSpace.gutter, SwSpace.xl, SwSpace.gutter, SwSpace.md + bottom),
                child: SwButton(
                  label: l.actionSave,
                  icon: SwIcons.check,
                  variant: SwButtonVariant.accent,
                  expand: true,
                  loading: _saving,
                  onPressed: _loading ? null : _save,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

SwIconData _trackingIcon(TrackingType t) => switch (t) {
      TrackingType.weightReps => SwIcons.dumbbell,
      TrackingType.bodyweightReps => SwIcons.bodyweight,
      TrackingType.weightedBodyweight => SwIcons.plate,
      TrackingType.assistedBodyweight => SwIcons.bands,
      TrackingType.repsOnly => SwIcons.refreshCw,
      TrackingType.duration => SwIcons.timer,
      TrackingType.weightDuration => SwIcons.kettlebell,
      TrackingType.distanceDuration => SwIcons.steps,
    };

/// One of the "what you log" choices: icon and name side by side.
class _TrackingTile extends StatelessWidget {
  const _TrackingTile({required this.icon, required this.label, required this.selected, required this.onTap});

  final SwIconData icon;
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final c = sw.colors;
    return SwPressable(
      onTap: onTap,
      haptic: SwHaptic.selection,
      borderRadius: SwRadius.mdAll,
      selected: selected,
      semanticLabel: label,
      pressedScale: 0.96,
      child: AnimatedContainer(
        duration: SwMotion.duration(context, SwMotion.fast),
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: SwSpace.md),
        decoration: BoxDecoration(
          color: selected ? c.accentSoft : c.raised,
          borderRadius: SwRadius.mdAll,
          border: Border.all(color: selected ? c.accent : const Color(0x00000000), width: 1.5),
        ),
        child: Row(
          children: [
            SwIcon(icon, size: SwSize.icon, color: selected ? c.accent : c.ink),
            const SizedBox(width: SwSpace.sm + 2),
            Expanded(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: sw.text.label.copyWith(fontSize: 13, color: selected ? c.accent : c.ink),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A tappable setting with its value: icon, label over value, clear button when set.
class _ValueRow extends StatelessWidget {
  const _ValueRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
    this.onClear,
    this.numeric = false,
  });

  final SwIconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;
  final VoidCallback? onClear;
  final bool numeric;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final c = sw.colors;
    return SwPressable(
      onTap: onTap,
      borderRadius: SwRadius.mdAll,
      child: Container(
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.only(left: SwSpace.md),
        decoration: BoxDecoration(color: c.raised, borderRadius: SwRadius.mdAll),
        child: Row(
          children: [
            SwIcon(icon, size: SwSize.icon, color: c.muted),
            const SizedBox(width: SwSpace.md),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: sw.text.caption.copyWith(color: c.muted)),
                  Text(value, style: numeric ? sw.text.numberM : sw.text.bodyStrong),
                ],
              ),
            ),
            if (onClear != null)
              SwIconButton(icon: SwIcons.x, semanticLabel: l.libraryClearValue, onPressed: onClear)
            else
              const SizedBox(width: SwSpace.md),
          ],
        ),
      ),
    );
  }
}
