import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../theme/setwise_theme.dart';
import 'body_art.dart';

/// Which sides of the figure to draw.
enum BodyMapView {
  /// The side that shows most of the highlighted muscles.
  auto,
  front,
  back,

  /// Front and back next to each other.
  both,
}

/// The anatomical figure with muscles lit up: what an exercise works, or where training went.
///
/// Give it [primary] and [secondary] muscle ids (an exercise), or [intensity] from 0 to 1 per
/// muscle (a heatmap). With [focus], the figure is cropped to the lit muscles, so a thumbnail
/// shows a chest exercise as a chest rather than a tiny whole body.
class SwBodyMap extends StatefulWidget {
  const SwBodyMap({
    super.key,
    this.primary = const {},
    this.secondary = const {},
    this.intensity = const {},
    this.view = BodyMapView.auto,
    this.focus = false,
    this.semanticLabel,
  });

  final Set<String> primary;
  final Set<String> secondary;

  /// Muscle id → 0..1. Painted from the base tone to the accent.
  final Map<String, double> intensity;
  final BodyMapView view;
  final bool focus;
  final String? semanticLabel;

  @override
  State<SwBodyMap> createState() => _SwBodyMapState();
}

class _SwBodyMapState extends State<SwBodyMap> {
  BodyArt? _art = BodyArt.loaded;

  @override
  void initState() {
    super.initState();
    if (_art == null) {
      BodyArt.ensureLoaded().then((art) {
        if (mounted) setState(() => _art = art);
      });
    }
  }

  Set<String> get _lit => {...widget.primary, ...widget.secondary, ...widget.intensity.keys};

  List<BodySide> _sides(BodyArt art) {
    switch (widget.view) {
      case BodyMapView.front:
        return const [BodySide.front];
      case BodyMapView.back:
        return const [BodySide.back];
      case BodyMapView.both:
        return const [BodySide.front, BodySide.back];
      case BodyMapView.auto:
        // The first primary muscle leads (exercises list their main muscle first); with no primary,
        // the majority of what is lit decides.
        final lead = widget.primary.isNotEmpty ? widget.primary.first : null;
        if (lead != null) return [BodyArt.homeSide(lead)];
        final lit = _lit;
        final back = lit.where((m) => BodyArt.homeSide(m) == BodySide.back).length;
        return [back * 2 > lit.length ? BodySide.back : BodySide.front];
    }
  }

  @override
  Widget build(BuildContext context) {
    final art = _art;
    final colors = context.sw.colors;
    final child = art == null
        ? const SizedBox.expand()
        : CustomPaint(
            size: Size.infinite,
            painter: _BodyPainter(
              sides: [for (final s in _sides(art)) art.side(s)],
              primary: widget.primary,
              secondary: widget.secondary,
              intensity: widget.intensity,
              focus: widget.focus,
              outline: colors.line,
              base: colors.lineStrong,
              accent: colors.accent,
            ),
          );
    return Semantics(
      image: widget.semanticLabel != null,
      label: widget.semanticLabel,
      excludeSemantics: true,
      child: child,
    );
  }
}

class _BodyPainter extends CustomPainter {
  _BodyPainter({
    required this.sides,
    required this.primary,
    required this.secondary,
    required this.intensity,
    required this.focus,
    required this.outline,
    required this.base,
    required this.accent,
  });

  final List<BodyArtSide> sides;
  final Set<String> primary;
  final Set<String> secondary;
  final Map<String, double> intensity;
  final bool focus;
  final Color outline;
  final Color base;
  final Color accent;

  Color _fill(BodyPiece p) {
    final id = p.muscleId;
    if (!p.isMuscle) return outline;
    if (id == null) return base;
    if (primary.contains(id)) return accent;
    if (secondary.contains(id)) return Color.lerp(base, accent, 0.45)!;
    final t = intensity[id];
    if (t != null && t > 0) return Color.lerp(base, accent, 0.25 + 0.75 * t.clamp(0, 1))!;
    return base;
  }

  /// The part of a side to show: the whole figure, or the lit muscles with room around them,
  /// never narrower than a third of the figure so the body still reads as a body.
  Rect _window(BodyArtSide side) {
    final full = side.viewBox;
    if (!focus) return full;
    final lit = side.boundsOf({...primary, ...secondary, ...intensity.keys});
    if (lit == null) return full;
    final minSide = full.width / 3;
    var r = lit.inflate(math.max(lit.width, lit.height) * 0.18);
    if (r.width < minSide) r = Rect.fromCenter(center: r.center, width: minSide, height: r.height);
    if (r.height < minSide) r = Rect.fromCenter(center: r.center, width: r.width, height: minSide);
    // Square-ish, so thumbnails fill their tile.
    final s = math.max(r.width, r.height);
    r = Rect.fromCenter(center: r.center, width: s, height: s);
    return r.intersect(full.inflate(s * 0.1));
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (sides.isEmpty || size.isEmpty) return;
    final slot = Size(size.width / sides.length, size.height);
    final paint = Paint()..isAntiAlias = true;
    for (var i = 0; i < sides.length; i++) {
      final side = sides[i];
      final window = _window(side);
      final scale = math.min(slot.width / window.width, slot.height / window.height);
      final dx = slot.width * i + (slot.width - window.width * scale) / 2 - window.left * scale;
      final dy = (slot.height - window.height * scale) / 2 - window.top * scale;
      canvas.save();
      canvas.clipRect(Offset(slot.width * i, 0) & slot);
      canvas.translate(dx, dy);
      canvas.scale(scale);
      for (final piece in side.pieces) {
        paint.color = _fill(piece);
        canvas.drawPath(piece.path, paint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_BodyPainter old) =>
      old.sides != sides ||
      old.primary != primary ||
      old.secondary != secondary ||
      old.intensity != intensity ||
      old.focus != focus ||
      old.base != base ||
      old.accent != accent ||
      old.outline != outline;
}
