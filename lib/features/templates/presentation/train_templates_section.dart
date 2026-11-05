import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/router.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/template_providers.dart';
import 'template_sheets.dart';

/// The Train tab's templates: a compact list, each with a start button. A box widget, so the
/// Train screen inserts it with one sliver.
class TrainTemplatesSection extends ConsumerWidget {
  const TrainTemplatesSection({super.key});

  /// More than this and the rest are behind "All".
  static const maxRows = 5;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final templates = ref.watch(templatesProvider(false));
    final now = ref.watch(clockProvider).now();
    final chevron = Icon(LucideIcons.chevronRight, size: SwSize.icon, color: sw.colors.faint);

    final Widget body = switch (templates) {
      AsyncData(value: final list) when list.isEmpty => SwListRow(
          title: l.templateTrainEmpty,
          trailing: chevron,
          onTap: () => context.push(Routes.templates),
        ),
      AsyncData(value: final list) => Column(
          children: [
            for (var i = 0; i < list.length && i < maxRows; i++) ...[
              if (i > 0) const SwDivider(),
              SwListRow(
                title: list[i].name,
                subtitle: templateMeta(list[i], now, l, short: true),
                padding: const EdgeInsets.fromLTRB(SwSpace.lg, SwSpace.md, SwSpace.xs, SwSpace.md),
                trailing: SwIconButton(
                  icon: LucideIcons.play,
                  semanticLabel: l.templateStartNamed(list[i].name),
                  onPressed: () => startFromTemplate(context, ref, id: list[i].id, name: list[i].name),
                ),
                onTap: () => context.push(Routes.templatePath(list[i].id)),
              ),
            ],
          ],
        ),
      AsyncError() => SwErrorBlock(message: l.genericError),
      _ => const SizedBox(height: SwSize.setRow),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwSectionHeader(
          title: l.templatesTitle,
          actionLabel: templates.value?.isNotEmpty ?? false ? l.templateTrainAll : null,
          onAction: () => context.push(Routes.templates),
        ),
        SwGutter(child: SwCard(padding: EdgeInsets.zero, child: body)),
      ],
    );
  }
}
