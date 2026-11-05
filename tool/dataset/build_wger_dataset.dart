// Builds assets/dataset/exercises.json from a snapshot of the wger exercise database.
//
//   dart run tool/dataset/build_wger_dataset.dart            # reuse tool/dataset/cache if present
//   dart run tool/dataset/build_wger_dataset.dart --refresh  # refetch from wger.de
//
// Standalone: dart:io + dart:convert only. Output is deterministic for a given cache, so re-runs
// diff cleanly. The transformed data stays CC-BY-SA (see assets/dataset/NOTICE.md).
import 'dart:convert';
import 'dart:io';

const _api = 'https://wger.de/api/v2/exerciseinfo/';
const _pageSize = 200;
const _english = 2;

final _root = File.fromUri(Platform.script).parent.parent.parent;
final _cacheDir = Directory('${_root.path}/tool/dataset/cache');
final _outFile = File('${_root.path}/assets/dataset/exercises.json');

// ---------------------------------------------------------------------------------------------
// Taxonomy
// ---------------------------------------------------------------------------------------------

/// 17 muscle slugs in body order: (slug, name, region).
const _muscles = [
  ('chest', 'Chest', 'upper'),
  ('shoulders', 'Shoulders', 'upper'),
  ('traps', 'Traps', 'upper'),
  ('neck', 'Neck', 'upper'),
  ('lats', 'Lats', 'upper'),
  ('middle_back', 'Middle back', 'upper'),
  ('lower_back', 'Lower back', 'core'),
  ('biceps', 'Biceps', 'upper'),
  ('triceps', 'Triceps', 'upper'),
  ('forearms', 'Forearms', 'upper'),
  ('abdominals', 'Abdominals', 'core'),
  ('glutes', 'Glutes', 'lower'),
  ('quadriceps', 'Quadriceps', 'lower'),
  ('hamstrings', 'Hamstrings', 'lower'),
  ('adductors', 'Adductors', 'lower'),
  ('abductors', 'Abductors', 'lower'),
  ('calves', 'Calves', 'lower'),
];

/// wger muscle (Latin) name → slug. Unmapped names fail the build.
const _wgerMuscle = {
  'Biceps brachii': 'biceps',
  'Brachialis': 'biceps',
  'Anterior deltoid': 'shoulders',
  'Serratus anterior': 'chest',
  'Pectoralis major': 'chest',
  'Triceps brachii': 'triceps',
  'Rectus abdominis': 'abdominals',
  'Obliquus externus abdominis': 'abdominals',
  'Gastrocnemius': 'calves',
  'Soleus': 'calves',
  'Gluteus maximus': 'glutes',
  'Trapezius': 'traps',
  'Quadriceps femoris': 'quadriceps',
  'Biceps femoris': 'hamstrings',
  'Latissimus dorsi': 'lats',
};

/// (slug, name) in display order.
const _categories = [
  ('chest', 'Chest'),
  ('back', 'Back'),
  ('shoulders', 'Shoulders'),
  ('arms', 'Arms'),
  ('legs', 'Legs'),
  ('calves', 'Calves'),
  ('abs', 'Abs'),
  ('cardio', 'Cardio'),
];

/// (slug, name, defaultLoadMode).
const _equipmentKinds = [
  ('barbell', 'Barbell', 'external'),
  ('ez_bar', 'EZ bar', 'external'),
  ('dumbbell', 'Dumbbell', 'external'),
  ('kettlebell', 'Kettlebell', 'external'),
  ('cable', 'Cable', 'external'),
  ('machine', 'Machine', 'external'),
  ('smith_machine', 'Smith machine', 'external'),
  ('bands', 'Bands', 'external'),
  ('bodyweight', 'Bodyweight', 'bodyweight'),
  ('pullup_bar', 'Pull-up bar', 'bodyweight'),
  ('other', 'Other', 'external'),
];

