import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../exercises/application/exercise_providers.dart';
import '../../workout/application/workout_providers.dart';
import '../../workout/domain/workout.dart';
import '../../workout/presentation/workout_format.dart';
import '../application/template_providers.dart';
import '../domain/template.dart';

/// "5 exercises · 14 sets · Last done 3 Mar". [short] drops the set count, for the Train tab.
String templateMeta(TemplateSummary t, DateTime now, AppLocalizations l, {bool short = false}) => [
      if (t.archived) l.exerciseArchived,
      l.templateExerciseCount(t.exerciseNames.length),
      if (!short && t.exerciseNames.isNotEmpty) l.templateSetCount(t.setCount),
      if (t.lastUsedAt != null) l.templateLastDone(formatShortDate(t.lastUsedAt!, now, l)),
    ].join(' · ');

/// Starts a workout from the template and opens it. When a workout is already in progress (D12)
/// it offers to resume that one instead; nothing is discarded either way.
Future<void> startFromTemplate(BuildContext context, WidgetRef ref, {required String id, required String name}) async {
  final l = AppLocalizations.of(context);
  try {
    await ref.read(templateRepositoryProvider).startWorkout(id);
  } on ActiveSessionExists {
    if (!context.mounted) return;
    final resume = await showSwConfirm(
      context: context,
      title: l.templateActiveTitle,
      message: l.templateActiveMessage(name),
      confirmLabel: l.workoutResume,
      cancelLabel: l.actionCancel,
    );
    if (resume && context.mounted) await context.push(Routes.workout);
    return;
  }
  if (context.mounted) await context.push(Routes.workout);
}

/// A sheet with one text field, like the workout's `editTextSheet`. Returns the text (possibly
/// empty), or null if dismissed. The field's state owns its controller, so the sheet can still be
/// rebuilt while it animates away (a route pushed right after it, the keyboard closing).
Future<String?> templateTextSheet(
  BuildContext context, {
  required String title,
  required String label,
  String? initial,
  int maxLines = 4,
}) =>
    showSwSheet<String>(
      context: context,
      title: title,
      builder: (_) => _TextSheet(label: label, initial: initial, maxLines: maxLines),
    );

class _TextSheet extends StatefulWidget {
  const _TextSheet({required this.label, required this.initial, required this.maxLines});

  final String label;
  final String? initial;
  final int maxLines;

  @override
  State<_TextSheet> createState() => _TextSheetState();
}

class _TextSheetState extends State<_TextSheet> {
  late final _controller = TextEditingController(text: widget.initial ?? '');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        SwSpace.gutter,
        SwSpace.sm,
        SwSpace.gutter,
        SwSpace.lg + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwTextField(
            label: widget.label,
            controller: _controller,
            autofocus: true,
            maxLines: widget.maxLines,
            textCapitalization: TextCapitalization.sentences,
          ),
          const SizedBox(height: SwSpace.lg),
          SwButton(label: l.actionSave, expand: true, onPressed: () => Navigator.of(context).pop(_controller.text)),
        ],
      ),
    );
  }
}

/// Asks for a name and creates a folder. Returns its id, or null when cancelled.
Future<String?> createFolderFlow(BuildContext context, WidgetRef ref) async {
  final l = AppLocalizations.of(context);
  final name =
      await templateTextSheet(context, title: l.templateNewFolder, label: l.templateFolderNameLabel, maxLines: 1);
  if (name == null || name.trim().isEmpty) return null;
  return ref.read(templateRepositoryProvider).createFolder(name);
}

/// Asks for a name, creates an empty template and opens it.
Future<void> createTemplateFlow(BuildContext context, WidgetRef ref) async {
  final l = AppLocalizations.of(context);
  final name = await templateTextSheet(context, title: l.templateNew, label: l.templateNameLabel, maxLines: 1);
  if (name == null) return;
  final id = await ref
      .read(templateRepositoryProvider)
      .createTemplate(name: name.trim().isEmpty ? l.templateDefaultName : name);
  if (context.mounted) await context.push(Routes.templatePath(id));
}

