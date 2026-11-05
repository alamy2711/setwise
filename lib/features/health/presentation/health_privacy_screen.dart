import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/router.dart';
import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';

/// What Setwise reads from and writes to Health Connect, and why (`/health/privacy`). Health
/// Connect opens it from its permissions screen (the rationale intent), so it can be the first
/// route: back then goes to Train.
class HealthPrivacyScreen extends StatelessWidget {
  const HealthPrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;

    Widget item(String title, String text) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: sw.text.subheading),
            const SizedBox(height: SwSpace.xxs),
            Text(text, style: sw.text.body.copyWith(color: sw.colors.muted)),
          ],
        );

    return Scaffold(
      backgroundColor: sw.colors.ground,
      body: SwScrollPage(
        title: l.healthPrivacyTitle,
        leading: SwIconButton(
          icon: LucideIcons.arrowLeft,
          semanticLabel: l.actionBack,
          onPressed: () => context.canPop() ? context.pop() : context.go(Routes.train),
        ),
        slivers: [
          SliverToBoxAdapter(
            child: SwGutter(
              top: SwSpace.sm,
              child: SwCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: SwSpace.lg,
                  children: [
                    item(l.healthPrivacyReadsTitle, l.healthPrivacyReads),
                    item(l.healthPrivacyWritesTitle, l.healthPrivacyWrites),
                    item(l.healthPrivacyWhereTitle, l.healthPrivacyWhere),
                    item(l.healthPrivacyRevokeTitle, l.healthPrivacyRevoke),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
