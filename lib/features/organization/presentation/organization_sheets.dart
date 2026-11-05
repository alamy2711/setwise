import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../settings/domain/settings.dart';
import '../application/organization_providers.dart';
import '../domain/organization.dart';

/// A sheet with one name field. [onSave] does the work and returns an error to show under the
/// field, or null to close the sheet. Returns the saved name, or null when dismissed.
Future<String?> showNameSheet(
  BuildContext context, {
  required String title,
  required String label,
  required String actionLabel,
  String? hint,
  String initial = '',
  Future<String?> Function(String name)? onSave,
}) =>
    showSwSheet<String>(
      context: context,
      title: title,
      builder: (_) => _NameSheet(label: label, hint: hint, initial: initial, actionLabel: actionLabel, onSave: onSave),
    );

class _NameSheet extends StatefulWidget {
  const _NameSheet({
    required this.label,
    required this.hint,
    required this.initial,
    required this.actionLabel,
    required this.onSave,
  });

  final String label;
  final String? hint;
  final String initial;
  final String actionLabel;
  final Future<String?> Function(String name)? onSave;

  @override
  State<_NameSheet> createState() => _NameSheetState();
}

class _NameSheetState extends State<_NameSheet> {
  late final _name = TextEditingController(text: widget.initial);
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _name.text.trim();
    if (name.isEmpty || _saving) return;
    setState(() => _saving = true);
    final error = await widget.onSave?.call(name);
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _saving = false;
        _error = error;
      });
      return;
    }
    Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:
          EdgeInsets.fromLTRB(SwSpace.gutter, 0, SwSpace.gutter, SwSpace.lg + MediaQuery.paddingOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwTextField(
            label: widget.label,
            controller: _name,
            hint: widget.hint,
            error: _error,
            autofocus: true,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            onChanged: (_) => setState(() => _error = null),
          ),
          const SizedBox(height: SwSpace.lg),
          SwButton(
            label: widget.actionLabel,
            expand: true,
            loading: _saving,
            onPressed: _name.text.trim().isEmpty ? null : _submit,
          ),
        ],
      ),
    );
  }
}

/// Asks for a name and creates a collection. Returns its id, or null when dismissed.
Future<String?> createCollectionFlow(BuildContext context, OrganizationRepository org) async {
  final l = AppLocalizations.of(context);
  final name = await showNameSheet(
    context,
    title: l.collectionNew,
    label: l.collectionName,
    hint: l.collectionNameHint,
    actionLabel: l.actionCreate,
  );
  if (name == null) return null;
  return org.createCollection(name);
}

// -------------------------------------------------------------------------------------------------
// Tags

/// Tags an exercise: every tag as a toggle chip, and a field that adds a new one (or reuses the
/// tag that already has that name). "Manage tags" leaves for the tags screen.
Future<void> showTagSheet(BuildContext context, String exerciseId) async {
  final manage = await showSwSheet<bool>(
    context: context,
    title: AppLocalizations.of(context).tagsTitle,
    builder: (_) => _TagSheet(exerciseId: exerciseId),
  );
  if (manage == true && context.mounted) await context.push<void>(Routes.tags);
}

class _TagSheet extends ConsumerStatefulWidget {
  const _TagSheet({required this.exerciseId});

  final String exerciseId;

  @override
  ConsumerState<_TagSheet> createState() => _TagSheetState();
}

