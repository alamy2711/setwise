import '../../../l10n/generated/app_localizations.dart';
import '../../exercises/domain/exercise.dart';
import '../domain/recovery.dart';

/// Hours and minutes as on a clock: "7:30", "0:45".
String formatSleep(Duration d) => '${d.inMinutes ~/ 60}:${(d.inMinutes % 60).toString().padLeft(2, '0')}';

/// The word for an energy rating: 1 drained … 5 great.
String energyLabel(int energy, AppLocalizations l) => switch (energy) {
      1 => l.checkinEnergy1,
      2 => l.checkinEnergy2,
      3 => l.checkinEnergy3,
      4 => l.checkinEnergy4,
      _ => l.checkinEnergy5,
    };

/// Sore muscles in the taxonomy's order, by name.
List<String> soreMuscleNames(DailyCheckin c, ExerciseTaxonomy? taxonomy) {
  if (c.soreness.isEmpty) return const [];
  final ids = c.soreness.keys.toSet();
  final ordered = [
    if (taxonomy != null)
      for (final m in taxonomy.muscles)
        if (ids.contains(m.id)) m.id,
  ];
  final rest = [
    for (final id in ids)
      if (!ordered.contains(id)) id
  ]..sort();
  return [
    for (final id in [...ordered, ...rest]) taxonomy?.muscle(id)?.name ?? id
  ];
}

/// One line for a check-in: "Slept 7:30 · Energy 4/5 · Sore: Chest, Triceps". A check-in with
/// only a note shows the note.
String checkinSummary(DailyCheckin c, ExerciseTaxonomy? taxonomy, AppLocalizations l) {
  final sore = soreMuscleNames(c, taxonomy);
  final parts = [
    if (c.sleep != null) l.checkinSummarySlept(formatSleep(c.sleep!)),
    if (c.energy != null) l.checkinSummaryEnergy(c.energy!),
    if (c.isRestDay) l.checkinRestDay,
    if (sore.isNotEmpty) l.checkinSummarySore(sore.join(', ')),
  ];
  if (parts.isEmpty) return c.note ?? '';
  return parts.join(' · ');
}