/// wger equipment → kind, in priority order when an exercise lists several.
const _wgerEquipment = [
  ('Barbell', 'barbell'),
  ('SZ-Bar', 'ez_bar'),
  ('Dumbbell', 'dumbbell'),
  ('Kettlebell', 'kettlebell'),
  ('Cable machine', 'cable'),
  ('Resistance band', 'bands'),
  ('Pull-up bar', 'pullup_bar'),
  ('none (bodyweight exercise)', 'bodyweight'),
];

/// wger equipment that carries no load of its own.
const _wgerSupport = {'Gym mat', 'Swiss Ball', 'Bench', 'Incline bench'};

/// wger entries dropped by hand: names that are not English despite sitting in the English
/// translation, and placeholders that are not exercises. Matched on the cleaned name.
const _excluded = {
  'Isometria alle parallele': 'non-English name',
  'Remo maquina agarre estrecho': 'non-English name',
  'Remo maquina agarre estrecho supino': 'non-English name',
  'Supino inclinado': 'non-English name',
  'Schwimmen': 'non-English name',
  'Rest (for timed workouts)': 'not an exercise',
};

/// Words kept as written when sentence-casing names.
const _properNouns = {
  'arnold',
  'bulgarian',
  'romanian',
  'zottman',
  'pallof',
  'kroc',
  'smith',
  'jefferson',
  'russian',
  'turkish',
  'scott',
  'larsen',
  'copenhagen',
  'nordic',
  'cuban',
  'pendlay',
  'yates',
  'zercher',
  'anderson',
  'bradford',
  'meadows',
  'kelso',
  'swiss',
  'french',
  'spider',
  'jm',
  'svend',
  'spoto',
  'tate',
  'hindu',
  'trx',
  'reeves',
  'gironda',
  'seal',
};

// ---------------------------------------------------------------------------------------------
// Fetch
// ---------------------------------------------------------------------------------------------

Future<({List<Map<String, dynamic>> exercises, String fetchedOn})> _load({required bool refresh}) async {
  final meta = File('${_cacheDir.path}/meta.json');
  if (refresh && _cacheDir.existsSync()) _cacheDir.deleteSync(recursive: true);
  _cacheDir.createSync(recursive: true);

  final pages = <Map<String, dynamic>>[];
  var offset = 0;
  final client = HttpClient()..userAgent = 'setwise-dataset-builder';
  try {
    while (true) {
      final file = File('${_cacheDir.path}/page-$offset.json');
      if (!file.existsSync()) {
        stdout.writeln('Fetching offset $offset…');
        final req = await client.getUrl(Uri.parse('$_api?limit=$_pageSize&offset=$offset'));
        final res = await req.close();
        if (res.statusCode != 200) throw StateError('wger returned ${res.statusCode} at offset $offset');
        file.writeAsStringSync(await res.transform(utf8.decoder).join());
        await Future<void>.delayed(const Duration(milliseconds: 800));
      }
      final page = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      pages.add(page);
      if (page['next'] == null) break;
      offset += _pageSize;
    }
  } finally {
    client.close();
  }

  if (!meta.existsSync()) {
    final today = DateTime.now().toUtc().toIso8601String().substring(0, 10);
    meta.writeAsStringSync('${const JsonEncoder.withIndent('  ').convert({'fetchedOn': today})}\n');
  }
  final fetchedOn = (jsonDecode(meta.readAsStringSync()) as Map<String, dynamic>)['fetchedOn'] as String;
  final exercises = [
    for (final p in pages)
      for (final e in p['results'] as List<dynamic>) e as Map<String, dynamic>,
  ];
  final count = pages.first['count'] as int;
  if (exercises.length != count) throw StateError('Expected $count exercises, cache has ${exercises.length}');
  return (exercises: exercises, fetchedOn: fetchedOn);
}

// ---------------------------------------------------------------------------------------------
// Text helpers
// ---------------------------------------------------------------------------------------------

String _collapse(String s) => s.replaceAll(RegExp(r'\s+'), ' ').trim();

String _normalize(String s) => s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

