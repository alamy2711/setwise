import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/setwise_theme.dart';
import '../tokens/metrics.dart';
import 'button.dart';
import 'pressable.dart';

/// Opens a Setwise bottom sheet. Uses the framework's modal route (drag-to-dismiss, back handling,
/// accessibility) with Setwise styling.
Future<T?> showSwSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  String? title,
  bool expand = false,
  bool isDismissible = true,
}) {
  final sw = context.sw;
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: isDismissible,
    enableDrag: isDismissible,
    backgroundColor: sw.colors.surface,
    barrierColor: sw.colors.scrim,
    elevation: 0,
    shape: const RoundedRectangleBorder(borderRadius: SwRadius.sheetTop),
    clipBehavior: Clip.antiAlias,
    builder: (context) => _SwSheetFrame(title: title, expand: expand, child: builder(context)),
  );
}

class _SwSheetFrame extends StatelessWidget {
  const _SwSheetFrame({required this.child, this.title, this.expand = false});

  final Widget child;
  final String? title;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final media = MediaQuery.of(context);
    final content = Column(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: SwSpace.sm),
        Center(
          child: Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(color: sw.colors.lineStrong, borderRadius: SwRadius.fullAll),
          ),
        ),
        if (title != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(SwSpace.gutter, SwSpace.lg, SwSpace.gutter, SwSpace.sm),
            child: Semantics(header: true, child: Text(title!, style: sw.text.heading)),
          )
        else
          const SizedBox(height: SwSpace.sm),
        if (expand) Expanded(child: child) else Flexible(child: child),
      ],
    );
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: expand ? SizedBox(height: media.size.height * 0.92, child: content) : content,
    );
  }
}

/// A confirmation dialog. Returns true when confirmed. Destructive confirmations use the negative
/// colour and never default focus to the destructive button.
Future<bool> showSwConfirm({
  required BuildContext context,
  required String title,
  required String message,
  required String confirmLabel,
  required String cancelLabel,
  bool destructive = false,
}) async {
  final result = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: cancelLabel,
    barrierColor: context.sw.colors.scrim,
    transitionDuration: SwMotion.duration(context, SwMotion.base),
    pageBuilder: (context, _, _) => _SwDialog(
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      cancelLabel: cancelLabel,
      destructive: destructive,
    ),
    transitionBuilder: (context, animation, _, child) {
      final curved = CurvedAnimation(parent: animation, curve: SwMotion.emphasized);
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(scale: Tween(begin: 0.96, end: 1.0).animate(curved), child: child),
      );
    },
  );
  return result ?? false;
}

class _SwDialog extends StatelessWidget {
  const _SwDialog({
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.destructive,
  });

