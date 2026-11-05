import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design_system/components/library_tiles.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/l10n/labels.dart';
import '../../../core/units/load.dart';
import '../../../core/units/number_format.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../exercises/application/exercise_providers.dart';
import '../../exercises/presentation/exercise_filters.dart';
import '../../exercises/presentation/exercise_row.dart';
import '../../notes/domain/note.dart';
import '../../notes/presentation/note_widgets.dart';
import '../application/equipment_providers.dart';
import '../domain/equipment.dart';

/// Load unit choice on the form. `defaultUnit` stores NULL: the app's default unit applies.
enum _UnitChoice { defaultUnit, kg, lb, level }

/// A machine or implement: create it, or view and edit it with the exercises it is linked to.
///
/// New equipment pops with its id. When opened from an exercise ([linkExerciseId]), the new machine
/// is linked to that exercise with the setup note typed here.
class EquipmentScreen extends ConsumerStatefulWidget {
  const EquipmentScreen({super.key, this.equipmentId, this.linkExerciseId});

  final String? equipmentId;
  final String? linkExerciseId;

  @override
  ConsumerState<EquipmentScreen> createState() => _EquipmentScreenState();
}

class _EquipmentScreenState extends ConsumerState<EquipmentScreen> {
  final _name = TextEditingController();
  final _brand = TextEditingController();
  final _model = TextEditingController();
  final _notes = TextEditingController();
  final _setupNote = TextEditingController();
  String? _kindId;
  String? _gymId;
  _UnitChoice _unit = _UnitChoice.defaultUnit;
  double? _baseLoad;
  double? _increment;
  EquipmentItem? _existing;
  bool _loading = false;
  bool _missing = false;
  bool _saving = false;
  bool _submitted = false;
  bool _more = false;