String _decodeEntities(String s) => s
    .replaceAll('&nbsp;', ' ')
    .replaceAll('&amp;', '&')
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&quot;', '"')
    .replaceAll('&#39;', "'")
    .replaceAll('&rsquo;', '’')
    .replaceAll('&lsquo;', '‘')
    .replaceAll('&ldquo;', '“')
    .replaceAll('&rdquo;', '”')
    .replaceAll('&ndash;', '–')
    .replaceAll('&mdash;', '—')
    .replaceAllMapped(RegExp(r'&#(\d+);'), (m) => String.fromCharCode(int.parse(m[1]!)));

/// Cleans a wger name: trims, drops "(custom)" markers, sentence-cases while keeping acronyms
/// (all-caps tokens such as RDL, TRX, SZ) and a short list of proper nouns.
String cleanName(String raw) {
  var s = _collapse(_decodeEntities(raw));
  s = _collapse(s.replaceAll(RegExp(r'\(\s*custom\s*\)', caseSensitive: false), ''));
  var first = true;
  return s.replaceAllMapped(RegExp(r"[A-Za-z][A-Za-z']*"), (m) {
    final w = m[0]!;
    final isFirst = first;
    first = false;
    final isAcronym = w.length >= 2 && w == w.toUpperCase();
    if (isAcronym) return w;
    if (_properNouns.contains(w.toLowerCase())) return w[0].toUpperCase() + w.substring(1).toLowerCase();
    final lower = w.toLowerCase();
    return isFirst ? lower[0].toUpperCase() + lower.substring(1) : lower;
  });
}

/// Turns a wger HTML description into short steps.
List<String> instructionSteps(String? html) {
  if (html == null || html.trim().isEmpty) return const [];
  var s = html.replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n');
  // Block boundaries become step boundaries.
  s = s.replaceAll(RegExp(r'</?(li|p|ol|ul|div|h\d)[^>]*>', caseSensitive: false), '\n\n');
  s = s.replaceAll(RegExp(r'<[^>]+>'), '');
  s = _decodeEntities(s);
  final steps = <String>[];
  for (final block in s.split(RegExp(r'\n\s*\n'))) {
    // Numbered lines inside a block ("1. … 2. …") are separate steps too.
    for (final line in block.split(RegExp(r'\n(?=\s*\d+[.)]\s)'))) {
      var t = _collapse(line.replaceAll('\n', ' '));
      t = t.replaceFirst(RegExp(r'^\d+[.)]\s*'), '').replaceFirst(RegExp(r'^[-•*]\s*'), '');
      if (t.length < 3) continue;
      steps.add(t);
    }
  }
  return steps;
}

bool _hasWord(String name, List<String> words) {
  final n = name.toLowerCase();
  return words.any((w) => RegExp('(^|[^a-z])${RegExp.escape(w)}([^a-z]|\$)').hasMatch(n));
}

// ---------------------------------------------------------------------------------------------
// Classification
// ---------------------------------------------------------------------------------------------

