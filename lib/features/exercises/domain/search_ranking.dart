import '../../../core/utils/text_normalize.dart';
import 'exercise.dart';

/// How well [e]'s name matches [normalizedQuery]: 0 exact, 1 prefix, 2 word prefix, 3 substring,
/// 4 anything else (matched through an alias).
int relevanceTier(Exercise e, String normalizedQuery) {
  final n = normalizeForSearch(e.displayName);
  if (n == normalizedQuery) return 0;
  if (n.startsWith(normalizedQuery)) return 1;
  if (' $n'.contains(' $normalizedQuery')) return 2;
  if (n.contains(normalizedQuery)) return 3;
  return 4;
}

/// Orders search results by relevance tier, then [priority] (lower first, e.g. pinned = 0), then
/// shorter names, then alphabetically.
List<Exercise> rankByRelevance(List<Exercise> list, String text, {Map<String, int> priority = const {}}) {
  final q = normalizeForSearch(text);
  final keyed = [
    for (final e in list) (e: e, tier: relevanceTier(e, q), p: priority[e.id] ?? 9, name: e.displayName.toLowerCase()),
  ];
  keyed.sort((a, b) {
    var c = a.tier.compareTo(b.tier);
    if (c != 0) return c;
    c = a.p.compareTo(b.p);
    if (c != 0) return c;
    c = a.name.length.compareTo(b.name.length);
    return c != 0 ? c : a.name.compareTo(b.name);
  });
  return [for (final k in keyed) k.e];
}