  bool get _isEdit => widget.equipmentId != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      _loading = true;
      _load();
    } else if (widget.linkExerciseId != null) {
      _prefillFromExercise();
    }
  }

  Future<void> _load() async {
    final e = await ref.read(equipmentRepositoryProvider).getEquipment(widget.equipmentId!);
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (e == null) {
        _missing = true;
        return;
      }
      _existing = e;
      _name.text = e.name;
      _brand.text = e.brand ?? '';
      _model.text = e.model ?? '';
      _notes.text = e.notes ?? '';
      _kindId = e.equipmentKindId;
      _gymId = e.gymId;
      _unit = switch (e.loadUnit) {
        null => _UnitChoice.defaultUnit,
        LoadUnit.kg => _UnitChoice.kg,
        LoadUnit.lb => _UnitChoice.lb,
        LoadUnit.level => _UnitChoice.level,
      };
      _baseLoad = e.baseLoad;
      _increment = e.increment;
      _more = [e.brand, e.model, e.notes].any((t) => t != null && t.isNotEmpty);
    });
  }

  /// A machine made from an exercise usually has that exercise's equipment type.
  Future<void> _prefillFromExercise() async {
    final ex = await ref.read(exerciseRepositoryProvider).getExercise(widget.linkExerciseId!);
    if (mounted && ex != null && _kindId == null) setState(() => _kindId = ex.equipmentKindId);
  }

  @override
  void dispose() {
    for (final c in [_name, _brand, _model, _notes, _setupNote]) {
      c.dispose();
    }
    super.dispose();
  }

  LoadUnit? get _loadUnit => switch (_unit) {
        _UnitChoice.defaultUnit => null,
        _UnitChoice.kg => LoadUnit.kg,
        _UnitChoice.lb => LoadUnit.lb,
        _UnitChoice.level => LoadUnit.level,
      };

  String? _nameError(AppLocalizations l) => _submitted && _name.text.trim().isEmpty ? l.equipmentNameRequired : null;
  String? _kindError(AppLocalizations l) => _submitted && _kindId == null ? l.equipmentKindRequired : null;

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    setState(() => _submitted = true);
    if (_nameError(l) != null || _kindError(l) != null) return;
    setState(() => _saving = true);
    final draft = EquipmentDraft(
      name: _name.text,
      equipmentKindId: _kindId!,
      brand: _brand.text,
      model: _model.text,
      gymId: _gymId,
      loadUnit: _loadUnit,
      baseLoad: _baseLoad,
      increment: _increment,
      notes: _notes.text,
    );
    final repo = ref.read(equipmentRepositoryProvider);
    try {
      if (_isEdit) {
        await repo.updateEquipment(widget.equipmentId!, draft);
        if (!mounted) return;
        SwToast.show(context, message: l.equipmentSavedToast);
        context.pop(widget.equipmentId);
      } else {
        final id = await repo.createEquipment(draft);
        if (widget.linkExerciseId != null) {
          await repo.link(widget.linkExerciseId!, id, setupNotes: _setupNote.text);
        }
        if (mounted) context.pop(id);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        SwToast.show(context, message: l.genericError, tone: SwToastTone.negative);
      }
    }
  }

  Future<void> _newGym() async {
    final l = AppLocalizations.of(context);
    final name = await showSwSheet<String>(context: context, title: l.gymNew, builder: (_) => const _GymSheet());
    if (name == null || name.trim().isEmpty) return;
    final id = await ref.read(equipmentRepositoryProvider).createGym(name);
    if (mounted) setState(() => _gymId = id);
  }

  Future<void> _pickNumber({required String title, required double? current, required ValueChanged<double?> onPicked}) async {
    final l = AppLocalizations.of(context);
    final unit = _loadUnit;
    final v = await showSwNumberPad(
      context: context,
      title: title,
      initial: current,
      unit: unit?.label(l),
      step: unit == LoadUnit.level ? 1 : 0.5,
      max: 2000,
      labels: numberPadLabels(l),
    );
    if (v != null) onPicked(v);
  }

  Future<void> _toggleArchive() async {
    final l = AppLocalizations.of(context);
    final e = _existing!;
    await ref.read(equipmentRepositoryProvider).setEquipmentArchived(e.id, archived: !e.archived);
    await _load();
    if (mounted) SwToast.show(context, message: e.archived ? l.equipmentUnarchivedToast : l.equipmentArchivedToast);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final c = sw.colors;
    final taxonomy = ref.watch(exerciseTaxonomyProvider).value;
    final gyms = ref.watch(gymsProvider).value ?? const <Gym>[];
    final linkName = widget.linkExerciseId == null
        ? null
        : ref.watch(exerciseDetailProvider(widget.linkExerciseId!)).value?.exercise.displayName;
    final bottom = MediaQuery.paddingOf(context).bottom;

    Widget label(String text, {bool error = false}) => Padding(
          padding: const EdgeInsets.only(top: SwSpace.xxl, bottom: SwSpace.sm),
          child: Text(text, style: sw.text.heading.copyWith(fontSize: 18, color: error ? c.negative : c.ink)),
        );
    Widget errorText(String text) => Padding(
          padding: const EdgeInsets.only(top: SwSpace.xs),
          child: Semantics(liveRegion: true, child: Text(text, style: sw.text.caption.copyWith(color: c.negative))),
        );
    final unit = _loadUnit?.label(l);

    return Scaffold(
      backgroundColor: c.ground,
      body: Stack(
        children: [
          SwScrollPage(
            title: _isEdit ? (_existing?.name ?? l.equipmentEditTitle) : l.equipmentNewTitle,
            bottomPadding: SwSize.button + SwSpace.x4 + bottom,
            leading: SwIconButton(
              icon: _isEdit ? SwIcons.arrowLeft : SwIcons.x,
              semanticLabel: _isEdit ? l.actionBack : l.actionCancel,
              onPressed: () => context.pop(),
            ),
            actions: [
              if (_existing != null)
                SwIconButton(
                  icon: _existing!.archived ? SwIcons.archiveRestore : SwIcons.archive,
                  semanticLabel: _existing!.archived ? l.actionUnarchive : l.actionArchive,
                  onPressed: _toggleArchive,
                ),
              const SizedBox(width: SwSpace.xs),
            ],
            slivers: [
              if (_missing)
                SliverToBoxAdapter(
                  child: SwGutter(
                    top: SwSpace.lg,
                    child: SwCard(child: Text(l.equipmentNotFound, style: sw.text.body)),
                  ),
                )
              else if (_loading || taxonomy == null)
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
                        if (_existing?.archived ?? false)
                          Padding(
                            padding: const EdgeInsets.only(bottom: SwSpace.md),
                            child: SwCard(
                              color: c.raised,
                              child: Text(l.equipmentArchivedNote, style: sw.text.body.copyWith(color: c.muted)),
                            ),
                          ),
                        SwTextField(
                          label: l.equipmentName,
                          controller: _name,
                          hint: l.equipmentNameHint,
                          error: _nameError(l),
                          autofocus: !_isEdit,
                          onChanged: (_) => _submitted ? setState(() {}) : null,
                        ),
                        if (linkName != null) ...[
                          const SizedBox(height: SwSpace.lg),
                          SwTextField(
                            label: l.equipmentSetupNoteFor(linkName),
                            controller: _setupNote,
                            hint: l.exerciseSetupNoteHint,
                          ),
                        ],
                        label(l.equipmentKind, error: _kindError(l) != null),
                        SwTileGrid(
                          columns: 3,
                          children: [
                            for (final k in byCommonness(taxonomy.equipmentKinds))
                              SwIconTile(
                                icon: SwIcons.forEquipmentKind(k.id),
                                label: k.name,
                                selected: _kindId == k.id,
                                onTap: () => setState(() => _kindId = k.id),
                              ),
                          ],
                        ),
                        if (_kindError(l) != null) errorText(_kindError(l)!),
                        label(l.equipmentGym),
                        Wrap(
                          spacing: SwSpace.sm,
                          children: [
                            SwChip(
                              label: l.equipmentGymNone,
                              selected: _gymId == null,
                              onChanged: (_) => setState(() => _gymId = null),
                            ),
                            for (final g in gyms)
                              SwChip(
                                label: g.name,
                                selected: _gymId == g.id,
                                onChanged: (on) => setState(() => _gymId = on ? g.id : null),
                              ),
                            SwChip(label: l.gymNew, icon: SwIcons.plus, selected: false, onChanged: (_) => _newGym()),
                          ],
                        ),
                        label(l.equipmentUnit),
                        SwSegmented<_UnitChoice>(
                          segments: [
                            (_UnitChoice.defaultUnit, l.unitDefault),
                            (_UnitChoice.kg, l.unitKg),
                            (_UnitChoice.lb, l.unitLb),
                            (_UnitChoice.level, l.unitLevelLong),
                          ],
                          value: _unit,
                          onChanged: (u) => setState(() => _unit = u),
                        ),
                        const SizedBox(height: SwSpace.md),
                        Row(
                          children: [
                            Expanded(
                              child: _NumberTile(
                                icon: SwIcons.barbell,
                                label: l.equipmentBaseLoad,
                                value: _baseLoad,
                                unit: unit,
                                onTap: () => _pickNumber(
                                  title: l.equipmentBaseLoad,
                                  current: _baseLoad,
                                  onPicked: (v) => setState(() => _baseLoad = v),
                                ),
                                onClear: () => setState(() => _baseLoad = null),
                              ),
                            ),
                            const SizedBox(width: SwSpace.sm),
                            Expanded(
                              child: _NumberTile(
                                icon: SwIcons.arrowUpDown,
                                label: l.equipmentIncrement,
                                value: _increment,
                                unit: unit,
                                prefix: '± ',
                                onTap: () => _pickNumber(
                                  title: l.equipmentIncrement,
                                  current: _increment,
                                  onPicked: (v) {
                                    if (v != null && v <= 0) {
                                      SwToast.show(
                                        context,
                                        message: l.equipmentIncrementInvalid,
                                        tone: SwToastTone.negative,
                                      );
                                      return;
                                    }
                                    setState(() => _increment = v);
                                  },
                                ),
                                onClear: () => setState(() => _increment = null),
                              ),
                            ),
                          ],
                        ),

                        // Brand, model, description: optional typing, folded away.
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
                            label: l.equipmentBrand,
                            controller: _brand,
                            textCapitalization: TextCapitalization.words,
                          ),
                          const SizedBox(height: SwSpace.lg),
                          SwTextField(
                            label: l.equipmentModel,
                            controller: _model,
                            textCapitalization: TextCapitalization.words,
                          ),
                          const SizedBox(height: SwSpace.lg),
                          SwTextField(label: l.equipmentNotes, controller: _notes, maxLines: 4),
                        ],
                      ],
                    ),
                  ),
                ),
              if (_existing != null) ...[
                SliverToBoxAdapter(child: SwSectionHeader(title: l.equipmentLinkedExercises)),
                SliverToBoxAdapter(child: _LinkedExercises(equipmentId: _existing!.id)),
                SliverToBoxAdapter(
                  child: NotesSection(kind: NoteKind.equipment, refId: _existing!.id, emptyMessage: l.noteMachineEmpty),
                ),
              ],
            ],
          ),
          if (!_missing)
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

