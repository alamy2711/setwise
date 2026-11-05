import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../workout/application/workout_providers.dart';
import '../../workout/domain/workout.dart';
import '../../workout/presentation/workout_sheets.dart';
import 'history_screen.dart';

/// Deleted workouts, restorable for 30 days (D8).
class TrashScreen extends ConsumerWidget {
  const TrashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final trash = ref.watch(trashProvider);
    final now = ref.watch(clockProvider).now();

    return Scaffold(
      backgroundColor: sw.colors.ground,
      body: SwScrollPage(
        title: l.trashTitle,
        leading: SwIconButton(icon: SwIcons.arrowLeft, semanticLabel: l.actionBack, onPressed: () => context.pop()),
        slivers: [
          ...trash.when(
            loading: () => [const SliverToBoxAdapter(child: SizedBox.shrink())],
            error: (e, _) => [
              SliverToBoxAdapter(child: SwGutter(top: SwSpace.lg, child: SwErrorBlock(message: l.genericError))),
            ],
            data: (sessions) => sessions.isEmpty
                ? [
                    SliverToBoxAdapter(
                      child: SwGutter(
                        top: SwSpace.lg,
                        child: SwCard(
                          padding: EdgeInsets.zero,
                          child: SwEmptyState(title: l.trashEmptyTitle, message: l.trashEmptyMessage),
                        ),
                      ),
                    ),
                  ]
                : [
                    const SliverToBoxAdapter(child: SizedBox(height: SwSpace.md)),
                    SliverList.builder(
                      itemCount: sessions.length,
                      itemBuilder: (context, i) => SwGutter(
                        bottom: SwSpace.sm,
                        child: SwCard(
                          padding: EdgeInsets.zero,
                          child: SessionSummaryRow(
                            summary: sessions[i],
                            onTap: () => _actions(context, ref, sessions[i]),
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(horizontal: SwSpace.sm, vertical: SwSpace.xs),
                              decoration: BoxDecoration(color: sw.colors.raised, borderRadius: SwRadius.fullAll),
                              child: Text(
                                l.trashDaysLeft(_daysLeft(sessions[i], now)),
                                style: sw.text.caption.copyWith(color: sw.colors.muted),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
          ),
        ],
      ),
    );
  }

  int _daysLeft(SessionSummary s, DateTime now) {
    final purgeAt = s.deletedAt!.add(const Duration(days: 30));
    return purgeAt.difference(now).inDays.clamp(0, 30);
  }

  Future<void> _actions(BuildContext context, WidgetRef ref, SessionSummary s) async {
    final l = AppLocalizations.of(context);
    final repo = ref.read(workoutRepositoryProvider);
    final action = await showActionSheet<String>(
      context,
      title: l.trashTitle,
      actions: [
        (value: 'restore', label: l.trashRestore, icon: SwIcons.undo2, destructive: false),
        (value: 'delete', label: l.trashDeleteForever, icon: SwIcons.trash2, destructive: true),
      ],
    );
    if (action == null || !context.mounted) return;
    if (action == 'restore') {
      await repo.restoreFromTrash(s.id);
      if (context.mounted) SwToast.show(context, message: l.trashRestored, tone: SwToastTone.positive);
      return;
    }
    final ok = await showSwConfirm(
      context: context,
      title: l.trashDeleteForeverTitle,
      message: l.trashDeleteForeverMessage,
      confirmLabel: l.trashDeleteForever,
      cancelLabel: l.actionCancel,
      destructive: true,
    );
    if (ok) await repo.deletePermanently(s.id);
  }
}
