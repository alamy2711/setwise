import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/l10n/labels.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../workout/presentation/workout_format.dart';
import '../../workout/presentation/workout_sheets.dart';
import '../application/body_providers.dart';
import '../data/photo_store.dart';
import '../domain/body.dart';
import '../domain/photo_picker.dart';

/// "Photo, 2 Mar, front" for screen readers.
String photoSemantics(ProgressPhoto p, DateTime now, AppLocalizations l) {
  final date = formatShortDateStart(p.takenAt, now, l);
  return p.pose == null ? l.photoSemantics(date) : l.photoSemanticsPose(date, p.pose!.label(l));
}

/// Asks for camera or gallery, then adds the photo and opens it, so a pose can be set straight
/// away. Shows a toast when the photo can't be added.
Future<void> addPhotoFlow(BuildContext context, WidgetRef ref) async {
  final l = AppLocalizations.of(context);
  final actions = ref.read(photoActionsProvider);
  if (!actions.available) {
    SwToast.show(context, message: l.photoUnavailable, tone: SwToastTone.negative);
    return;
  }
  final source = await showActionSheet<PhotoSource>(
    context,
    title: l.photoSourceTitle,
    actions: [
      (value: PhotoSource.camera, label: l.photoSourceCamera, icon: SwIcons.camera, destructive: false),
      (value: PhotoSource.gallery, label: l.photoSourceGallery, icon: SwIcons.images, destructive: false),
    ],
  );
  if (source == null) return;
  String? id;
  try {
    id = await actions.add(source);
  } catch (_) {
    if (context.mounted) SwToast.show(context, message: l.photoAddFailed, tone: SwToastTone.negative);
    return;
  }
  if (id != null && context.mounted) await context.push(Routes.bodyPhotoPath(id));
}

/// Stands in for an image whose file is gone: a restore without photos, or a file removed by hand.
class PhotoMissing extends StatelessWidget {
  const PhotoMissing({super.key, this.compact = false});

  /// Icon only, for thumbnails; the label is still read out.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    return Semantics(
      label: l.photoMissing,
      child: ExcludeSemantics(
        child: ColoredBox(
          color: sw.colors.raised,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(SwSpace.sm),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SwIcon(SwIcons.imageOff, size: SwSize.icon, color: sw.colors.faint),
                  if (!compact) ...[
                    const SizedBox(height: SwSpace.xs),
                    Text(l.photoMissing,
                        textAlign: TextAlign.center, style: sw.text.caption.copyWith(color: sw.colors.muted)),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A photo's image from the photo folder, decoded at the size it is shown ([cacheWidth]).
class PhotoImage extends ConsumerWidget {
  const PhotoImage({super.key, required this.photo, this.fit = BoxFit.cover, this.compact = false, this.decodeWidth});

  final ProgressPhoto photo;
  final BoxFit fit;
  final bool compact;

  /// Logical width to decode at; null decodes at the laid-out width.
  final double? decodeWidth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(photoStoreProvider);
    if (store == null || !PhotoStore.isSafeName(photo.fileName)) return PhotoMissing(compact: compact);
    return LayoutBuilder(
      builder: (context, c) {
        final w = decodeWidth ?? (c.maxWidth.isFinite ? c.maxWidth : 400);
        return Image.file(
          store.file(photo.fileName),
          fit: fit,
          width: double.infinity,
          height: double.infinity,
          cacheWidth: (w * MediaQuery.devicePixelRatioOf(context)).round().clamp(64, 2048),
          gaplessPlayback: true,
          excludeFromSemantics: true,
          errorBuilder: (_, _, _) => PhotoMissing(compact: compact),
        );
      },
    );
  }
}

/// A square thumbnail that opens the photo.
class PhotoThumb extends ConsumerWidget {
  const PhotoThumb({super.key, required this.photo, this.onTap, this.selected, this.aspectRatio = 1});

  final ProgressPhoto photo;
  final VoidCallback? onTap;
  final bool? selected;

  /// Width over height; 3 / 4 shows a standing figure whole.
  final double aspectRatio;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final now = ref.watch(clockProvider).now();
    return SwPressable(
      onTap: onTap ?? () => context.push(Routes.bodyPhotoPath(photo.id)),
      borderRadius: SwRadius.mdAll,
      pressedScale: 0.98,
      selected: selected,
      semanticLabel: photoSemantics(photo, now, l),
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            borderRadius: SwRadius.mdAll,
            border: selected == true ? Border.all(color: sw.colors.ink, width: 3) : null,
          ),
          child: ClipRRect(borderRadius: SwRadius.mdAll, child: PhotoImage(photo: photo, compact: true)),
        ),
      ),
    );
  }
}

/// Thumbnails in rows of three.
class PhotoGrid extends StatelessWidget {
  const PhotoGrid({super.key, required this.photos, this.onTap, this.selectedId, this.captions = false});

  final List<ProgressPhoto> photos;
  final ValueChanged<ProgressPhoto>? onTap;
  final String? selectedId;

  /// Shows each photo's date under it.
  final bool captions;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        const columns = 3;
        final w = (c.maxWidth - SwSpace.sm * (columns - 1)) / columns;
        return Wrap(
          spacing: SwSpace.sm,
          runSpacing: SwSpace.sm,
          children: [
            for (final p in photos)
              SizedBox(
                width: w,
                child: captions ? _Captioned(photo: p, onTap: onTap, selectedId: selectedId) : _thumb(p),
              ),
          ],
        );
      },
    );
  }

  Widget _thumb(ProgressPhoto p) => PhotoThumb(
        photo: p,
        onTap: onTap == null ? null : () => onTap!(p),
        selected: selectedId == null ? null : p.id == selectedId,
      );
}

class _Captioned extends ConsumerWidget {
  const _Captioned({required this.photo, this.onTap, this.selectedId});

  final ProgressPhoto photo;
  final ValueChanged<ProgressPhoto>? onTap;
  final String? selectedId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final now = ref.watch(clockProvider).now();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PhotoThumb(
          photo: photo,
          onTap: onTap == null ? null : () => onTap!(photo),
          selected: selectedId == null ? null : photo.id == selectedId,
        ),
        const SizedBox(height: SwSpace.xs),
        ExcludeSemantics(
          child: Text(
            [formatShortDateStart(photo.takenAt, now, l), if (photo.pose != null) photo.pose!.label(l)].join(' · '),
            style: sw.text.caption.copyWith(color: sw.colors.muted),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
