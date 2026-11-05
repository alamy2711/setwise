import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/design_system/components/home_components.dart';
import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../exercises/presentation/exercise_thumb.dart' show categoryMuscles;
import '../../train/application/glance_providers.dart';
import '../../train/domain/glance.dart';
import '../application/template_providers.dart';
import '../domain/template.dart';
import 'template_sheets.dart';

/// The Train tab's templates: a row of cards, each with the muscles it covers, its size and a
/// start button. A box widget, so the Train screen inserts it with one sliver.
class TrainTemplatesSection extends ConsumerWidget {
  const TrainTemplatesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final templates = ref.watch(templatesProvider(false));
    final planned = ref.watch(templateExercisesProvider).value ?? const {};

    final Widget body = switch (templates) {
      AsyncData(value: final list) => SizedBox(
          height: TemplateTile.height,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: SwSpace.gutter),
            itemCount: list.length + 1,
            separatorBuilder: (_, _) => const SizedBox(width: SwSpace.md),
            itemBuilder: (context, i) => i == list.length
                ? _NewTemplateTile(label: list.isEmpty ? l.homeV2TemplateBuild : l.templateNew)
                : TemplateTile(template: list[i], exercises: planned[list[i].id] ?? const []),
          ),
        ),
      AsyncError() => SwGutter(child: SwErrorBlock(message: l.genericError)),
      _ => const SizedBox(height: TemplateTile.height),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HomeSectionTitle(
          title: l.templatesTitle,
          actionLabel: templates.value?.isNotEmpty ?? false ? l.templateTrainAll : null,
          onAction: () => context.push(Routes.templates),
        ),
        body,
      ],
    );
  }
}

/// A template's muscles as heat, by planned sets.
Map<String, double> templateHeat(List<WorkedExercise> exercises) =>
    muscleHeat(muscleSets(exercises, fallback: categoryMuscles));

/// One template as a card: the figure lit where it works, its name, how many exercises, and a
/// play button that starts it.
class TemplateTile extends ConsumerWidget {
  const TemplateTile({super.key, required this.template, required this.exercises});

  final TemplateSummary template;
  final List<WorkedExercise> exercises;

  static const double width = 164;
  static const double height = 196;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final c = sw.colors;
    final count = template.exerciseNames.length;
    return SizedBox(
      width: width,
      child: Stack(
        children: [
          Positioned.fill(
            child: SwCard(
              onTap: () => context.push(Routes.templatePath(template.id)),
              semanticLabel: '${template.name}, ${l.templateExerciseCount(count)}',
              padding: const EdgeInsets.all(SwSpace.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  HomeHeatThumb(heat: templateHeat(exercises), size: 104, width: double.infinity, color: c.raised),
                  const Spacer(),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: SwSpace.xs),
                    child: Text(
                      template.name,
                      style: sw.text.bodyStrong,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(SwSpace.xs, 0, SwSpace.xs, SwSpace.xs),
                    child: HomeStat(value: '$count', unit: l.homeV2ExercisesWord(count)),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            right: SwSpace.xs,
            bottom: SwSpace.xs,
            child: SwPressable(
              onTap: () => startFromTemplate(context, ref, id: template.id, name: template.name),
              haptic: SwHaptic.light,
              borderRadius: SwRadius.fullAll,
              semanticLabel: l.templateStartNamed(template.name),
              pressedScale: 0.9,
              child: SizedBox.square(
                dimension: 52,
                child: Center(
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(color: c.accent, shape: BoxShape.circle),
                    alignment: Alignment.center,
                    child: SwIcon(SwIcons.play, size: 20, color: c.onAccent),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NewTemplateTile extends ConsumerWidget {
  const _NewTemplateTile({required this.label});

  final String label;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sw = context.sw;
    final c = sw.colors;
    return SizedBox(
      width: 120,
      child: SwPressable(
        onTap: () => context.push(Routes.templates),
        borderRadius: SwRadius.lgAll,
        semanticLabel: label,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: SwRadius.lgAll,
            border: Border.all(color: c.lineStrong, width: 1.5),
          ),
          padding: const EdgeInsets.all(SwSpace.md),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              HomeIconBadge(icon: SwIcons.plus, size: 44, color: c.accent, background: c.accentSoft),
              const SizedBox(height: SwSpace.sm),
              Text(label, style: sw.text.label.copyWith(color: c.muted), textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}
