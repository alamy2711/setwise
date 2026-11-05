import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/providers.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/l10n/labels.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../workout/presentation/workout_sheets.dart';
import '../application/body_providers.dart';
import '../domain/body.dart';

enum _TypeAction { rename, moveUp, moveDown, archive, unarchive, delete }

/// The measurement types, in the order Body shows them: add your own, rename, archive, reorder,
/// and delete a custom type that has no readings.
class MeasurementTypesScreen extends ConsumerWidget {
  const MeasurementTypesScreen({super.key});

  Future<void> _menu(BuildContext context, WidgetRef ref, List<MeasurementType> all, int index) async {
    final l = AppLocalizations.of(context);
    final t = all[index];
    final name = t.label(l);
    final action = await showActionSheet<_TypeAction>(
      context,
      title: name,
      actions: [
        (value: _TypeAction.rename, label: l.bodyTypeRename, icon: LucideIcons.pencil, destructive: false),
        if (index > 0)
          (value: _TypeAction.moveUp, label: l.bodyTypeMoveUp, icon: LucideIcons.arrowUp, destructive: false),
        if (index < all.length - 1)
          (value: _TypeAction.moveDown, label: l.bodyTypeMoveDown, icon: LucideIcons.arrowDown, destructive: false),
        if (t.archived)
          (value: _TypeAction.unarchive, label: l.actionUnarchive, icon: LucideIcons.archiveRestore, destructive: false)
        else
          (value: _TypeAction.archive, label: l.actionArchive, icon: LucideIcons.archive, destructive: false),
        if (t.isCustom) (value: _TypeAction.delete, label: l.actionDelete, icon: LucideIcons.trash2, destructive: true),
      ],
    );
    if (action == null || !context.mounted) return;
    final repo = ref.read(bodyRepositoryProvider);
    switch (action) {
      case _TypeAction.rename:
        final newName = await _nameSheet(context, title: l.bodyTypeRenameTitle, initial: name);
        if (newName != null) await repo.renameType(t.id, newName);
      case _TypeAction.moveUp:
        await repo.moveType(t.id, index - 1);
      case _TypeAction.moveDown:
        await repo.moveType(t.id, index + 1);
      case _TypeAction.archive:
        await repo.setTypeArchived(t.id, archived: true);
      case _TypeAction.unarchive:
        await repo.setTypeArchived(t.id, archived: false);
      case _TypeAction.delete:
        final confirmed = await showSwConfirm(
          context: context,
          title: l.bodyTypeDeleteTitle(name),
          message: l.bodyTypeDeleteMessage,
          confirmLabel: l.actionDelete,
          cancelLabel: l.actionCancel,
          destructive: true,
        );
        if (!confirmed) return;
        if (await repo.deleteTypeIfUnused(t.id) || !context.mounted) return;
        // It has readings: offer to hide it instead, so nothing logged is lost.
        final archive = await showSwConfirm(
          context: context,
          title: l.bodyTypeInUseTitle(name),
          message: l.bodyTypeInUseMessage,
          confirmLabel: l.actionArchive,
          cancelLabel: l.actionCancel,
        );
        if (archive) await repo.setTypeArchived(t.id, archived: true);
    }
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final result = await showSwSheet<(String, MeasurementKind)>(
      context: context,
      title: l.bodyTypeNewTitle,
      builder: (_) => const _TypeForm(),
    );
    if (result == null) return;
    await ref.read(bodyRepositoryProvider).createType(result.$1, result.$2);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final types = ref.watch(measurementTypesProvider(true));

    return Scaffold(
      backgroundColor: sw.colors.ground,
      body: SwScrollPage(
        title: l.bodyTypesTitle,
        leading: SwIconButton(icon: LucideIcons.arrowLeft, semanticLabel: l.actionBack, onPressed: () => context.pop()),
        actions: [
          SwIconButton(icon: LucideIcons.plus, semanticLabel: l.bodyTypeAdd, onPressed: () => _add(context, ref)),
          const SizedBox(width: SwSpace.xs),
        ],
        slivers: [
          SliverToBoxAdapter(
            child: SwGutter(
              top: SwSpace.sm,
              child: Text(l.bodyTypesHelp, style: sw.text.caption.copyWith(color: sw.colors.muted)),
            ),
          ),
          SliverToBoxAdapter(
            child: SwGutter(
              top: SwSpace.md,
              child: switch (types) {
                AsyncData(value: final all) => SwCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (var i = 0; i < all.length; i++) ...[
                          if (i > 0) const SwDivider(),
                          SwListRow(
                            title: all[i].label(l),
                            subtitle: [
                              all[i].kind.label(l),
                              if (!all[i].isCustom) l.bodyTypeBuiltIn,
                              if (all[i].archived) l.bodyTypeArchived,
                            ].join(' · '),
                            trailing: Icon(LucideIcons.ellipsis, size: SwSize.icon, color: sw.colors.faint),
                            onTap: () => _menu(context, ref, all, i),
                          ),
                        ],
                      ],
                    ),
                  ),
                AsyncError() => SwErrorBlock(message: l.genericError),
                _ => Semantics(label: l.loadingLabel, child: const SwSkeleton(width: double.infinity, height: 280)),
              },
            ),
          ),
          SliverToBoxAdapter(
            child: SwGutter(
              top: SwSpace.lg,
              child: Align(
                alignment: Alignment.centerLeft,
                child: SwButton(
                  label: l.bodyTypeAdd,
                  icon: LucideIcons.plus,
                  variant: SwButtonVariant.secondary,
                  size: SwButtonSize.compact,
                  onPressed: () => _add(context, ref),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A name in a sheet. Returns the trimmed name, or null when dismissed.
Future<String?> _nameSheet(BuildContext context, {required String title, required String initial}) =>
    showSwSheet<String>(context: context, title: title, builder: (_) => _TypeForm(initialName: initial));

/// Name, and for a new type what it measures. Pops `(name, kind)` for a new type, or the name.
class _TypeForm extends StatefulWidget {
  const _TypeForm({this.initialName});

  /// Set when renaming; the kind can't change once readings may exist.
  final String? initialName;

  @override
  State<_TypeForm> createState() => _TypeFormState();
}

class _TypeFormState extends State<_TypeForm> {
  late final _name = TextEditingController(text: widget.initialName ?? '');
  MeasurementKind _kind = MeasurementKind.length;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit(AppLocalizations l) {
    final name = _name.text.trim();
    if (name.isEmpty) return setState(() => _error = l.bodyTypeNameRequired);
    Navigator.of(context).pop(widget.initialName == null ? (name, _kind) : name);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    return Padding(
      padding:
          EdgeInsets.fromLTRB(SwSpace.gutter, 0, SwSpace.gutter, SwSpace.lg + MediaQuery.paddingOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwTextField(
            label: l.bodyTypeNameLabel,
            controller: _name,
            error: _error,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(l),
          ),
          if (widget.initialName == null) ...[
            const SizedBox(height: SwSpace.lg),
            Text(l.bodyTypeKindLabel, style: sw.text.caption.copyWith(color: sw.colors.muted)),
            const SizedBox(height: SwSpace.xs),
            SwSegmented<MeasurementKind>(
              segments: [for (final k in MeasurementKind.values) (k, k.label(l))],
              value: _kind,
              onChanged: (k) => setState(() => _kind = k),
            ),
          ],
          const SizedBox(height: SwSpace.lg),
          SwButton(
            label: widget.initialName == null ? l.actionCreate : l.actionSave,
            expand: true,
            onPressed: () => _submit(l),
          ),
        ],
      ),
    );
  }
}