class _TagSheetState extends ConsumerState<_TagSheet> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    final org = ref.read(organizationRepositoryProvider);
    final id = await org.createTag(name);
    await org.setTagged(widget.exerciseId, id, tagged: true);
    if (mounted) setState(_name.clear);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final org = ref.read(organizationRepositoryProvider);
    final tags = ref.watch(tagsProvider).value ?? const <ExerciseTag>[];
    final mine = {for (final t in ref.watch(tagsOfProvider(widget.exerciseId)).value ?? const <ExerciseTag>[]) t.id};
    return SingleChildScrollView(
      padding:
          EdgeInsets.fromLTRB(SwSpace.gutter, 0, SwSpace.gutter, SwSpace.lg + MediaQuery.paddingOf(context).bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (tags.isEmpty)
            Text(l.tagSheetEmpty, style: sw.text.body.copyWith(color: sw.colors.muted))
          else
            Wrap(
              spacing: SwSpace.sm,
              children: [
                for (final t in tags)
                  SwChip(
                    label: t.name,
                    selected: mine.contains(t.id),
                    onChanged: (on) => org.setTagged(widget.exerciseId, t.id, tagged: on),
                  ),
              ],
            ),
          const SizedBox(height: SwSpace.lg),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: SwTextField(
                  label: l.tagNew,
                  controller: _name,
                  hint: l.tagNewHint,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _add(),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: SwSpace.sm),
              SwButton(
                label: l.tagCreate,
                variant: SwButtonVariant.secondary,
                onPressed: _name.text.trim().isEmpty ? null : _add,
              ),
            ],
          ),
          if (tags.isNotEmpty) ...[
            const SizedBox(height: SwSpace.md),
            Align(
              alignment: Alignment.centerLeft,
              child: SwButton(
                label: l.tagManage,
                icon: LucideIcons.tags,
                variant: SwButtonVariant.ghost,
                size: SwButtonSize.compact,
                onPressed: () => Navigator.of(context).pop(true),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// -------------------------------------------------------------------------------------------------
// Collections

/// Puts an exercise in collections, or takes it out: one switch row per collection, plus "New
/// collection", which creates one with the exercise already in it.
Future<void> showAddToCollectionSheet(BuildContext context, OrganizationRepository org, String exerciseId) async {
  final createNew = await showSwSheet<bool>(
    context: context,
    title: AppLocalizations.of(context).collectionAddTo,
    builder: (_) => _CollectionsSheet(exerciseId: exerciseId),
  );
  if (createNew != true || !context.mounted) return;
  final id = await createCollectionFlow(context, org);
  if (id != null) await org.addToCollection(id, exerciseId);
}

class _CollectionsSheet extends ConsumerWidget {
  const _CollectionsSheet({required this.exerciseId});

  final String exerciseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final org = ref.read(organizationRepositoryProvider);
    final all = ref.watch(collectionsProvider).value ?? const <ExerciseCollection>[];
    final mine = ref.watch(collectionsOfProvider(exerciseId)).value ?? const <String>{};
    return SingleChildScrollView(
      padding: EdgeInsets.only(bottom: SwSpace.lg + MediaQuery.paddingOf(context).bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (all.isEmpty)
            SwGutter(
              bottom: SwSpace.sm,
              child: Text(l.collectionPickerEmpty, style: sw.text.body.copyWith(color: sw.colors.muted)),
            ),
          for (final c in all)
            SwSwitchRow(
              title: c.name,
              subtitle: l.collectionCount(c.count),
              value: mine.contains(c.id),
              onChanged: (on) =>
                  on ? org.addToCollection(c.id, exerciseId) : org.removeFromCollection(c.id, exerciseId),
            ),
          SwGutter(
            top: SwSpace.sm,
            child: SwButton(
              label: l.collectionNew,
              icon: LucideIcons.plus,
              variant: SwButtonVariant.secondary,
              expand: true,
              onPressed: () => Navigator.of(context).pop(true),
            ),
          ),
        ],
      ),
    );
  }
}

// -------------------------------------------------------------------------------------------------
// Library sort

String librarySortName(AppLocalizations l, ExerciseSort s) => switch (s) {
      ExerciseSort.name => l.librarySortName,
      ExerciseSort.recent => l.librarySortRecent,
      ExerciseSort.frequent => l.librarySortFrequent,
    };

/// The order as the sort button shows it, short enough to sit beside Filters on a phone.
String librarySortShortName(AppLocalizations l, ExerciseSort s) =>
    s == ExerciseSort.recent ? l.librarySortShortRecent : librarySortName(l, s);

/// Chooses the library's order and stores it as the `library.sort` setting.
Future<void> showLibrarySortSheet(BuildContext context, WidgetRef ref, ExerciseSort current) async {
  final l = AppLocalizations.of(context);
  final settings = ref.read(settingsRepositoryProvider);
  final picked = await showSwSheet<ExerciseSort>(
    context: context,
    title: l.librarySortTitle,
    builder: (sheet) => Padding(
      padding: EdgeInsets.only(bottom: SwSpace.lg + MediaQuery.paddingOf(sheet).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final s in ExerciseSort.values)
            Semantics(
              selected: s == current,
              child: SwListRow(
                title: librarySortName(l, s),
                trailing: s == current ? Icon(LucideIcons.check, size: SwSize.icon, color: sheet.sw.colors.ink) : null,
                onTap: () => Navigator.of(sheet).pop(s),
              ),
            ),
          SwGutter(
            top: SwSpace.sm,
            child: Text(l.librarySortSearchHelper, style: sheet.sw.text.caption.copyWith(color: sheet.sw.colors.faint)),
          ),
        ],
      ),
    ),
  );
  if (picked == null || picked == current) return;
  await settings.set(SettingsKeys.librarySort, picked.dbValue);
}
