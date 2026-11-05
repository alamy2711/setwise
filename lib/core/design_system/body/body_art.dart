import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:path_drawing/path_drawing.dart';
import 'package:xml/xml.dart';

/// Front or back of the figure.
enum BodySide { front, back }

/// One drawn piece of the figure: a muscle head, a tendon, or the outline.
class BodyPiece {
  const BodyPiece({required this.path, required this.muscleId, required this.isMuscle});

  final Path path;

  /// The Setwise muscle (`chest`, `lats`, …) this piece belongs to, or null when it is not one we
  /// track (the outline, tendons, the face).
  final String? muscleId;

  /// Muscle tissue as opposed to the outline, tendons and joints, which are drawn lighter.
  final bool isMuscle;
}

/// One side of the figure, parsed once and painted many times.
class BodyArtSide {
  const BodyArtSide({required this.viewBox, required this.pieces});

  final Rect viewBox;
  final List<BodyPiece> pieces;

  /// The muscles this side shows.
  Set<String> get muscles => {for (final p in pieces) ?p.muscleId};

  /// Bounds of [muscles] on this side, in art coordinates. Null when none is drawn here.
  Rect? boundsOf(Set<String> muscles) {
    Rect? out;
    for (final p in pieces) {
      if (p.muscleId == null || !muscles.contains(p.muscleId)) continue;
      final b = p.path.getBounds();
      out = out == null ? b : out.expandToInclude(b);
    }
    return out;
  }
}

/// The anatomical artwork, front and back.
///
/// The drawings are by Ryan Graves (Figma Community), CC BY 4.0, as shipped by the
/// `flutter_body_atlas` package; Credits names them. The package's own view rewrites and
/// re-parses the SVG on every build, which is too slow for a list of 900 exercises, so the paths
/// are parsed here once and painted directly in the theme's colours.
class BodyArt {
  const BodyArt({required this.front, required this.back});

  final BodyArtSide front;
  final BodyArtSide back;

  BodyArtSide side(BodySide s) => s == BodySide.front ? front : back;

  static Future<BodyArt>? _loading;

  /// Loaded on first use and kept for the life of the app.
  static Future<BodyArt> load([AssetBundle? bundle]) => _loading ??= () async {
        final b = bundle ?? rootBundle;
        final front = await b.loadString('packages/flutter_body_atlas/assets/svg/muscle_layer_front.svg');
        final back = await b.loadString('packages/flutter_body_atlas/assets/svg/muscle_layer_back.svg');
        return BodyArt(front: parseSide(front, BodySide.front), back: parseSide(back, BodySide.back));
      }();

  /// The art once [load] has finished, for painting without waiting.
  static BodyArt? get loaded => _loaded;
  static BodyArt? _loaded;

  static Future<BodyArt> ensureLoaded([AssetBundle? bundle]) async => _loaded ??= await load(bundle);

  /// Parses one side. Element ids end in `_l` / `_r` for paired muscles; both map to one muscle.
  static BodyArtSide parseSide(String svg, BodySide side) {
    final doc = XmlDocument.parse(svg);
    final root = doc.rootElement;
    final box = (root.getAttribute('viewBox') ?? '0 0 1 1').split(RegExp(r'[\s,]+')).map(double.parse).toList();
    final table = side == BodySide.front ? frontMuscles : backMuscles;
    final pieces = <BodyPiece>[];
    for (final el in root.descendantElements.where((e) => e.name.local == 'path')) {
      final d = el.getAttribute('d');
      if (d == null) continue;
      final id = el.getAttribute('id');
      final base = id?.replaceFirst(RegExp(r'_[lr]$'), '');
      final fill = (_inherited(el, 'fill') ?? '').trim().toUpperCase();
      // Unfilled paths are stroked outlines in the artwork; filling them would cover the figure.
      if (fill == 'NONE') continue;
      final path = parseSvgPathData(d);
      if (_inherited(el, 'fill-rule') == 'evenodd') path.fillType = PathFillType.evenOdd;
      pieces.add(BodyPiece(path: path, muscleId: base == null ? null : table[base], isMuscle: fill == '#BDBDBD'));
    }
    return BodyArtSide(viewBox: Rect.fromLTWH(box[0], box[1], box[2], box[3]), pieces: pieces);
  }