/// A number setting as a tile: icon and name over the value in big figures, "–" when unset.
class _NumberTile extends StatelessWidget {
  const _NumberTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.unit,
    required this.onTap,
    required this.onClear,
    this.prefix = '',
  });

  final SwIconData icon;
  final String label;
  final double? value;
  final String? unit;
  final String prefix;
  final VoidCallback onTap;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final c = sw.colors;
    final v = value;
    final shown = v == null ? '–' : '$prefix${formatLogNumber(v)}';
    return Semantics(
      label: label,
      value: v == null ? l.libraryNotSet : '$shown ${unit ?? ''}'.trim(),
      child: Container(
        height: 96,
        decoration: BoxDecoration(color: c.raised, borderRadius: SwRadius.mdAll),
        child: Stack(
          children: [
            Positioned.fill(
              child: SwPressable(
                onTap: onTap,
                borderRadius: SwRadius.mdAll,
                child: Padding(
                  padding: const EdgeInsets.all(SwSpace.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          SwIcon(icon, size: SwSize.iconSmall, color: c.muted),
                          const SizedBox(width: SwSpace.xs + 2),
                          Expanded(
                            child: Text(
                              label,
                              style: sw.text.caption.copyWith(color: c.muted),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(text: shown, style: sw.text.numberL),
                            if (v != null && unit != null)
                              TextSpan(text: ' $unit', style: sw.text.label.copyWith(color: c.muted)),
                          ],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (v != null)
              Positioned(
                right: 0,
                bottom: 0,
                child: SwIconButton(
                  icon: SwIcons.x,
                  color: c.muted,
                  semanticLabel: l.libraryClearValue,
                  onPressed: onClear,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The exercises this machine is linked to, each with its setup note.
class _LinkedExercises extends ConsumerWidget {
  const _LinkedExercises({required this.equipmentId});

  final String equipmentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final ids = ref.watch(linkedExerciseIdsProvider(equipmentId));
    return ids.when(
      loading: () => const SwGutter(child: SwSkeleton(width: 160, height: 18)),
      error: (_, _) => SwErrorBlock(message: l.genericError),
      data: (list) => list.isEmpty
          ? SwGutter(child: Text(l.equipmentLinkedEmpty, style: sw.text.body.copyWith(color: sw.colors.muted)))
          : Column(children: [for (final id in list) _LinkedExerciseRow(exerciseId: id, equipmentId: equipmentId)]),
    );
  }
}

class _LinkedExerciseRow extends ConsumerWidget {
  const _LinkedExerciseRow({required this.exerciseId, required this.equipmentId});

  final String exerciseId;
  final String equipmentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exercise = ref.watch(exerciseDetailProvider(exerciseId)).value?.exercise;
    final note = ref
        .watch(linkedEquipmentProvider(exerciseId))
        .value
        ?.where((m) => m.equipment.id == equipmentId)
        .firstOrNull
        ?.setupNotes;
    if (exercise == null) return const SizedBox(height: ExerciseRow.extent);
    return ExerciseRow(
      exercise: exercise,
      taxonomy: ref.watch(exerciseTaxonomyProvider).value,
      meta: note == null || note.isEmpty ? null : note,
      onTap: () => context.push<void>(Routes.exercisePath(exerciseId)),
    );
  }
}

class _GymSheet extends StatefulWidget {
  const _GymSheet();

  @override
  State<_GymSheet> createState() => _GymSheetState();
}

class _GymSheetState extends State<_GymSheet> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    void submit() => Navigator.of(context).pop(_name.text.trim());
    return Padding(
      padding: EdgeInsets.fromLTRB(SwSpace.gutter, 0, SwSpace.gutter, SwSpace.lg + MediaQuery.paddingOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwTextField(
            label: l.gymName,
            controller: _name,
            hint: l.gymNameHint,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            onSubmitted: (_) => submit(),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: SwSpace.lg),
          SwButton(label: l.actionCreate, expand: true, onPressed: _name.text.trim().isEmpty ? null : submit),
        ],
      ),
    );
  }
}
