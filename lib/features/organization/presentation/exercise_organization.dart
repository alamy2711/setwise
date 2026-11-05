import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/organization_providers.dart';
import '../domain/organization.dart';
import 'organization_sheets.dart';

/// The exercise's tags as chips, and "Add tag". Any chip opens the tag sheet.
class ExerciseTagsSection extends ConsumerWidget {
  const ExerciseTagsSection({super.key, required this.exerciseId});

  final String exerciseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final tags = ref.watch(tagsOfProvider(exerciseId)).value ?? const <ExerciseTag>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwSectionHeader(title: l.tagsTitle),
        SwGutter(
          child: Wrap(
            spacing: SwSpace.sm,
            children: [
              for (final t in tags)
                SwChip(
                  label: t.name,
                  icon: SwIcons.tags,
                  selected: false,
                  onChanged: (_) => showTagSheet(context, exerciseId),
                ),
              SwChip(
                label: l.tagAdd,
                icon: SwIcons.plus,
                selected: false,
                onChanged: (_) => showTagSheet(context, exerciseId),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The collections the exercise is in, as chips that open them, and "Add to collection".
class ExerciseCollectionsSection extends ConsumerWidget {
  const ExerciseCollectionsSection({super.key, required this.exerciseId});

  final String exerciseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final all = ref.watch(collectionsProvider).value ?? const <ExerciseCollection>[];
    final mine = ref.watch(collectionsOfProvider(exerciseId)).value ?? const <String>{};
    final inThem = [
      for (final c in all)
        if (mine.contains(c.id)) c
    ];
    void add() => showAddToCollectionSheet(context, ref.read(organizationRepositoryProvider), exerciseId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwSectionHeader(title: l.collectionsTitle),
        SwGutter(
          child: Wrap(
            spacing: SwSpace.sm,
            children: [
              for (final c in inThem)
                SwChip(
                  label: c.name,
                  icon: SwIcons.libraryBig,
                  selected: false,
                  onChanged: (_) => context.push<void>(Routes.collectionPath(c.id)),
                ),
              SwChip(label: l.collectionAddTo, icon: SwIcons.folderPlus, selected: false, onChanged: (_) => add()),
            ],
          ),
        ),
      ],
    );
  }
}
