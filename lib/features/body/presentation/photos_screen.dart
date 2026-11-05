import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/router.dart';
import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/body_providers.dart';
import 'photo_widgets.dart';

/// Every progress photo, newest first, with its date and pose.
class PhotosScreen extends ConsumerWidget {
  const PhotosScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final photos = ref.watch(progressPhotosProvider);
    final count = photos.value?.length ?? 0;

    return Scaffold(
      backgroundColor: sw.colors.ground,
      body: SwScrollPage(
        title: l.photoAll,
        leading: SwIconButton(icon: LucideIcons.arrowLeft, semanticLabel: l.actionBack, onPressed: () => context.pop()),
        actions: [
          if (count >= 2)
            SwIconButton(
              icon: LucideIcons.columns2,
              semanticLabel: l.photoCompare,
              onPressed: () => context.push(Routes.bodyCompare),
            ),
          SwIconButton(icon: LucideIcons.plus, semanticLabel: l.photoAdd, onPressed: () => addPhotoFlow(context, ref)),
          const SizedBox(width: SwSpace.xs),
        ],
        slivers: [
          SliverToBoxAdapter(
            child: SwGutter(
              top: SwSpace.lg,
              child: switch (photos) {
                AsyncData(value: final list) when list.isEmpty => SwCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l.photoEmpty, style: sw.text.body.copyWith(color: sw.colors.muted)),
                        const SizedBox(height: SwSpace.md),
                        SwButton(
                          label: l.photoAdd,
                          icon: LucideIcons.camera,
                          variant: SwButtonVariant.secondary,
                          size: SwButtonSize.compact,
                          onPressed: () => addPhotoFlow(context, ref),
                        ),
                      ],
                    ),
                  ),
                AsyncData(value: final list) => PhotoGrid(photos: list, captions: true),
                AsyncError() => SwErrorBlock(message: l.genericError),
                _ => Semantics(label: l.loadingLabel, child: const SwSkeleton(width: double.infinity, height: 240)),
              },
            ),
          ),
        ],
      ),
    );
  }
}
