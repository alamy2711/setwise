import 'package:hugeicons/hugeicons.dart';

import '../icons/sw_icons.dart';

/// Icons the Train, History, check-in and Settings screens add to [SwIcons], from the same
/// hugeicons stroke rounded set. Kept apart so parallel work on [SwIcons] doesn't collide; fold
/// them into [SwIcons] when convenient.
abstract final class HomeIcons {
  /// Energy 1 (drained) to 5 (great), as faces.
  static const SwIconData energy1 = HugeIcons.strokeRoundedTired01;
  static const SwIconData energy2 = HugeIcons.strokeRoundedSad01;
  static const SwIconData energy3 = HugeIcons.strokeRoundedNeutral;
  static const SwIconData energy4 = HugeIcons.strokeRoundedSmile;
  static const SwIconData energy5 = HugeIcons.strokeRoundedLaughing;

  static SwIconData energy(int level) => switch (level) {
        1 => energy1,
        2 => energy2,
        3 => energy3,
        4 => energy4,
        _ => energy5,
      };

  static const SwIconData moon = HugeIcons.strokeRoundedMoon02;
  static const SwIconData bed = HugeIcons.strokeRoundedBed;
  static const SwIconData muscle = HugeIcons.strokeRoundedBodyPartMuscle;
  static const SwIconData sun = HugeIcons.strokeRoundedSun03;
  static const SwIconData palette = HugeIcons.strokeRoundedPaintBoard;
  static const SwIconData ruler = HugeIcons.strokeRoundedRuler;
  static const SwIconData scale = HugeIcons.strokeRoundedWeightScale;
  static const SwIconData calculator = HugeIcons.strokeRoundedCalculator;
  static const SwIconData idea = HugeIcons.strokeRoundedIdea01;
  static const SwIconData database = HugeIcons.strokeRoundedDatabase;
  static const SwIconData backup = HugeIcons.strokeRoundedDatabaseExport;
  static const SwIconData restore = HugeIcons.strokeRoundedDatabaseRestore;
  static const SwIconData license = HugeIcons.strokeRoundedLicense;
  static const SwIconData smartphone = HugeIcons.strokeRoundedSmartPhone01;
  static const SwIconData activity = HugeIcons.strokeRoundedActivity01;
  static const SwIconData flash = HugeIcons.strokeRoundedFlash;
  static const SwIconData stopwatch = HugeIcons.strokeRoundedClock01;
  static const SwIconData layers = HugeIcons.strokeRoundedLayers01;
}
