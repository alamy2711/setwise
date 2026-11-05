import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/l10n/labels.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../workout/presentation/workout_format.dart';
import '../application/body_providers.dart';
import '../domain/body.dart';
import '../domain/photo_picker.dart';
import 'photo_widgets.dart';

enum _Mode { sideBySide, slider }

/// "3 weeks apart", or days under a week.
String photoGap(ProgressPhoto a, ProgressPhoto b, AppLocalizations l) {
  final days = DateUtils.dateOnly(b.takenAt).difference(DateUtils.dateOnly(a.takenAt)).inDays.abs();
  return days >= 7 ? l.photoWeeksApart(days ~/ 7) : l.photoDaysApart(days);
}

/// Two photos, side by side or one over the other with a divider to drag. Starts with the oldest
/// and newest of one pose (see [defaultComparePair]).
class CompareScreen extends ConsumerStatefulWidget {
  const CompareScreen({super.key});

  @override
  ConsumerState<CompareScreen> createState() => _CompareScreenState();
}

class _CompareScreenState extends ConsumerState<CompareScreen> {
  String? _beforeId;
  String? _afterId;
  _Mode _mode = _Mode.sideBySide;

  Future<void> _pick(List<ProgressPhoto> photos, {required bool before, required String currentId}) async {
    final l = AppLocalizations.of(context);
    final id = await showSwSheet<String>(
      context: context,
      title: before ? l.photoCompareBefore : l.photoCompareAfter,
      expand: true,
      builder: (context) => SingleChildScrollView(
        padding:
            EdgeInsets.fromLTRB(SwSpace.gutter, 0, SwSpace.gutter, SwSpace.lg + MediaQuery.paddingOf(context).bottom),
        child: PhotoGrid(
            photos: photos, captions: true, selectedId: currentId, onTap: (p) => Navigator.of(context).pop(p.id)),
      ),
    );
    if (id == null || !mounted) return;
    setState(() => before ? _beforeId = id : _afterId = id);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final photos = ref.watch(progressPhotosProvider);
    final now = ref.watch(clockProvider).now();
    final list = photos.value ?? const <ProgressPhoto>[];
    final pair = defaultComparePair(list);
    ProgressPhoto? find(String? id) => id == null ? null : list.where((p) => p.id == id).firstOrNull;
    final before = find(_beforeId) ?? pair?.$1;
    final after = find(_afterId) ?? pair?.$2;

    final slivers = <Widget>[];
    if (photos.hasValue && (before == null || after == null)) {
      slivers.add(SliverToBoxAdapter(
        child: SwGutter(
          top: SwSpace.lg,
          child: SwCard(child: Text(l.photoCompareNeedTwo, style: sw.text.body.copyWith(color: sw.colors.muted))),
        ),
      ));
    } else if (before != null && after != null) {
      String caption(ProgressPhoto p) =>
          [formatShortDateStart(p.takenAt, now, l), if (p.pose != null) p.pose!.label(l)].join(' · ');
      slivers.addAll([
        SliverToBoxAdapter(
          child: SwGutter(
            top: SwSpace.sm,
            child: SwSegmented<_Mode>(
              segments: [(_Mode.sideBySide, l.photoCompareSideBySide), (_Mode.slider, l.photoCompareSlider)],
              value: _mode,
              onChanged: (m) => setState(() => _mode = m),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SwGutter(
            top: SwSpace.md,
            child: Text(photoGap(before, after, l), style: sw.text.label.copyWith(color: sw.colors.muted)),
          ),
        ),
        SliverToBoxAdapter(
          child: SwGutter(
            top: SwSpace.sm,
            child: _mode == _Mode.sideBySide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _Side(photo: before, label: l.photoCompareBefore, caption: caption(before))),
                      const SizedBox(width: SwSpace.sm),
                      Expanded(child: _Side(photo: after, label: l.photoCompareAfter, caption: caption(after))),
                    ],
                  )
                : _Slider(before: before, after: after),
          ),
        ),
        SliverToBoxAdapter(
          child: SwGutter(
            top: SwSpace.lg,
            child: SwCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  SwListRow(
                    title: l.photoCompareBefore,
                    subtitle: caption(before),
                    trailing: Icon(LucideIcons.chevronRight, size: SwSize.icon, color: sw.colors.faint),
                    onTap: () => _pick(list, before: true, currentId: before.id),
                  ),
                  const SwDivider(),
                  SwListRow(
                    title: l.photoCompareAfter,
                    subtitle: caption(after),
                    trailing: Icon(LucideIcons.chevronRight, size: SwSize.icon, color: sw.colors.faint),
                    onTap: () => _pick(list, before: false, currentId: after.id),
                  ),
                ],
              ),
            ),
          ),
        ),
      ]);
    }

    return Scaffold(
      backgroundColor: sw.colors.ground,
      body: SwScrollPage(
        title: l.photoCompareTitle,
        leading: SwIconButton(icon: LucideIcons.arrowLeft, semanticLabel: l.actionBack, onPressed: () => context.pop()),
        slivers: slivers,
      ),
    );
  }
}

