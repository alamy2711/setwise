import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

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
                SwChip(label: t.name, selected: false, onChanged: (_) => showTagSheet(context, exerciseId)),
              SwChip(
                label: l.tagAdd,
                icon: LucideIcons.plus,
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

/// The collections the exercise is in, and "Add to collection".
class ExerciseCollectionsSection extends ConsumerWidget {
  const ExerciseCollectionsSection({super.key, required this.exerciseId});

  final String exerciseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final all = ref.watch(collectionsProvider).value ?? const <ExerciseCollection>[];
    final mine = ref.watch(collectionsOfProvider(exerciseId)).value ?? const <String>{};
    final inThem = [
      for (final c in all)
        if (mine.contains(c.id)) c
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwSectionHeader(
          title: l.collectionsTitle,
          actionLabel: l.collectionAddTo,
          onAction: () => showAddToCollectionSheet(context, ref.read(organizationRepositoryProvider), exerciseId),
        ),
        SwGutter(
          child: SwCard(
            padding:
                inThem.isEmpty ? const EdgeInsets.all(SwSpace.lg) : const EdgeInsets.symmetric(vertical: SwSpace.xs),
            child: inThem.isEmpty
                ? Text(l.collectionNoneForExercise, style: sw.text.body.copyWith(color: sw.colors.muted))
                : Column(
                    children: [
                      for (var i = 0; i < inThem.length; i++) ...[
                        if (i > 0) const SwDivider(),
                        SwListRow(
                          title: inThem[i].name,
                          subtitle: l.collectionCount(inThem[i].count),
                          trailing: Icon(LucideIcons.chevronRight, size: SwSize.icon, color: sw.colors.faint),
                          onTap: () => context.push<void>(Routes.collectionPath(inThem[i].id)),
                        ),
                      ],
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}
