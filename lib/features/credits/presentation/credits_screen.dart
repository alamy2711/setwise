import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/database/database_providers.dart';
import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';

/// The bundled dataset's attribution, as stored by the seeder (`dataset_meta`).
class DatasetCredits {
  const DatasetCredits({this.version, this.sourceName, this.sourceUrl, this.notice});

  final String? version;
  final String? sourceName;
  final String? sourceUrl;
  final String? notice;
}

final datasetCreditsProvider = StreamProvider<DatasetCredits>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return db.select(db.datasetMeta).watch().map((rows) {
    final m = {for (final r in rows) r.key: r.value};
    return DatasetCredits(
      version: m['version'],
      sourceName: m['source_name'],
      sourceUrl: m['source_url'],
      notice: m['notice'],
    );
  });
});

/// Credits: the exercise data's licence (CC-BY-SA, per entry), the typeface, package licences.
class CreditsScreen extends ConsumerWidget {
  const CreditsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final credits = ref.watch(datasetCreditsProvider).value;
    final muted = sw.text.caption.copyWith(color: sw.colors.muted);

    Widget block(String title, List<Widget> children) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SwSectionHeader(title: title),
            SwGutter(
              child: SwCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < children.length; i++) ...[
                      if (i > 0) const SizedBox(height: SwSpace.sm),
                      children[i],
                    ],
                  ],
                ),
              ),
            ),
          ],
        );

    return Scaffold(
      backgroundColor: sw.colors.ground,
      body: SwScrollPage(
        title: l.creditsTitle,
        leading: SwIconButton(icon: SwIcons.arrowLeft, semanticLabel: l.actionBack, onPressed: () => context.pop()),
        slivers: [
          SliverList.list(
            children: [
              block(l.creditsDatasetSection, [
                if (credits?.notice == null)
                  Text(l.creditsDatasetMissing, style: sw.text.body)
                else ...[
                  SelectableText(credits!.notice!, style: sw.text.body),
                  Text(l.creditsDatasetPerEntry, style: muted),
                  if (credits.sourceUrl != null) SelectableText(l.creditsSource(credits.sourceUrl!), style: muted),
                  if (credits.version != null) Text(credits.version!, style: sw.text.numberS.copyWith(color: sw.colors.faint)),
                ],
              ]),
              block(l.creditsFontSection, [Text(l.creditsFontBody, style: sw.text.body)]),
              block(l.creditsArtSection, [Text(l.creditsArtBody, style: sw.text.body)]),
              SwSectionHeader(title: l.creditsPackages),
              SwGutter(
                child: SwCard(
                  padding: const EdgeInsets.symmetric(vertical: SwSpace.xs),
                  child: SwListRow(
                    title: l.creditsPackages,
                    subtitle: l.creditsPackagesHelp,
                    trailing: SwIcon(SwIcons.chevronRight, size: SwSize.icon, color: sw.colors.faint),
                    onTap: () => showLicensePage(context: context, applicationName: l.appName),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
