import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/l10n/labels.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../exercises/domain/exercise.dart';
import '../domain/recovery.dart';

/// How hot a soreness level paints on the figure.
double sorenessHeat(SorenessLevel level) => switch (level) {
      SorenessLevel.mild => 0.25,
      SorenessLevel.sore => 0.6,
      SorenessLevel.verySore => 1,
    };

/// The figure, front and back, to tap sore muscles on. Each tap steps a muscle through a little,
/// sore, very sore and back to not sore; the colour deepens with it. Screen readers get one
/// button per muscle, named with its level.
class SorenessMap extends StatefulWidget {
  const SorenessMap({super.key, required this.soreness, required this.taxonomy, required this.onTapMuscle});

  final Map<String, SorenessLevel> soreness;
  final ExerciseTaxonomy taxonomy;
  final ValueChanged<String> onTapMuscle;

  @override
  State<SorenessMap> createState() => _SorenessMapState();
}

class _SorenessMapState extends State<SorenessMap> {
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

  static const _sides = [BodySide.front, BodySide.back];

  /// The same fit as [SwBodyMap] with both sides and no focus: each side centred in half the box.
  ({double scale, Offset offset}) _fit(BodyArtSide side, Size size, int i) {
    final slot = Size(size.width / 2, size.height);
    final box = side.viewBox;
    final scale = math.min(slot.width / box.width, slot.height / box.height);
    return (
      scale: scale,
      offset: Offset(
        slot.width * i + (slot.width - box.width * scale) / 2 - box.left * scale,
        (slot.height - box.height * scale) / 2 - box.top * scale,
      ),
    );
  }

  /// The muscle under [p]: the painted piece that holds it, else the smallest muscle whose bounds
  /// hold it (taps between the two halves of a muscle still count).
  String? _hit(BodyArt art, Size size, Offset p) {
    final i = p.dx < size.width / 2 ? 0 : 1;
    final side = art.side(_sides[i]);
    final fit = _fit(side, size, i);
    final q = (p - fit.offset) / fit.scale;
    String? best;
    var bestArea = double.infinity;
    for (final piece in side.pieces) {
      final id = piece.muscleId;
      if (id == null || !piece.isMuscle) continue;
      if (piece.path.contains(q)) return id;
    }
    for (final id in side.muscles) {
      if (widget.taxonomy.muscle(id) == null) continue;
      final b = side.boundsOf({id});
      if (b == null || !b.contains(q)) continue;
      final area = b.width * b.height;
      if (area < bestArea) (best, bestArea) = (id, area);
    }
    return best;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final art = _art;
    final heat = {for (final MapEntry(:key, :value) in widget.soreness.entries) key: sorenessHeat(value)};
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTapUp: art == null
              ? null
              : (d) {
                  final id = _hit(art, size, d.localPosition);
                  if (id != null && widget.taxonomy.muscle(id) != null) widget.onTapMuscle(id);
                },
          child: Stack(
            children: [
              Positioned.fill(child: SwBodyMap(intensity: heat, view: BodyMapView.both)),
              if (art != null)
                for (final m in widget.taxonomy.muscles)
                  if (_semanticsRect(art, size, m.id) case final r?)
                    Positioned.fromRect(
                      rect: r,
                      child: Semantics(
                        button: true,
                        label: widget.soreness[m.id] == null
                            ? m.name
                            : l.checkinMuscleLevel(m.name, widget.soreness[m.id]!.label(l)),
                        onTap: () => widget.onTapMuscle(m.id),
                        child: const SizedBox.expand(),
                      ),
                    ),
            ],
          ),
        );
      },
    );
  }

  /// Where a muscle's button sits for screen readers: its biggest piece on the side it mostly
  /// shows on, so the middle of the button lies on the muscle itself.
  Rect? _semanticsRect(BodyArt art, Size size, String muscle) {
    final home = BodyArt.homeSide(muscle);
    for (final s in [home, if (home == BodySide.front) BodySide.back else BodySide.front]) {
      final i = _sides.indexOf(s);
      Rect? b;
      for (final piece in art.side(s).pieces) {
        if (piece.muscleId != muscle || !piece.isMuscle) continue;
        final r = piece.path.getBounds();
        if (b == null || r.width * r.height > b.width * b.height) b = r;
      }
      if (b == null) continue;
      final fit = _fit(art.side(s), size, i);
      return Rect.fromLTRB(
        b.left * fit.scale + fit.offset.dx,
        b.top * fit.scale + fit.offset.dy,
        b.right * fit.scale + fit.offset.dx,
        b.bottom * fit.scale + fit.offset.dy,
      );
    }
    return null;
  }
}