  /// Muscles best seen from behind. Everything else is shown from the front.
  static const backMusclesHome = {'lats', 'middle_back', 'lower_back', 'triceps', 'glutes', 'hamstrings'};

  /// The side that shows [muscle] best.
  static BodySide homeSide(String muscle) => backMusclesHome.contains(muscle) ? BodySide.back : BodySide.front;

  /// An attribute on [el] or the nearest ancestor that sets it, as SVG inherits paint.
  static String? _inherited(XmlElement el, String name) {
    for (XmlNode? n = el; n is XmlElement; n = n.parent) {
      final v = n.getAttribute(name);
      if (v != null) return v;
    }
    return null;
  }

  /// Art element (without `_l`/`_r`) → Setwise muscle id (assets/dataset muscles), front view.
  static const frontMuscles = {
    'pectoralis_major': 'chest',
    'anterior_deltoid': 'shoulders',
    'lateral_deltoid': 'shoulders',
    'trapezius_upper': 'traps',
    'sternocleidomastoid': 'neck',
    'platysma': 'neck',
    'sternohyoid': 'neck',
    'latissimus_dorsi': 'lats',
    'biceps_brachii_caput_breve': 'biceps',
    'biceps_brachii_caput_longum': 'biceps',
    'triceps_brachii_caput_laterale': 'triceps',
    'triceps_brachii_caput_longum': 'triceps',
    'brachioradialis': 'forearms',
    'extensor_carpi_radialis_longus': 'forearms',
    'flexor_carpi_radialis': 'forearms',
    'flexor_digitorum_superficialis': 'forearms',
    'palmaris_longus': 'forearms',
    'pronator_quadratus': 'forearms',
    'pronator_teres': 'forearms',
    'rectus_abdominis_1': 'abdominals',
    'rectus_abdominis_2': 'abdominals',
    'rectus_abdominis_3': 'abdominals',
    'rectus_abdominis_4': 'abdominals',
    'external_oblique_1': 'abdominals',
    'external_oblique_2': 'abdominals',
    'external_oblique_3': 'abdominals',
    'external_oblique_4': 'abdominals',
    'external_oblique_5': 'abdominals',
    'external_oblique_6': 'abdominals',
    'external_oblique_7': 'abdominals',
    'external_oblique_8': 'abdominals',
    'rectus_femoris': 'quadriceps',
    'vastus_lateralis': 'quadriceps',
    'vastus_medialis': 'quadriceps',
    'adductor_longus': 'adductors',
    'gracilis': 'adductors',
    'pectineus': 'adductors',
    'iliotibial_tract': 'abductors',
    'gluteus_medius_2': 'abductors',
    'gastrocnemius': 'calves',
    'fibularis_longus': 'calves',
    'tibialis_anterior': 'calves',
    'extensor_digitorum_longus': 'calves',
    'extensor_hallucis_longus': 'calves',
  };

  /// Back view. The artwork draws no erector spinae, so the lower back is shown by the back-view
  /// oblique beside it.
  static const backMuscles = {
    'posterior_deltoid': 'shoulders',
    'lateral_deltoid': 'shoulders',
    'trapezius_upper': 'traps',
    'trapezius_middle': 'middle_back',
    'trapezius_lower': 'middle_back',
    'infraspinatus': 'middle_back',
    'latissimus_dorsi': 'lats',
    'external_oblique_1': 'lower_back',
    'triceps_brachii_caput_laterale': 'triceps',
    'triceps_brachii_caput_longum': 'triceps',
    'triceps_brachii_caput_mediale': 'triceps',
    'brachioradialis': 'forearms',
    'extensor_carpi_ulnaris': 'forearms',
    'extensor_digitorum': 'forearms',
    'flexor_carpi_ulnaris': 'forearms',
    'anconeus': 'forearms',
    'gluteus_maximus': 'glutes',
    'gluteus_medius_1': 'glutes',
    'gluteus_medius_2': 'glutes',
    'iliotibial_tract': 'abductors',
    'biceps_femoris': 'hamstrings',
    'semitendinosus': 'hamstrings',
    'semimembranosus_1': 'hamstrings',
    'semimembranosus_2': 'hamstrings',
    'adductor_magnus': 'adductors',
    'gastrocnemius': 'calves',
    'sternocleidomastoid': 'neck',
  };
}