class _Side extends StatelessWidget {
  const _Side({required this.photo, required this.label, required this.caption});

  final ProgressPhoto photo;
  final String label;
  final String caption;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    return Semantics(
      container: true,
      image: true,
      label: '$label, $caption',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: SwRadius.mdAll,
              child: AspectRatio(
                aspectRatio: 3 / 4,
                child: ColoredBox(color: sw.colors.raised, child: PhotoImage(photo: photo)),
              ),
            ),
            const SizedBox(height: SwSpace.xs),
            Text(label, style: sw.text.label),
            Text(caption, style: sw.text.caption.copyWith(color: sw.colors.muted)),
          ],
        ),
      ),
    );
  }
}

class _StepIntent extends Intent {
  const _StepIntent(this.direction);

  final int direction;
}

/// The newer photo with the older one laid over its left part, up to a divider that can be
/// dragged, nudged with the arrow keys, or moved with a screen reader's adjust gestures.
class _Slider extends StatefulWidget {
  const _Slider({required this.before, required this.after});

  final ProgressPhoto before;
  final ProgressPhoto after;

  @override
  State<_Slider> createState() => _SliderState();
}

class _SliderState extends State<_Slider> {
  static const _step = 0.05;
  double _position = 0.5;
  bool _focused = false;

  void _set(double v) => setState(() => _position = v.clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final percent = NumberFormat.percentPattern(l.localeName);
    String value(double v) => l.photoDividerValue(percent.format(v.clamp(0.0, 1.0)));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          slider: true,
          label: l.photoDividerLabel,
          value: value(_position),
          increasedValue: value(_position + _step),
          decreasedValue: value(_position - _step),
          onIncrease: () => _set(_position + _step),
          onDecrease: () => _set(_position - _step),
          child: FocusableActionDetector(
            onShowFocusHighlight: (v) => setState(() => _focused = v),
            shortcuts: const {
              SingleActivator(LogicalKeyboardKey.arrowLeft): _StepIntent(-1),
              SingleActivator(LogicalKeyboardKey.arrowRight): _StepIntent(1),
            },
            actions: {
              _StepIntent: CallbackAction<_StepIntent>(onInvoke: (i) {
                _set(_position + _step * i.direction);
                return null;
              }),
            },
            child: LayoutBuilder(
              builder: (context, c) {
                final w = c.maxWidth;
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (d) => _set(d.localPosition.dx / w),
                  onHorizontalDragUpdate: (d) => _set(d.localPosition.dx / w),
                  child: ExcludeSemantics(
                    child: DecoratedBox(
                      position: DecorationPosition.foreground,
                      decoration: BoxDecoration(
                        borderRadius: SwRadius.mdAll,
                        border: Border.all(
                            color: _focused ? sw.colors.accent : const Color(0x00000000), width: SwSize.focusRing),
                      ),
                      child: ClipRRect(
                        borderRadius: SwRadius.mdAll,
                        child: AspectRatio(
                          aspectRatio: 3 / 4,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              ColoredBox(
                                  color: sw.colors.raised, child: PhotoImage(photo: widget.after, decodeWidth: w)),
                              ClipRect(
                                clipper: _LeftClip(_position),
                                child: ColoredBox(
                                    color: sw.colors.raised, child: PhotoImage(photo: widget.before, decodeWidth: w)),
                              ),
                              Positioned(
                                left: w * _position - 1,
                                top: 0,
                                bottom: 0,
                                width: 2,
                                child: ColoredBox(color: sw.colors.surface),
                              ),
                              Positioned(
                                left: w * _position - SwSize.touch / 2,
                                top: 0,
                                bottom: 0,
                                width: SwSize.touch,
                                child: Center(
                                  child: Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(color: sw.colors.surface, borderRadius: SwRadius.fullAll),
                                    child: Icon(LucideIcons.chevronsLeftRight,
                                        size: SwSize.iconSmall, color: sw.colors.ink),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: SwSpace.xs),
        ExcludeSemantics(
          child: Row(
            children: [
              Expanded(child: Text(l.photoCompareBefore, style: sw.text.label)),
              Text(l.photoCompareAfter, style: sw.text.label),
            ],
          ),
        ),
      ],
    );
  }
}

class _LeftClip extends CustomClipper<Rect> {
  const _LeftClip(this.fraction);

  final double fraction;

  @override
  Rect getClip(Size size) => Rect.fromLTWH(0, 0, size.width * fraction, size.height);

  @override
  bool shouldReclip(_LeftClip old) => old.fraction != fraction;
}