String? equipmentKind(String name, List<String> wgerEquipment) {
  final n = name.toLowerCase();
  // Machines and cables first: wger has no machine kinds and often lists none for them.
  if (n.contains('smith') || _hasWord(n, ['multipress', 'multi press'])) return 'smith_machine';
  if (n.contains('cable') ||
      n.contains('pulldown') ||
      n.contains('pull down') ||
      n.contains('pushdown') ||
      n.contains('push down') ||
      n.contains('pulley')) {
    return 'cable';
  }
  if (_hasWord(n, ['elastic'])) return 'bands';
  if (n.contains('machine') ||
      n.contains('leg press') ||
      n.contains('pec deck') ||
      n.contains('leg extension') ||
      n.contains('leg curl') ||
      (n.contains('hack squat') && !n.contains('barbell')) ||
      n.contains('hammerstrength') ||
      n.contains('hammer strength') ||
      n.contains('plate-loaded') ||
      n.contains('plate loaded') ||
      _hasWord(n, [
        'legend',
        'belt squat',
        'pendular hack',
        'seated hip adduction',
        'seated hip abduction',
        'sitting calf raises',
        'seated calf raise',
        'seated calf raises',
      ])) {
    return 'machine';
  }
  // A load named explicitly in the exercise name beats wger's equipment list
  // ("Kettlebell one legged deadlift" is tagged Dumbbell upstream).
  if (_hasWord(n, ['kettlebell', 'kettlebells', 'kb'])) return 'kettlebell';
  if (_hasWord(n, ['dumbbell', 'dumbbells', 'db'])) return 'dumbbell';
  if (_hasWord(n, ['barbell', 'bb', 't-bar', 'trap bar'])) return 'barbell';
  if (_hasWord(n, ['ez', 'sz', 'ez-bar', 'sz-bar', 'ez bar'])) return 'ez_bar';
  for (final (wger, kind) in _wgerEquipment) {
    if (wgerEquipment.contains(wger)) return kind;
  }
  // Nothing from wger: fall back to what the name says.
  if (_hasWord(n, ['band', 'bands', 'banded'])) return 'bands';
  if (_hasWord(n, ['butterfly'])) return 'machine';
  if (wgerEquipment.any(_wgerSupport.contains)) return 'bodyweight';
  if (_hasWord(n, [
    'pull-up',
    'pull-ups',
    'pullup',
    'pullups',
    'pull up',
    'pull ups',
    'chin-up',
    'chin-ups',
    'chinup',
    'chin up',
    'chin ups',
    'deadhang',
    'dead hang',
  ])) {
    return 'pullup_bar';
  }
  if (_hasWord(n, ['deadlift', 'push press', 'high pull', 'overhead squat', 'rack pull'])) return 'barbell';
  if (_hasWord(n, ['kroc row'])) return 'dumbbell';
  if (_hasWord(n, ['skull crush', 'skull crusher', 'skull crushers'])) return 'ez_bar';
  if (_hasWord(n, ['chest press'])) return 'machine';
  if (_hasWord(n, ['rowing seated', 'seated row'])) return 'cable';
  if (_hasWord(n, ['blackroll', 'smr', 'lax ball', 'foam roll', 'foam roller'])) return 'other';
  if (_hasWord(n, ['calf raises', 'calf raise', 'glider', 'hyper'])) return 'bodyweight';
  if (_hasWord(n, [
    'plate',
    'plates',
    'sled',
    'fingerboard',
    'hand grip',
    'gripper',
    'ball slams',
    'battle ropes',
    'rope',
  ])) {
    return 'other';
  }
  if (_hasWord(n, [
    'push-up',
    'push-ups',
    'pushup',
    'pushups',
    'push up',
    'push ups',
    'dips',
    'dip',
    'crunch',
    'crunches',
    'sit-up',
    'sit-ups',
    'situp',
    'plank',
    'burpee',
    'burpees',
    'lunge',
    'lunges',
    'stretch',
    'trx',
    'bridge',
    'deadbug',
    'dead bug',
    'flutter kicks',
    'scissors',
    'handstand',
    'jumping jacks',
    'jumps',
    'jump',
    'pistol',
    'nordic',
    'hyperextensions',
    'hyperextension',
    'back extensions',
    'superman',
    'cat-cow',
    'circles',
    'breathing',
    'kegel',
    'kegels',
    'wall angels',
    'ywts',
    'leg raise',
    'leg raises',
    'v-sits',
    'v-sit',
    'dragon-flag',
    'dragon flag',
    'wall-sit',
    'wall sit',
    'hindu squats',
    'cossack squat',
    'squat',
    'squats',
    'glute drive',
    'bus drivers',
    'dislocates',
    'neck cars',
    'iron cross',
    'knee slides',
    'hip crossover',
    'happy baby',
    'limber',
    'ankle roll',
    'wood chop',
    'snap down',
    'external rotation',
    'retraction',
    'recruitment pulls',
    'upper back',
    'step-ups',
    'step ups',
    'support',
    'hold',
  ])) {
    return 'bodyweight';
  }
  return null;
}