  final String title;
  final String message;
  final String confirmLabel;
  final String cancelLabel;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(SwSpace.xxl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Material(
            type: MaterialType.transparency,
            child: Semantics(
              scopesRoute: true,
              namesRoute: true,
              explicitChildNodes: true,
              label: title,
              child: Container(
                padding: const EdgeInsets.fromLTRB(SwSpace.xxl, SwSpace.xxl, SwSpace.xxl, SwSpace.lg),
                decoration: BoxDecoration(
                  color: sw.colors.surface,
                  borderRadius: SwRadius.lgAll,
                  boxShadow: sw.floatingShadow,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: sw.text.heading),
                    const SizedBox(height: SwSpace.sm),
                    Text(message, style: sw.text.body.copyWith(color: sw.colors.muted)),
                    const SizedBox(height: SwSpace.xl),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        SwButton(
                          label: cancelLabel,
                          variant: SwButtonVariant.ghost,
                          size: SwButtonSize.compact,
                          onPressed: () => Navigator.of(context).pop(false),
                        ),
                        const SizedBox(width: SwSpace.sm),
                        SwButton(
                          label: confirmLabel,
                          variant: destructive ? SwButtonVariant.destructive : SwButtonVariant.primary,
                          size: SwButtonSize.compact,
                          onPressed: () => Navigator.of(context).pop(true),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum SwToastTone { neutral, positive, negative }

/// In-app notifications. One toast at a time, shown above the bottom navigation, announced to
/// screen readers. Use [actionLabel] + [onAction] for Undo.
abstract final class SwToast {
  static OverlayEntry? _entry;
  static Timer? _timer;

  static void show(
    BuildContext context, {
    required String message,
    String? actionLabel,
    VoidCallback? onAction,
    SwToastTone tone = SwToastTone.neutral,
    Duration duration = const Duration(seconds: 4),
  }) {
    dismiss();
    final overlay = Overlay.of(context, rootOverlay: true);
    final sw = context.sw;
    final direction = Directionality.of(context);
    SemanticsService.sendAnnouncement(View.of(context), message, direction);
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (context) => _ToastView(
        theme: sw,
        message: message,
        actionLabel: actionLabel,
        tone: tone,
        onAction: onAction == null
            ? null
            : () {
                dismiss();
                onAction();
              },
        onDismiss: dismiss,
      ),
    );
    _entry = entry;
    overlay.insert(entry);
    _timer = Timer(duration, dismiss);
  }

  static void dismiss() {
    _timer?.cancel();
    _timer = null;
    _entry?.remove();
    _entry = null;
  }
}

class _ToastView extends StatefulWidget {
  const _ToastView({
    required this.theme,
    required this.message,
    required this.tone,
    required this.onDismiss,
    this.actionLabel,
    this.onAction,
  });

  final SetwiseTheme theme;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback onDismiss;
  final SwToastTone tone;

  @override
  State<_ToastView> createState() => _ToastViewState();
}

class _ToastViewState extends State<_ToastView> with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: SwMotion.base)..forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sw = widget.theme;
    final c = sw.colors;
    // Inverse surface: ink background, ground-coloured text.
    final bg = c.ink;
    final fg = c.ground;
    final dot = switch (widget.tone) {
      SwToastTone.neutral => null,
      SwToastTone.positive => c.positive,
      SwToastTone.negative => c.negative,
    };
    final curved = CurvedAnimation(parent: _c, curve: SwMotion.emphasized);
    final bottom = MediaQuery.of(context).padding.bottom + SwSize.navBar + SwSpace.md;
    return Positioned(
      left: SwSpace.gutter,
      right: SwSpace.gutter,
      bottom: bottom,
      child: FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, 0.3), end: Offset.zero).animate(curved),
          child: Dismissible(
            key: const ValueKey('sw-toast'),
            direction: DismissDirection.down,
            onDismissed: (_) => widget.onDismiss(),
            child: Material(
              type: MaterialType.transparency,
              child: Container(
                constraints: const BoxConstraints(minHeight: SwSize.button),
                padding: const EdgeInsets.only(left: SwSpace.lg, right: SwSpace.xs),
                decoration: BoxDecoration(color: bg, borderRadius: SwRadius.mdAll, boxShadow: sw.floatingShadow),
                child: Row(
                  children: [
                    if (dot != null) ...[
                      Icon(
                        widget.tone == SwToastTone.positive ? LucideIcons.check : LucideIcons.circleAlert,
                        size: SwSize.iconSmall,
                        color: dot,
                      ),
                      const SizedBox(width: SwSpace.sm),
                    ],
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: SwSpace.md),
                        child: Text(widget.message, style: sw.text.body.copyWith(color: fg)),
                      ),
                    ),
                    if (widget.actionLabel != null)
                      SwPressable(
                        onTap: widget.onAction,
                        borderRadius: SwRadius.smAll,
                        semanticLabel: widget.actionLabel,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: SwSize.touch, minWidth: SwSize.touch),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: SwSpace.md),
                            child: Center(
                              widthFactor: 1,
                              child: Text(
                                widget.actionLabel!,
                                style: sw.text.label.copyWith(color: c.accentOnInverse),
                              ),
                            ),
                          ),
                        ),
                      )
                    else
                      const SizedBox(width: SwSpace.md),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
