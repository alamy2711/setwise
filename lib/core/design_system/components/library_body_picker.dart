import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../body/body_art.dart';
import '../body/body_map.dart';
import '../components/pressable.dart';

/// The figure, front and back, as a control: tap a muscle to toggle it.
///
/// Draws an [SwBodyMap] with [primary] and [secondary] lit and finds the muscle under the finger
/// in the same art. A tap that misses every muscle goes to the nearest one within reach, so the
/// small ones (neck, forearms, adductors) stay easy to hit. Each muscle in [muscles] is also a
/// semantics button named by [labelOf], placed on the muscle, for screen readers and tests.
class SwBodyPicker extends StatefulWidget {
  const SwBodyPicker({
    super.key,
    required this.muscles,
    required this.labelOf,
    required this.onToggle,
    this.primary = const {},
    this.secondary = const {},
    this.enabled = true,
  });

  /// The muscle ids that can be chosen, in the order screen readers visit them.
  final List<String> muscles;
  final String Function(String muscleId) labelOf;
  final ValueChanged<String> onToggle;
  final Set<String> primary;
  final Set<String> secondary;
  final bool enabled;

  @override
  State<SwBodyPicker> createState() => _SwBodyPickerState();
}

class _SwBodyPickerState extends State<SwBodyPicker> {
  BodyArt? _art = BodyArt.loaded;

  static const _sides = [BodySide.front, BodySide.back];

  /// How far from a muscle, in logical pixels, a tap still counts for it.
  static const _reach = 22.0;

  @override
  void initState() {
    super.initState();
    if (_art == null) {
      BodyArt.ensureLoaded().then((art) {
        if (mounted) setState(() => _art = art);
      });
    }
  }

  /// The same placement [SwBodyMap] uses for an unfocused figure: each side centred in its half.
  ({double scale, Offset origin}) _layout(BodyArtSide side, int index, Size size) {
    final slot = Size(size.width / _sides.length, size.height);
    final box = side.viewBox;
    final scale = math.min(slot.width / box.width, slot.height / box.height);
    final origin = Offset(
      slot.width * index + (slot.width - box.width * scale) / 2 - box.left * scale,
      (slot.height - box.height * scale) / 2 - box.top * scale,
    );
    return (scale: scale, origin: origin);
  }

  String? _hit(BodyArt art, Size size, Offset p) {
    final allowed = widget.muscles.toSet();
    final index = (p.dx / (size.width / _sides.length)).floor().clamp(0, _sides.length - 1);
    final side = art.side(_sides[index]);
    final at = _layout(side, index, size);
    final local = (p - at.origin) / at.scale;
    for (final piece in side.pieces.reversed) {
      final id = piece.muscleId;
      if (id != null && piece.isMuscle && allowed.contains(id) && piece.path.contains(local)) return id;
    }
    String? best;
    var bestDistance = _reach;
    for (final entry in _anchors(side).entries) {
      if (!allowed.contains(entry.key)) continue;
      final d = (entry.value * at.scale + at.origin - p).distance;
      if (d < bestDistance) {
        bestDistance = d;
        best = entry.key;
      }
    }
    return best;
  }

  @override
  Widget build(BuildContext context) {
    final art = _art;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final figure = SwBodyMap(view: BodyMapView.both, primary: widget.primary, secondary: widget.secondary);
        if (art == null || !size.isFinite) return figure;
        return Stack(
          children: [
            Positioned.fill(child: ExcludeSemantics(child: figure)),
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: true,
                onTapUp: !widget.enabled
                    ? null
                    : (d) {
                        final id = _hit(art, size, d.localPosition);
                        if (id != null) {
                          swHaptic(SwHaptic.selection);
                          widget.onToggle(id);
                        }
                      },
              ),
            ),
            for (final id in widget.muscles) ?_semanticsFor(art, size, id),
          ],
        );
      },
    );
  }

  /// A small box on the muscle (on the side that shows it best) carrying its semantics. It has
  /// no hit area of its own, so a tap on it reaches the figure underneath and lands on the muscle.
  Widget? _semanticsFor(BodyArt art, Size size, String id) {
    final home = BodyArt.homeSide(id);
    for (final s in [home, if (home == BodySide.front) BodySide.back else BodySide.front]) {
      final index = _sides.indexOf(s);
      final side = art.side(s);
      final anchor = _anchors(side)[id];
      if (anchor == null) continue;
      final at = _layout(side, index, size);
      final c = anchor * at.scale + at.origin;
      final selected = widget.primary.contains(id) || widget.secondary.contains(id);
      return Positioned(
        left: c.dx - 12,
        top: c.dy - 12,
        width: 24,
        height: 24,
        child: Semantics(
          button: true,
          selected: selected,
          enabled: widget.enabled,
          label: widget.labelOf(id),
          onTap: widget.enabled ? () => widget.onToggle(id) : null,
          child: const SizedBox.expand(),
        ),
      );
    }
    return null;
  }

  static final _anchorCache = Expando<Map<String, Offset>>();

  /// A point inside each muscle on [side], in art coordinates: the middle of its largest piece,
  /// or the inside point nearest to it when the middle falls outside (a curved muscle).
  static Map<String, Offset> _anchors(BodyArtSide side) => _anchorCache[side] ??= () {
        final largest = <String, BodyPiece>{};
        for (final p in side.pieces) {
          final id = p.muscleId;
          if (id == null || !p.isMuscle) continue;
          final b = p.path.getBounds();
          final current = largest[id]?.path.getBounds();
          if (current == null || b.width * b.height > current.width * current.height) largest[id] = p;
        }
        final out = <String, Offset>{};
        for (final MapEntry(key: id, value: piece) in largest.entries) {
          final b = piece.path.getBounds();
          var point = b.center;
          if (!piece.path.contains(point)) {
            var bestDistance = double.infinity;
            const n = 12;
            for (var i = 0; i <= n; i++) {
              for (var j = 0; j <= n; j++) {
                final q = Offset(b.left + b.width * i / n, b.top + b.height * j / n);
                final d = (q - b.center).distance;
                if (d < bestDistance && piece.path.contains(q)) {
                  bestDistance = d;
                  point = q;
                }
              }
            }
          }
          out[id] = point;
        }
        return out;
      }();
}