/// Chooses a folder. Returns `(id: null)` for "no folder", or null when dismissed. "New folder"
/// creates one first and returns it.
Future<({String? id})?> pickTemplateFolder(BuildContext context, WidgetRef ref, {String? current}) async {
  final l = AppLocalizations.of(context);
  const none = '';
  const create = '+';
  final picked = await showSwSheet<String>(
    context: context,
    title: l.templateFolder,
    builder: (context) => Consumer(
      builder: (context, ref, _) {
        final sw = context.sw;
        final folders = ref.watch(templateFoldersProvider).value ?? const [];
        Widget check(String? id) => id == current
            ? Icon(LucideIcons.check, size: SwSize.icon, color: sw.colors.accent)
            : const SizedBox(width: SwSize.icon);
        return ListView(
          shrinkWrap: true,
          padding: EdgeInsets.only(bottom: SwSpace.lg + MediaQuery.paddingOf(context).bottom),
          children: [
            SwListRow(title: l.templateNoFolder, trailing: check(null), onTap: () => Navigator.of(context).pop(none)),
            for (final f in folders)
              SwListRow(title: f.name, trailing: check(f.id), onTap: () => Navigator.of(context).pop(f.id)),
            SwListRow(
              title: l.templateNewFolder,
              leading: Icon(LucideIcons.folderPlus, size: SwSize.icon, color: sw.colors.muted),
              onTap: () => Navigator.of(context).pop(create),
            ),
          ],
        );
      },
    ),
  );
  if (picked == null || !context.mounted) return null;
  if (picked == none) return (id: null);
  if (picked == create) {
    final id = await createFolderFlow(context, ref);
    return id == null ? null : (id: id);
  }
  return (id: picked);
}

/// "Save as template" for a workout, in progress or finished: asks for a name, a folder and
/// whether today's values become targets, then offers to open the new template.
Future<void> saveAsTemplateFlow(BuildContext context, WidgetRef ref, WorkoutSession session) async {
  final l = AppLocalizations.of(context);
  final router = GoRouter.of(context);
  final categories = ref.read(sessionCategoriesProvider(session.id)).value ?? const [];
  final name = sessionTitle(session.title, categories, ref.read(exerciseTaxonomyProvider).value, l);
  final choice = await showSwSheet<_SaveChoice>(
    context: context,
    title: l.templateSaveAs,
    builder: (_) => _SaveAsTemplateSheet(initialName: name),
  );
  if (choice == null) return;
  final id = await ref.read(templateRepositoryProvider).saveSessionAsTemplate(
        session.id,
        name: choice.name.trim().isEmpty ? name : choice.name,
        folderId: choice.folderId,
        includeValues: choice.includeValues,
      );
  if (!context.mounted) return;
  SwToast.show(
    context,
    message: l.templateSaved,
    actionLabel: l.templateOpen,
    onAction: () => router.push(Routes.templatePath(id)),
  );
}

typedef _SaveChoice = ({String name, String? folderId, bool includeValues});

class _SaveAsTemplateSheet extends ConsumerStatefulWidget {
  const _SaveAsTemplateSheet({required this.initialName});

  final String initialName;

  @override
  ConsumerState<_SaveAsTemplateSheet> createState() => _SaveAsTemplateSheetState();
}

class _SaveAsTemplateSheetState extends ConsumerState<_SaveAsTemplateSheet> {
  late final _name = TextEditingController(text: widget.initialName);
  String? _folderId;
  bool _includeValues = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final folders = ref.watch(templateFoldersProvider).value ?? const [];
    final folderName = folders.where((f) => f.id == _folderId).firstOrNull?.name ?? l.templateNoFolder;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(0, SwSpace.sm, 0, SwSpace.lg + MediaQuery.paddingOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: SwSpace.gutter),
            child: SwTextField(
              label: l.templateNameLabel,
              controller: _name,
              maxLines: 1,
              textCapitalization: TextCapitalization.sentences,
            ),
          ),
          const SizedBox(height: SwSpace.sm),
          SwListRow(
            title: l.templateFolder,
            subtitle: folderName,
            trailing: Icon(LucideIcons.chevronRight, size: SwSize.icon, color: sw.colors.faint),
            onTap: () async {
              final picked = await pickTemplateFolder(context, ref, current: _folderId);
              if (picked != null && mounted) setState(() => _folderId = picked.id);
            },
          ),
          SwSwitchRow(
            title: l.templateIncludeValues,
            subtitle: l.templateIncludeValuesHelp,
            value: _includeValues,
            onChanged: (v) => setState(() => _includeValues = v),
          ),
          const SizedBox(height: SwSpace.lg),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: SwSpace.gutter),
            child: SwButton(
              label: l.actionSave,
              expand: true,
              onPressed: () => Navigator.of(context).pop<_SaveChoice>(
                (name: _name.text, folderId: _folderId, includeValues: _includeValues),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
