import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/l10n/labels.dart';
import '../../../core/units/load.dart';
import '../../../core/units/number_format.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../exercises/application/exercise_providers.dart';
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
    final taxonomy = ref.watch(exerciseTaxonomyProvider).value;
    final gyms = ref.watch(gymsProvider).value ?? const <Gym>[];
    final linkName = widget.linkExerciseId == null
        ? null
        : ref.watch(exerciseDetailProvider(widget.linkExerciseId!)).value?.exercise.displayName;

    Widget label(String text, {bool error = false}) => Padding(
          padding: const EdgeInsets.only(top: SwSpace.xl, bottom: SwSpace.xs),
          child: Text(text, style: sw.text.label.copyWith(color: error ? sw.colors.negative : sw.colors.muted)),
        );
    Widget helper(String text, {bool error = false}) => Padding(
          padding: const EdgeInsets.only(top: SwSpace.xs),
          child: Text(text, style: sw.text.caption.copyWith(color: error ? sw.colors.negative : sw.colors.faint)),
        );
    Widget numberRow(String title, double? value, VoidCallback onTap, VoidCallback onClear) => SwCard(
          padding: EdgeInsets.zero,
          color: sw.colors.raised,
          child: SwListRow(
            title: value == null ? l.libraryNotSet : formatLogNumber(value),
            onTap: onTap,
            trailing: value == null
                ? null
                : SwIconButton(icon: LucideIcons.x, semanticLabel: l.libraryClearValue, onPressed: onClear),
          ),
        );

    return Scaffold(
      body: SwScrollPage(
        title: _isEdit ? (_existing?.name ?? l.equipmentEditTitle) : l.equipmentNewTitle,
        leading: SwIconButton(
          icon: _isEdit ? LucideIcons.arrowLeft : LucideIcons.x,
          semanticLabel: _isEdit ? l.actionBack : l.actionCancel,
          onPressed: () => context.pop(),
        ),
        actions: [
          if (_existing != null)
            SwIconButton(
              icon: _existing!.archived ? LucideIcons.archiveRestore : LucideIcons.archive,
              semanticLabel: _existing!.archived ? l.actionUnarchive : l.actionArchive,
              onPressed: _toggleArchive,
            ),
          const SizedBox(width: SwSpace.xs),
        ],
        slivers: [
          if (_missing)
            SliverToBoxAdapter(
              child: SwGutter(top: SwSpace.lg, child: SwCard(child: Text(l.equipmentNotFound, style: sw.text.body))),
            )
          else if (_loading || taxonomy == null)
            const SliverToBoxAdapter(child: SwGutter(top: SwSpace.lg, child: SwSkeleton(width: double.infinity, height: 48)))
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
                          color: sw.colors.raised,
                          child: Text(l.equipmentArchivedNote, style: sw.text.body.copyWith(color: sw.colors.muted)),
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
                        helper: l.exerciseSetupNoteHelper,
                      ),
                    ],
                    label(l.equipmentKind, error: _kindError(l) != null),
                    Wrap(
                      spacing: SwSpace.sm,
                      children: [
                        for (final k in taxonomy.equipmentKinds)
                          SwChip(
                            label: k.name,
                            selected: _kindId == k.id,
                            onChanged: (on) => setState(() => _kindId = on ? k.id : _kindId),
                          ),
                      ],
                    ),
                    if (_kindError(l) != null) helper(_kindError(l)!, error: true),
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
                        SwChip(label: l.gymNew, icon: LucideIcons.plus, selected: false, onChanged: (_) => _newGym()),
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
                    helper(l.equipmentUnitHelper),
                    label(l.equipmentBaseLoad),
                    numberRow(
                      l.equipmentBaseLoad,
                      _baseLoad,
                      () => _pickNumber(
                        title: l.equipmentBaseLoad,
                        current: _baseLoad,
                        onPicked: (v) => setState(() => _baseLoad = v),
                      ),
                      () => setState(() => _baseLoad = null),
                    ),
                    helper(l.equipmentBaseLoadHelper),
                    label(l.equipmentIncrement),
                    numberRow(
                      l.equipmentIncrement,
                      _increment,
                      () => _pickNumber(
                        title: l.equipmentIncrement,
                        current: _increment,
                        onPicked: (v) {
                          if (v != null && v <= 0) {
                            SwToast.show(context, message: l.equipmentIncrementInvalid, tone: SwToastTone.negative);
                            return;
                          }
                          setState(() => _increment = v);
                        },
                      ),
                      () => setState(() => _increment = null),
                    ),
                    helper(l.equipmentIncrementHelper),
                    const SizedBox(height: SwSpace.xl),
                    SwTextField(label: l.equipmentBrand, controller: _brand, textCapitalization: TextCapitalization.words),
                    const SizedBox(height: SwSpace.lg),
                    SwTextField(label: l.equipmentModel, controller: _model, textCapitalization: TextCapitalization.words),
                    const SizedBox(height: SwSpace.lg),
                    SwTextField(label: l.equipmentNotes, controller: _notes, maxLines: 4),
                    const SizedBox(height: SwSpace.x3),
                    SwButton(label: l.actionSave, expand: true, loading: _saving, onPressed: _save),
                  ],
                ),
              ),
            ),
          if (_existing != null) ...[
            SliverToBoxAdapter(child: SwSectionHeader(title: l.equipmentLinkedExercises)),
            SliverToBoxAdapter(child: SwGutter(child: _LinkedExercises(equipmentId: _existing!.id))),
            SliverToBoxAdapter(
              child: NotesSection(kind: NoteKind.equipment, refId: _existing!.id, emptyMessage: l.noteMachineEmpty),
            ),
          ],
        ],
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
    return SwCard(
      padding: EdgeInsets.zero,
      child: ids.when(
        loading: () => const Padding(padding: EdgeInsets.all(SwSpace.lg), child: SwSkeleton(width: 160, height: 18)),
        error: (_, _) => SwErrorBlock(message: l.genericError),
        data: (list) => list.isEmpty
            ? Padding(
                padding: const EdgeInsets.all(SwSpace.lg),
                child: Text(l.equipmentLinkedEmpty, style: sw.text.body.copyWith(color: sw.colors.muted)),
              )
            : Column(
                children: [
                  for (var i = 0; i < list.length; i++) ...[
                    if (i > 0) const SwDivider(),
                    _LinkedExerciseRow(exerciseId: list[i], equipmentId: equipmentId),
                  ],
                ],
              ),
      ),
    );
  }
}

class _LinkedExerciseRow extends ConsumerWidget {
  const _LinkedExerciseRow({required this.exerciseId, required this.equipmentId});

  final String exerciseId;
  final String equipmentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.watch(exerciseDetailProvider(exerciseId)).value?.exercise.displayName;
    final note = ref
        .watch(linkedEquipmentProvider(exerciseId))
        .value
        ?.where((m) => m.equipment.id == equipmentId)
        .firstOrNull
        ?.setupNotes;
    return SwListRow(
      title: name ?? '',
      subtitle: note,
      trailing: Icon(LucideIcons.chevronRight, size: SwSize.icon, color: context.sw.colors.faint),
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