String trackingType(String name, String category, String? kind) {
  if (category == 'cardio') {
    return _hasWord(name, [
          'run',
          'running',
          'row',
          'rowing',
          'rower',
          'cycle',
          'cycling',
          'bike',
          'biking',
          'swim',
          'swimming',
          'walk',
          'walking',
          'ski',
          'skiing',
          'jog',
          'jogging',
          'sprint',
          'sprints',
          'treadmill',
        ])
        ? 'distance_duration'
        : 'duration';
  }
  if (_hasWord(name, ['farmer', "farmer's", 'farmers', 'carry', 'carries', 'suitcase walk'])) return 'weight_duration';
  if (_hasWord(name, [
    'plank',
    'planks',
    'hold',
    'isometric',
    'isometrics',
    'dead hang',
    'deadhang',
    'wall sit',
    'wall-sit',
    'l-sit',
    'l sit',
    'hollow body',
    'stretch',
    'stretching',
    'yoga',
    'handstand',
    'support',
  ])) {
    // A plank with movement ("plank jacks", "plank row") is counted in reps.
    if (!_hasWord(name, [
      'jack',
      'jacks',
      'row',
      'rows',
      'tap',
      'taps',
      'reach',
      'reaches',
      'plank up',
      'plank ups',
      'plank to',
      'plank-to',
      'up-down',
      'up-downs',
      'up down',
      'walkout',
      'walkouts',
      'twist',
      'twists',
      'dips',
      'push-up',
      'push-ups',
      'pushup',
      'pushups',
      'pull-up',
      'pull-ups',
      'pullup',
      'pullups',
      'lift',
      'lifts',
      'touch',
      'dynamic',
      'wipers',
    ])) {
      return 'duration';
    }
  }
  if (_hasWord(name, ['assisted'])) return 'assisted_bodyweight';
  if (_hasWord(name, ['weighted'])) return 'weighted_bodyweight';
  if (kind == 'bodyweight' || kind == 'pullup_bar') return 'bodyweight_reps';
  return 'weight_reps';
}

// ---------------------------------------------------------------------------------------------
// Transform
// ---------------------------------------------------------------------------------------------

class _Entry {
  _Entry({
    required this.key,
    required this.name,
    required this.category,
    required this.equipmentKind,
    required this.trackingType,
    required this.primary,
    required this.secondary,
    required this.aliases,
    required this.instructions,
    required this.license,
    required this.licenseAuthor,
    required this.variationGroup,
  });

  final String key;
  final String name;
  final String category;
  final String? equipmentKind;
  final String trackingType;
  final List<String> primary;
  final List<String> secondary;
  final Set<String> aliases;
  final List<String> instructions;
  final String license;
  final String? licenseAuthor;
  final String? variationGroup;
  String? variationOf;

  int get richness => (primary.length + secondary.length) * 10 + instructions.length;

  Map<String, Object?> toJson() {
    final aliasList = aliases.where((a) => _normalize(a) != _normalize(name)).toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return {
      'key': key,
      'name': name,
      'category': category,
      'equipmentKind': equipmentKind,
      'trackingType': trackingType,
      'primaryMuscles': primary,
      'secondaryMuscles': secondary,
      'aliases': aliasList,
      'instructions': instructions,
      'license': license,
      'licenseAuthor': licenseAuthor,
      'variationOf': variationOf,
    };
  }
}

List<String> _mapMuscles(List<dynamic> raw, {Set<String> exclude = const {}}) {
  final out = <String>[];
  for (final m in raw.cast<Map<String, dynamic>>()) {
    final name = m['name'] as String;
    final slug = _wgerMuscle[name];
    if (slug == null) throw StateError('Unmapped wger muscle "$name" (id ${m['id']}). Add it to _wgerMuscle.');
    if (!out.contains(slug) && !exclude.contains(slug)) out.add(slug);
  }
  final order = [for (final m in _muscles) m.$1];
  return out..sort((a, b) => order.indexOf(a).compareTo(order.indexOf(b)));
}

String? _nonEmpty(Object? s) {
  if (s is! String) return null;
  final t = s.trim();
  return t.isEmpty ? null : t;
}

