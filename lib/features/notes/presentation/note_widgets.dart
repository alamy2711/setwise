import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/providers.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../workout/presentation/workout_format.dart';
import '../application/notes_providers.dart';
import '../domain/note.dart';

/// One note in a list: an optional title, the text (three lines at most), a meta line and a quiet
/// pin mark.
class NoteRow extends StatelessWidget {
  const NoteRow(
      {super.key, required this.body, required this.meta, required this.onTap, this.title, this.pinned = false});

  final String? title;
  final String body;
  final String meta;
  final bool pinned;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    return SwPressable(
      onTap: onTap,
      pressedScale: 0.99,
      borderRadius: SwRadius.mdAll,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: SwSize.setRow),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: SwSpace.lg, vertical: SwSpace.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (title != null) ...[
                      Text(title!, style: sw.text.subheading, maxLines: 1, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: SwSpace.xxs),
                    ],
                    Text(body, style: sw.text.body, maxLines: 3, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: SwSpace.xxs),
                    Text(meta, style: sw.text.caption.copyWith(color: sw.colors.muted)),
                  ],
                ),
              ),
              if (pinned) ...[
                const SizedBox(width: SwSpace.md),
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(LucideIcons.pin,
                      size: SwSize.iconSmall, color: sw.colors.faint, semanticLabel: l.notePinned),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// "Bench press · 2 Mar", or just the date for a general note (or when the exercise or machine
/// is gone). [withRef] false leaves the name out where the screen already says it.
String noteMeta(Note n, DateTime now, AppLocalizations l, {bool withRef = true}) => [
      if (withRef) n.refName,
      formatShortDate(n.createdAt, now, l),
    ].whereType<String>().join(' · ');

/// Opens a note to edit: its text, the pin, and delete with Undo. Without [note] it writes a new
/// one of [kind] about [refId].
Future<void> showNoteSheet(
  BuildContext context,
  WidgetRef ref, {
  Note? note,
  NoteKind kind = NoteKind.general,
  String? refId,
}) async {
  final l = AppLocalizations.of(context);
  final repo = ref.read(notesRepositoryProvider);
  final result = await showSwSheet<_NoteResult>(
    context: context,
    title: note == null ? l.noteNew : l.noteEditTitle,
    builder: (_) => _NoteSheet(note: note, showsWhileLogging: (note?.kind ?? kind) != NoteKind.general),
  );
  if (result == null) return;
  if (result.delete) {
    final deleted = await repo.deleteNote(note!.id);
    if (!context.mounted) return;
    SwToast.show(context,
        message: l.noteDeletedToast, actionLabel: l.actionUndo, onAction: () => repo.restoreNote(deleted));
  } else if (note == null) {
    await repo.addNote(kind, refId: refId, body: result.body, pinned: result.pinned);
  } else {
    await repo.updateNote(note.id, body: result.body, pinned: result.pinned);
  }
}

class _NoteResult {
  const _NoteResult({this.body = '', this.pinned = false, this.delete = false});

  final String body;
  final bool pinned;
  final bool delete;
}

class _NoteSheet extends StatefulWidget {
  const _NoteSheet({required this.note, required this.showsWhileLogging});

  final Note? note;
  final bool showsWhileLogging;

  @override
  State<_NoteSheet> createState() => _NoteSheetState();
}

class _NoteSheetState extends State<_NoteSheet> {
  late final _body = TextEditingController(text: widget.note?.body ?? '');
  late bool _pinned = widget.note?.pinned ?? false;

  @override
  void dispose() {
    _body.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final empty = _body.text.trim().isEmpty;
    return SingleChildScrollView(
      padding: EdgeInsets.only(bottom: SwSpace.lg + MediaQuery.paddingOf(context).bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwGutter(
            child: SwTextField(
              label: l.noteBody,
              controller: _body,
              hint: l.noteBodyHint,
              autofocus: widget.note == null,
              maxLines: 6,
              onChanged: (_) => setState(() {}),
            ),
          ),
          const SizedBox(height: SwSpace.sm),
          SwSwitchRow(
            title: l.notePin,
            subtitle: widget.showsWhileLogging ? l.notePinHelpLogging : l.notePinHelpGeneral,
            value: _pinned,
            onChanged: (v) => setState(() => _pinned = v),
          ),
          SwGutter(
            top: SwSpace.md,
            child: SwButton(
              label: l.actionSave,
              expand: true,
              onPressed: empty ? null : () => Navigator.of(context).pop(_NoteResult(body: _body.text, pinned: _pinned)),
            ),
          ),
          if (widget.note != null)
            SwGutter(
              top: SwSpace.sm,
              child: SwButton(
                label: l.noteDelete,
                icon: LucideIcons.trash2,
                variant: SwButtonVariant.ghost,
                expand: true,
                onPressed: () => Navigator.of(context).pop(const _NoteResult(delete: true)),
              ),
            ),
        ],
      ),
    );
  }
}

/// "Notes" with "Add note", and the notes about one exercise or machine.
class NotesSection extends ConsumerWidget {
  const NotesSection({super.key, required this.kind, required this.refId, required this.emptyMessage});

  final NoteKind kind;
  final String refId;
  final String emptyMessage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final notes = ref.watch(notesProvider((kind: kind, refId: refId)));
    final now = ref.watch(clockProvider).now();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwSectionHeader(
          title: l.noteSectionTitle,
          actionLabel: l.noteAdd,
          onAction: () => showNoteSheet(context, ref, kind: kind, refId: refId),
        ),
        SwGutter(
          child: notes.when(
            loading: () => const SwSkeleton(width: double.infinity, height: 56),
            error: (_, _) => SwErrorBlock(message: l.genericError),
            data: (list) => SwCard(
              padding:
                  list.isEmpty ? const EdgeInsets.all(SwSpace.lg) : const EdgeInsets.symmetric(vertical: SwSpace.xs),
              child: list.isEmpty
                  ? Text(emptyMessage, style: sw.text.body.copyWith(color: sw.colors.muted))
                  : Column(
                      children: [
                        for (var i = 0; i < list.length; i++) ...[
                          if (i > 0) const SwDivider(),
                          NoteRow(
                            body: list[i].body,
                            meta: noteMeta(list[i], now, l, withRef: false),
                            pinned: list[i].pinned,
                            onTap: () => showNoteSheet(context, ref, note: list[i]),
                          ),
                        ],
                      ],
                    ),
            ),
          ),
        ),
      ],
    );
  }
}
