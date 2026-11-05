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
import '../application/body_providers.dart';
import '../domain/body.dart';
import 'photo_widgets.dart';

/// One progress photo: the image, when it was taken, its pose and note. Deleting removes the row
/// and then the file.
class PhotoScreen extends ConsumerWidget {
  const PhotoScreen({super.key, required this.photoId});

  final String photoId;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final confirmed = await showSwConfirm(
      context: context,
      title: l.photoDeleteTitle,
      message: l.photoDeleteMessage,
      confirmLabel: l.actionDelete,
      cancelLabel: l.actionCancel,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    try {
      await ref.read(photoActionsProvider).delete(photoId);
    } catch (_) {
      if (context.mounted) SwToast.show(context, message: l.genericError, tone: SwToastTone.negative);
      return;
    }
    if (!context.mounted) return;
    SwToast.show(context, message: l.photoDeleted);
    context.pop();
  }

  Future<void> _editNote(BuildContext context, WidgetRef ref, ProgressPhoto photo) async {
    final l = AppLocalizations.of(context);
    final note = await showSwSheet<String>(
      context: context,
      title: l.photoNote,
      builder: (_) => _NoteForm(initial: photo.note ?? ''),
    );
    if (note == null) return;
    await ref.read(bodyRepositoryProvider).updatePhoto(photo.id, note: note);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final photos = ref.watch(progressPhotosProvider);
    final now = ref.watch(clockProvider).now();
    final photo = photos.value?.where((p) => p.id == photoId).firstOrNull;
    final back = SwIconButton(icon: LucideIcons.arrowLeft, semanticLabel: l.actionBack, onPressed: () => context.pop());

    if (photo == null) {
      return Scaffold(
        backgroundColor: sw.colors.ground,
        body: SwScrollPage(
          title: l.photoTitle,
          leading: back,
          slivers: [
            if (photos.hasValue)
              SliverToBoxAdapter(
                child: SwGutter(top: SwSpace.lg, child: SwCard(child: Text(l.photoNotFound, style: sw.text.body))),
              ),
          ],
        ),
      );
    }

    final repo = ref.read(bodyRepositoryProvider);
    return Scaffold(
      backgroundColor: sw.colors.ground,
      body: SwScrollPage(
        title: formatDay(photo.takenAt, now, l),
        subtitle: formatTime(photo.takenAt, l),
        leading: back,
        actions: [
          SwIconButton(icon: LucideIcons.trash2, semanticLabel: l.photoDelete, onPressed: () => _delete(context, ref)),
          const SizedBox(width: SwSpace.xs),
        ],
        slivers: [
          SliverToBoxAdapter(
            child: SwGutter(
              top: SwSpace.sm,
              child: Semantics(
                image: true,
                label: photoSemantics(photo, now, l),
                child: ClipRRect(
                  borderRadius: SwRadius.lgAll,
                  child: AspectRatio(
                    aspectRatio: 3 / 4,
                    child: ColoredBox(color: sw.colors.raised, child: PhotoImage(photo: photo, fit: BoxFit.contain)),
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(child: SwSectionHeader(title: l.photoPose)),
          SliverToBoxAdapter(
            child: SwGutter(
              child: Wrap(
                spacing: SwSpace.sm,
                children: [
                  for (final pose in PhotoPose.values)
                    SwChip(
                      label: pose.label(l),
                      selected: photo.pose == pose,
                      onChanged: (on) =>
                          on ? repo.updatePhoto(photo.id, pose: pose) : repo.updatePhoto(photo.id, clearPose: true),
                    ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(child: SwSectionHeader(title: l.photoNote)),
          SliverToBoxAdapter(
            child: SwGutter(
              child: SwCard(
                padding: EdgeInsets.zero,
                child: SwListRow(
                  title: photo.note ?? l.photoNoteHint,
                  trailing: Icon(LucideIcons.pencil, size: SwSize.icon, color: sw.colors.faint),
                  onTap: () => _editNote(context, ref, photo),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NoteForm extends StatefulWidget {
  const _NoteForm({required this.initial});

  final String initial;

  @override
  State<_NoteForm> createState() => _NoteFormState();
}

class _NoteFormState extends State<_NoteForm> {
  late final _note = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding:
          EdgeInsets.fromLTRB(SwSpace.gutter, 0, SwSpace.gutter, SwSpace.lg + MediaQuery.paddingOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwTextField(label: l.photoNote, controller: _note, maxLines: 3, autofocus: true),
          const SizedBox(height: SwSpace.lg),
          SwButton(label: l.actionSave, expand: true, onPressed: () => Navigator.of(context).pop(_note.text)),
        ],
      ),
    );
  }
}