String _sortKey(int i) => '${String.fromCharCode(97 + i ~/ 10)}${i % 10}';

Future<void> main(List<String> args) async {
  final (:exercises, :fetchedOn) = await _load(refresh: args.contains('--refresh'));
  final dropped = <String, int>{};
  void drop(String reason) => dropped[reason] = (dropped[reason] ?? 0) + 1;

  final categorySlugs = {for (final c in _categories) c.$2.toLowerCase(): c.$1};

  final entries = <_Entry>[];
  for (final e in exercises) {
    final translations = (e['translations'] as List<dynamic>).cast<Map<String, dynamic>>();
    final en = translations.where((t) => t['language'] == _english).toList();
    if (en.isEmpty) {
      drop('no English translation');
      continue;
    }
    final t = en.first;
    final name = cleanName((t['name'] as String?) ?? '');
    if (name.isEmpty) {
      drop('empty English name');
      continue;
    }
    final excluded = _excluded[name];
    if (excluded != null) {
      drop(excluded);
      continue;
    }
    final categoryName = ((e['category'] as Map<String, dynamic>)['name'] as String).toLowerCase();
    final category = categorySlugs[categoryName] ?? (throw StateError('Unmapped wger category "$categoryName"'));
    final wgerEquipment = [
      for (final q in (e['equipment'] as List<dynamic>).cast<Map<String, dynamic>>()) q['name'] as String,
    ];
    final kind = equipmentKind(name, wgerEquipment);
    final primary = _mapMuscles(e['muscles'] as List<dynamic>);
    final secondary = _mapMuscles(e['muscles_secondary'] as List<dynamic>, exclude: primary.toSet());
    final aliases = <String>{
      for (final a in (t['aliases'] as List<dynamic>).cast<Map<String, dynamic>>())
        if (cleanName((a['alias'] as String?) ?? '').isNotEmpty) cleanName(a['alias'] as String),
    };
    final license =
        _nonEmpty((e['license'] as Map<String, dynamic>)['short_name']) ??
        (throw StateError('Exercise ${e['uuid']} has no license'));
    entries.add(
      _Entry(
        key: 'wger:${e['uuid']}',
        name: name,
        category: category,
        equipmentKind: kind,
        trackingType: trackingType(name, category, kind),
        primary: primary,
        secondary: secondary,
        aliases: aliases,
        instructions: instructionSteps(t['description'] as String?),
        license: license,
        licenseAuthor: _nonEmpty(t['license_author']) ?? _nonEmpty(e['license_author']),
        variationGroup: _nonEmpty(e['variation_group']),
      ),
    );
  }

  // Dedupe on normalized name: keep the richer entry, carry the loser's spellings as aliases.
  entries.sort((a, b) => a.key.compareTo(b.key));
  final byName = <String, _Entry>{};
  for (final entry in entries) {
    final n = _normalize(entry.name);
    final existing = byName[n];
    if (existing == null) {
      byName[n] = entry;
      continue;
    }
    final keep = entry.richness > existing.richness ? entry : existing;
    final lose = identical(keep, entry) ? existing : entry;
    keep.aliases
      ..add(lose.name)
      ..addAll(lose.aliases);
    byName[n] = keep;
    drop('duplicate name');
  }
  // An alias that is another kept exercise's name would make search ambiguous; drop it.
  final keptNames = byName.keys.toSet();
  for (final entry in byName.values) {
    entry.aliases.removeWhere((a) => _normalize(a) != _normalize(entry.name) && keptNames.contains(_normalize(a)));
  }

  final kept = byName.values.toList()..sort((a, b) => a.key.compareTo(b.key));

  // Variations: within a wger variation group, the shortest name is canonical.
  final groups = <String, List<_Entry>>{};
  for (final e in kept) {
    if (e.variationGroup != null) (groups[e.variationGroup!] ??= []).add(e);
  }
  for (final members in groups.values) {
    if (members.length < 2) continue;
    members.sort((a, b) {
      final byLength = a.name.length.compareTo(b.name.length);
      return byLength != 0 ? byLength : a.key.compareTo(b.key);
    });
    for (final m in members.skip(1)) {
      m.variationOf = members.first.key;
    }
  }

  // Validate.
  final muscleIds = {for (final m in _muscles) m.$1};
  final categoryIds = {for (final c in _categories) c.$1};
  final kindIds = {for (final k in _equipmentKinds) k.$1};
  final keys = <String>{};
  final names = <String>{};
  for (final e in kept) {
    if (!keys.add(e.key)) throw StateError('Duplicate key ${e.key}');
    if (!names.add(_normalize(e.name))) throw StateError('Duplicate name ${e.name}');
    if (!categoryIds.contains(e.category)) throw StateError('${e.key}: unknown category ${e.category}');
    if (e.equipmentKind != null && !kindIds.contains(e.equipmentKind)) {
      throw StateError('${e.key}: unknown equipment kind ${e.equipmentKind}');
    }
    for (final m in [...e.primary, ...e.secondary]) {
      if (!muscleIds.contains(m)) throw StateError('${e.key}: unknown muscle $m');
    }
  }
  for (final e in kept) {
    if (e.variationOf != null && !keys.contains(e.variationOf)) {
      throw StateError('${e.key}: variationOf ${e.variationOf} is not a kept exercise');
    }
  }

  final out = {
    'formatVersion': 1,
    'datasetVersion': 'wger-$fetchedOn',
    'source': {
      'name': 'wger',
      'url': 'https://wger.de',
      'notice':
          'Exercise data comes from the wger project (https://wger.de) and its contributors, licensed '
          'under Creative Commons Attribution-ShareAlike (CC-BY-SA 3.0 or 4.0; some entries are CC0). Each '
          'entry keeps its own license and author. Setwise modified the data: it filtered, deduplicated and '
          'normalized names, and mapped muscles, equipment and tracking types. This transformed file is '
          'distributed under CC-BY-SA 4.0 (https://creativecommons.org/licenses/by-sa/4.0/).',
    },
    'muscles': [
      for (var i = 0; i < _muscles.length; i++)
        {'id': _muscles[i].$1, 'name': _muscles[i].$2, 'region': _muscles[i].$3, 'sortKey': _sortKey(i)},
    ],
    'equipmentKinds': [
      for (final k in _equipmentKinds) {'id': k.$1, 'name': k.$2, 'defaultLoadMode': k.$3},
    ],
    'categories': [
      for (var i = 0; i < _categories.length; i++)
        {'id': _categories[i].$1, 'name': _categories[i].$2, 'sortKey': _sortKey(i)},
    ],
    'exercises': [for (final e in kept) e.toJson()],
  };
  _outFile.parent.createSync(recursive: true);
  _outFile.writeAsStringSync('${const JsonEncoder.withIndent('  ').convert(out)}\n');

  // Summary.
  Map<String, int> countBy(String? Function(_Entry) f) {
    final m = <String, int>{};
    for (final e in kept) {
      final k = f(e) ?? '(none)';
      m[k] = (m[k] ?? 0) + 1;
    }
    return Map.fromEntries(m.entries.toList()..sort((a, b) => b.value.compareTo(a.value)));
  }

  stdout
    ..writeln('Source: ${exercises.length} wger exercises (fetched $fetchedOn)')
    ..writeln('Kept: ${kept.length}')
    ..writeln('Dropped: $dropped')
    ..writeln('By category: ${countBy((e) => e.category)}')
    ..writeln('By equipment kind: ${countBy((e) => e.equipmentKind)}')
    ..writeln('By tracking type: ${countBy((e) => e.trackingType)}')
    ..writeln('By license: ${countBy((e) => e.license)}')
    ..writeln(
      'Variations: ${kept.where((e) => e.variationOf != null).length}, '
      'no instructions: ${kept.where((e) => e.instructions.isEmpty).length}, '
      'no primary muscle: ${kept.where((e) => e.primary.isEmpty).length}',
    )
    ..writeln('Wrote ${_outFile.path}');
}
