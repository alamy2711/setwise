# Setwise — Implementation roadmap

Status: Phases 0–1 done; Phases 2–5 built and in review (see their status blocks). A visual
redesign (DESIGN.md, "Direction v2") is in progress before Phase 6. Last updated 2026-11-05.

Each phase ends with a report: what was built, files and modules, dependencies added, tests run,
remaining issues, and the next phase. A feature counts as done only when it works end to end against
the real database and has tests. Screens with fixture data are labeled as design previews, never as
features.

## Phase 0 — Discovery and planning ✅

- Inspected the project: the folder was empty. Flutter 3.41.6 is installed and needs upgrading
  (ARCHITECTURE §1).
- Read the four design skills: frontend-design, ui-ux-pro-max, taste-skill and logo-design. How each
  is applied is in "Design process" below.
- Checked package versions and compatibility (ARCHITECTURE §5).
- Evaluated exercise datasets and their licensing (below).
- Wrote the architecture, schema and this plan.

### Exercise dataset: findings (checked 2026-11-05)

| Dataset | Data licence | Media | Commercial offline bundling |
| --- | --- | --- | --- |
| **wger** (930 exercises) | CC-BY-SA 3/4 per entry (26 are CC0) | 383 CC-BY-SA images, covering about 30% of exercises; 46 are AI-generated | ✅ with per-entry attribution. A modified copy of the *data* must stay CC-BY-SA. The app's code is not affected |
| Free Exercise DB (876) | Unlicense for the JSON | 1,746 images the upstream author says were scraped. He advises against commercial use | ⚠️ Text provenance is unclear and the images can't be used |
| ExerciseDB / AscendAPI | Free tier has no licence. RapidAPI terms reportedly forbid storing content | GIFs (© Gym visual) | ❌ free · ✅ paid offline package ($199/$599, no attribution, no redistribution) |
| everkinetic (293) | CC-BY-SA 4.0 | Consistent line-art SVG/PNG | ✅ with attribution. Dormant since 2022 |

**Recommendation:**

- Bundle a build-time snapshot of **wger** as the library. Keep each entry's `license` and
  `license_author`, show an attribution line on the exercise detail and a Credits screen, and publish
  the transformed data file under CC-BY-SA.
- Use Free Exercise DB only as a taxonomy reference (force / mechanic / level, its 17-muscle list).
  No text or images from it.
- Images: wger and everkinetic CC-BY-SA art where it exists. Elsewhere, a consistent in-house fallback
  (a muscle-map diagram per exercise), so the library looks uniform rather than half-illustrated.
- The paid ExerciseDB package stays an option if complete animated demos become a priority.

This is not legal advice. Have the attribution approach reviewed before a commercial release.

## Phase 1 — Brand and design system

1. **Project scaffold**: `flutter create` with the agreed application id, folder structure, lints,
   l10n, go_router shell with 4 tabs, Riverpod, and the bundled fonts. `main.dart` stays tiny.
2. **Logo** (logo-design skill): brief → category clichés → 8–12 one-line concepts → three built in
   SVG in black → audit, preview sheet and 16 px test → **checkpoint: you pick a direction** →
   colour, lockups, small-size cut, launcher icon (adaptive + monochrome themed icon for Android 13+),
   splash, in-app mark.
3. **Design direction** (frontend-design two-pass plan + taste-skill app-screen rules): palette as
   named tokens for light and dark, one typeface with real tabular figures, a type scale, spacing,
   radii, elevation and motion. Then a self-review against generic defaults → **checkpoint: you
   approve the direction** with hi-fi mockups of Home, Active workout, Exercise picker, Exercise
   progress and History.
4. **Component library** in `core/design_system/components`: buttons, cards, bottom nav, sheets,
   dialogs, text fields, number stepper (weight/reps), set row, exercise picker shell, search field,
   tabs/segmented control, chips, toasts, and empty/loading/error states. Each has light and dark
   golden tests, semantics, and 48dp targets. A debug-only component catalog route shows them all.

Exit criteria: app builds and runs on the emulator, catalog renders in both themes, goldens pass,
TalkBack reads every component.

**Status (2026-11-05):**

- ✅ Scaffold, logo ("Plate S"), design direction ([DESIGN.md](DESIGN.md)), launcher icon, splash.
- ✅ Components and catalog, verified on the emulator in light and dark.
- ✅ Hi-fi workout-logging preview.
- ✅ 63 tests: number formatting and stepping, component behaviour and semantics, 48 dp targets,
  keyboard activation, and a WCAG contrast check on every text/background token pair.
- ⏳ Moved to the phases that need real data:
  - the exercise selector and the History screen (Phase 2);
  - the chart wrapper and the Exercise progress screen (Phase 3, with fl_chart).
- ⏳ Not done yet:
  - Golden image tests. They need the font loaded into the test environment; behaviour and contrast
    tests cover the same rules for now.
  - A manual TalkBack pass. Semantics are asserted in tests, but no one has listened through a
    screen reader yet.

## Phase 2 — Core workout loop

The aim of this phase: open the app, see your exercises, pick one, see last time, log today.

1. Database v1 (all tables in DATABASE.md that Phase 2 needs), migrations harness, seed importer.
2. Exercise library: search, filters (muscle, equipment kind, category), detail, custom exercises,
   aliases, variations, archive.
3. Favorites and pins. The smart picker orders pinned → favorites → frequent → recent → all, in one
   sheet with search at the top.
4. Equipment and gyms: create machines with load unit, base load, increment, setup notes. Link to
   exercises.
5. Workout session: start empty, add any exercise at any time, reorder, supersets, finish, keep
   unfinished, resume after kill or reboot, one active session rule.
6. Set logging: weight/reps/duration/distance by tracking type, RPE/RIR, set types, notes. Previous
   performance shown inline as ghost values that a single tap accepts. Copy last session, duplicate
   set, quick-add, steppers with per-machine increments, undo completion, kg/lb.
7. Rest timer: auto-start option, per-exercise durations, survives process death, notification when
   finished.
8. History: list by day (two sessions a day are fine), session detail, edit past sessions, trash with
   30-day restore.
9. Backup: export/import zip (moved forward from later phases, because once real workouts are logged
   they need to be protected).

Tests: repository tests on in-memory Drift, migration tests, "previous performance" rules (same
machine vs fallback, deleted sessions ignored, same-day sessions), an integration test that kills the
app mid-workout and resumes, and a backup round-trip with byte-for-byte equality of data.

**Status (2026-11-05):** built end to end against the real database, and walked through on the
Pixel 6 emulator: start, pick, log, rest, force-stop, resume, finish, history, last time's ghost
values. 173+ tests.

- ✅ 1. Schema v1 (16 tables), schema dump and migration test harness, safety copy before migrations,
  wger seed of 900 exercises (idempotent, keeps user renames and aliases).
- ✅ 2. Library: search across names and aliases, ranked; category, muscle and equipment filters;
  detail with attribution; custom exercises; renaming bundled ones; aliases; variations; archive;
  deleting only unused custom exercises.
- ✅ 3. Favourites, pins, and the smart picker (pinned → favourites → often → recent → all).
- ✅ 4. Equipment and gyms: unit (kg/lb/pin position), base load, increment, brand/model, notes,
  per-exercise links with setup notes shown while logging.
- ✅ 5. Sessions: start empty, add at any time, reorder (move up/down), supersets, finish, keep
  unfinished, resume after a kill (checked on the emulator with force-stop), one active session
  enforced by a partial unique index.
- ✅ 6. Set logging: values per tracking type, set types, RPE/RIR, notes, last time's values as
  ghosts accepted in one tap, deltas, copy last time, duplicate, add set, per-machine steps, undo for
  ticking and deleting, kg/lb/level per set.
- ✅ 7. Rest timer: auto-start, per-exercise and per-entry durations, ±15 s, stored with the
  session, live countdown notification, rest-over alert.
- ✅ 8. History by local day, editable session detail (sets, title, notes, times, adding
  exercises), trash with 30-day restore and purge on launch.
- ✅ 9. Backup: zip export through the share sheet; validated import with a safety copy, one
  transaction and a foreign-key check.
- ⏳ Open items, carried forward:
  - Rest-over alert timing: without exact-alarm permission (Android 14+ asks the user) it is
    scheduled inexactly and can be about a minute late. The countdown in the shade is exact.
  - Reordering is by "Move up/down"; drag-and-drop is not built yet.
  - Time is entered in seconds on the keypad (shown as m:ss).
  - Exercise images are not bundled; the muscle-map fallback is still to design.
  - Settings → Data health (integrity check) and the exportable error log are not built.
  - The equipment `available_loads` column (uneven stacks) has no UI yet.
  - Manual TalkBack pass and 200% font-scale pass still to do; golden tests still pending.

## Phase 3 — Progress and analytics

- Exercise progress: weight, reps, volume, e1RM (Epley by default, Brzycki selectable, formula
  shown), best sets, session history, machine filter and machine comparison.
- PR detection: heaviest load, most reps at a load, best e1RM, best session volume, scoped per
  (exercise, equipment) (D4). Shown as they happen and in history.
- Overview: workouts, sets, reps, volume, frequency, average duration, weekly consistency, muscle
  distribution, most trained, most improved.
- Time filters: today, day, week, month, year, all time, custom range, and period comparison.
- Charts: one design-system chart wrapper over fl_chart (line, bars, ring), with tap to inspect.
- A 5-year synthetic dataset generator for performance tests (budget: <100 ms per query).

**Status (2026-11-05):** built against the real database and checked on the Pixel 6 emulator with
5 years of generated workouts. 241 tests, plus a tagged performance suite
(`flutter test test/performance`).

- ✅ Exercise progress (`/exercise/:id/progress`, also reached from the exercise's detail and the
  Progress tab's exercise list). Charts for e1RM, top weight, top reps and volume (time and
  distance for those tracking types), over 3 months, 6 months, 1 year or all time. Shows the latest
  and best values, the formula in use, records, best by reps, and the workouts. Per machine by
  default; "All machines" draws one line per machine and leaves out machines loaded by pin position.
- ✅ e1RM: Epley by default, Brzycki selectable in Settings → Progress. Only sets of 12 reps or
  fewer are estimated, and a single is its own e1RM. The formula is written under the chart.
- ✅ Records, scoped per (exercise, machine) (D4):
  - Heaviest, best e1RM, most reps at a weight or heavier, best workout volume, and most reps /
    longest / farthest for exercises without a load.
  - The first workout on a machine is the baseline and flags nothing. Warm-ups never count.
  - Records show as a "PR" mark on the set the moment it is ticked, in the active workout and
    when editing a past one. Finished workouts list their record count in the header.
  - The overview lists the period's records (the last 90 days for all time).
- ✅ Overview for a period:
  - Totals: workouts, volume, sets, reps, average time and workouts per week, compared with the
    previous period. A period still in progress is compared with the same days of the one before.
  - Activity bars, 12-week consistency with a streak, and muscle distribution: a body-region ring
    plus sets per muscle (primary muscles count a set fully, secondary ones half).
  - Most trained and most improved (e1RM change, same machine, at least two workouts).
- ✅ Time filters: today, any day, week, month, year, all time, a custom range, with ‹ › stepping.
- ✅ Chart wrapper over fl_chart (`SwLineChart`, `SwBarChart`, `SwRingChart`) with tap to inspect,
  keyboard and TalkBack stepping, reduced motion and a validated series palette.
- ✅ Synthetic history generator (`features/dev_catalog/data/synthetic_history.dart`): 1,491
  workouts and 36,912 sets over 5 years. Also available in debug builds from Train → "Fill with 5
  years of sample workouts", which only runs on an empty log.
- ✅ Performance on that history (debug VM on the dev machine, in-memory database), worst cases:

  | Query | ms |
  | --- | --- |
  | Prior bests, exercises in a 90-day window | 96 |
  | Prior bests before a year | 83 |
  | History list (Phase 2) | 81 |
  | e1RM samples, all time | 71 |
  | One exercise, all machines + its records | 49 + 60 |
  | Change signal, run on every write | 11 |

  Everything else is under 50 ms.
- ⏳ Open items:
  - Timings were not taken on a real mid-range phone. The two prior-bests queries are close to the
    budget on the dev machine and may exceed it on a phone. If so, the next step is the rebuildable
    per-workout aggregate that D6 allows.
  - The history list doesn't show record counts per row. Only the session screen does, because
    counting records for every workout means replaying all history (about 130 ms at 5 years on the dev machine, over budget).
  - The week starts on Monday; it does not follow the locale yet.
  - The ring's legend wraps unevenly on narrow screens.
  - Golden tests, a manual TalkBack pass and a 200% font-scale pass are still pending, as in
    earlier phases.

## Phase 4 — Personalization and body

Templates (folders, duplicate, start from, save as), collections, tags, custom sorting, body
measurements and charts, progress photos with before/after comparison, notes (general, exercise,
machine, session), recovery check-ins (sleep, energy, soreness, rest days).

**Status (2026-11-05):** built against the real database. Schema v2 adds 14 tables through an
additive migration (D15–D19). On the Pixel 6 emulator, the migration ran on the 5-year v1
database and made its safety copy. I then walked through: save a workout as a template, start
from it (last time's values appear as ghosts), a pinned exercise note on the workout card, a body
weight reading, a camera photo, and a check-in summarised on Train. 322 tests, plus
`test/performance/personal_perf_test.dart` (every Phase 4 query is under 10 ms at 5 years on the
dev machine).

- ✅ Templates (`/templates`, `/template/:id`):
  - folders, with move up/down for folders and templates;
  - duplicate, archive, delete (logged workouts keep everything and only lose the link);
  - an editor with machines, set types, optional targets per tracking type, rest, notes and
    supersets.
  - Start workout copies everything in one transaction. Targets arrive entered but unticked; sets
    without targets fill from last time. With a workout in progress, it offers to resume it (D12).
  - Save as template from the active workout and from a finished one, optionally with today's
    values as targets.
  - Train lists up to 5 templates, each with a start button.
- ✅ Collections: a Library segment and `/collection/:id`, with ordered exercises, add, move,
  remove with undo, rename and delete. Membership is also editable from the exercise page.
- ✅ Tags: on the exercise page, as a library filter ("any of"), and managed at `/tags`. Names are
  unique ignoring case.
- ✅ Custom sorting: the library orders by name, recently used or most used (all time), saved as a
  setting. Search keeps relevance order. Templates, folders, collections, collection items and
  measurement types are user-ordered.
- ✅ Body measurements:
  - seven built-in types plus custom ones (add, rename, archive, reorder, delete when unused);
  - stored in kg / cm / % (D16) and shown in the default unit, with a new cm/in setting;
  - logging with a date and note, a chart per type, and edit or delete with undo;
  - changes are shown without good/bad colour.
- ✅ Progress photos (D17):
  - camera or gallery, resized to 2048 px, copied into private storage;
  - pose, note, a grid and a viewer;
  - comparison side by side or with a slider (the slider works with keyboard and TalkBack);
  - included in backups, which are now streamed to and from disk. A restore swaps the photos in
    only after the data commits.
- ✅ Notes (D18):
  - a notebook (`/notes`, from Train) with general, exercise and machine notes, pinning, and
    delete with undo, plus a Workouts filter that reads workout notes;
  - Notes sections on the exercise and machine pages;
  - pinned notes show on the workout card.
  - The machine's old free-text field is now called "Description".
- ✅ Recovery check-ins: one per local day, with sleep, energy 1–5, a rest day, soreness per
  muscle (a little / sore / very sore) and a note. They are summarised on Train, shown in Progress
  → Body (14-day sleep bars, 7-day averages) and listed at `/recovery`. The Body segment works with
  no workouts.
- ✅ Fixed along the way:
  - Drift shares stream queries that have the same SQL text, whatever `readsFrom` says, so the
    workout, recovery and template watchers could miss each other's updates. Each now has its own
    SQL, with regression tests.
  - `editTextSheet` disposed its text controller while the sheet was still closing.
- ⏳ Open items:
  - Removing an exercise from a template asks for confirmation but has no undo.
  - Reordering is by Move up/down everywhere; there is no drag-and-drop yet.
  - Template targets are one rep count, not a range (DATABASE.md, Templates).
  - Sleep is entered as decimal hours on the keypad (7.5), shown as 7:30.
  - Photos:
    - If Android kills the app while the camera is open, the photo is lost and the user has to
      take it again (image_picker's lost-data recovery isn't wired).
    - The picker's cache copy isn't deleted.
    - Orphaned photo files are reported only once Data health exists (Phase 6).
  - Search history (DATABASE.md) is not built.
  - Checked on the emulator only, where the camera is a virtual scene. Not yet checked on a real
    phone.
  - Golden tests, a manual TalkBack pass and a 200% font-scale pass are still pending, as in
    earlier phases.

## Phase 5 — Advanced

Health Connect (opt-in: body weight read/write, steps read), a step summary, reminders through local
notifications (optional, never guilt-based), rule-based insights with "why am I seeing this" showing
the exact data, and a home-screen widget (start workout and last session).

Decisions D20–D24 (ARCHITECTURE.md). Foundation, built first so the four features can be built side
by side:

- Schema v3: Health Connect columns on `body_measurements`, `health_deletions`,
  `insight_dismissals` (DATABASE.md). Sync state is excluded from backups.
- Settings keys for Health Connect, reminders and insights.
- `AppService` (`core/lifecycle/`): started after the first frame and told on every resume, hosted
  by the app root. Health, reminders and the widget each provide one.
- Android: Health Connect permissions, rationale intent and Android 14 alias opening
  `/health/privacy`, `FlutterFragmentActivity`, reboot receiver for scheduled notifications,
  automatic deep links off.

**Status (2026-11-05):** built in four parallel branches on that foundation, merged, and checked on
the Pixel 6 emulator against the real Phase 4 database. It migrated to v3, leaving
`pre-migration-v2.sqlite`.

- ✅ Health Connect (D20, D21): `features/health/`.
  - Sync order: tombstones, then export of Setwise body weight (upsert by client record id,
    version = `updated_at`), then a 30-day import of other apps' weights. Imported readings are
    read-only and labelled. Setwise's own records (`com.setwise.app`) are skipped.
  - When it runs: on start, on resume, and 3 s after a weight changes. Runs never overlap, and the
    status shows in Settings.
  - Steps card in Progress → Body: today's count, the 7-day average and 30 bars, read live.
  - Privacy screen at `/health/privacy`, also opened by Health Connect's rationale intent.
  - On the emulator: the permission screen granted read weight, write weight and read steps; the
    91.4 kg reading was upserted; the read-back imported no duplicate; the rationale intent opened
    the privacy screen from a cold start.
- ✅ Reminders (D22): `features/reminders/`.
  - A pure 14-day planner. Ids are 2000–2099; the rest timer keeps 1001/1002.
  - Notifications are inexact, on the "Reminders" channel. The rest timer and reminders share one
    plugin instance (`core/notifications/local_notifications.dart`).
  - Re-planned on start, resume, settings changes, workouts and check-ins.
  - A tap opens Train; a check-in reminder also opens the check-in sheet.
  - On the emulator: turning the reminder on asked for notification permission, and alarms were set
    for the Mon/Wed/Fri plan at 18:00. Today got none, because a workout was in progress.
- ✅ Insights (D23): `features/insights/`. The six rules and their thresholds:

  | Rule | Shown when | Evidence |
  | --- | --- | --- |
  | Records this week | A set since Monday beats the earlier best (D13 seeded path) | Each workout's records |
  | Plateau | ≥ 4 workouts in 6 weeks and ≥ 6 within 18 weeks; recent best e1RM not above the best of the 12 weeks before; mass loads, per (exercise, machine) | Recent workouts' best e1RM, the earlier best |
  | Volume jump | Last 7 days ≥ 50% above the 4-week average, with workouts in ≥ 3 of those weeks | Five weekly totals |
  | Sleep below usual | ≥ 5 nights logged in 7 days and ≥ 14 in the 28 before; 7-day average ≥ 45 min lower | Every night in both windows |
  | Muscle gap | Sets in ≥ 4 of the 8 weeks before the last 14 days, none since, and ≥ 2 workouts in those 14 days | Ten weekly set counts |
  | Push/pull | Last 28 days, one side ≥ 1.5× the other, ≥ 20 sets in all (push: chest, shoulders, triceps; pull: lats, middle back, traps, biceps) | Sets per muscle |

  Each card leads with a mini chart; "Why am I seeing this?" shows the rule and the rows.
  Dismissals return when the stated facts change.
- ✅ Home-screen widget (D24): `SetwiseWidgetProvider`.
  - Three layouts by size. Light and dark follow the phone.
  - Links: `setwise://widget/workout` (start or resume) and `setwise://widget/open` (Train).
  - The snapshot sits in home_widget's preferences, under keys prefixed `setwise_`.
  - Settings → Home screen → Add the widget pins it.
  - On the emulator: the pin dialog showed the preview, the widget showed the workout in progress
    with a live timer, and Resume opened the workout.
- ⏳ Open items:
  - Insights: the first load each week takes about 220 ms on a loaded dev machine, over the 100 ms
    budget. Almost all of it is the existing "bests before this week" query, the same one the
    overview uses, which also fails `analytics_perf_test` under that load. Its result is cached for
    the week. Re-measure on an idle machine and a real phone; if it is still slow, add D6's
    rebuildable aggregate.
  - Insights: when every insight is dismissed, nothing on Progress links to `/insights`.
  - Health Connect:
    - With sync off, imported readings can't be removed in Setwise.
    - The "Synced 5 min ago" text doesn't tick.
    - No direct "open Health Connect permissions" intent; it asks again instead.
  - Widget: if Android replays the original widget launch from Recents after killing the process,
    it might start a new empty workout. Needs a real-phone check.
  - Reminders: not yet checked across a real reboot, or for cold-start taps.
  - All four: checked on the emulator only.

## Visual redesign (Direction v2), between Phases 5 and 6

Asked for on 2026-11-05: the app read as text-heavy and "book-like". The owner chose plate orange,
dark by default, a body map plus equipment icon for every exercise, and one exercise at a time while
training. The spec is DESIGN.md, "Direction v2".

**Status (2026-11-05):** built and merged. 475 tests pass, analyze is clean, and every main screen
was checked on the Pixel 6 emulator.

- ✅ Foundation:
  - tokens (plate orange, condensed heavy figures, rounder shapes);
  - hugeicons everywhere through `SwIcons`/`SwIcon`, plus Setwise's own gym icons in the same style;
  - `SwBodyMap` on Ryan Graves' anatomy art (CC BY 4.0, credited) and `ExerciseThumb`;
  - launcher icon, splash, widget and in-app marks in orange.
- ✅ Workout:
  - focus mode with one exercise per page, a body map hero and big load and reps with steppers;
  - one-tap last-time values, set dots by type, and a Done button that ticks, advances and rests;
  - a record flash, and a rest bar with −15, +15 and skip;
  - an exercise list sheet with drag to reorder. History's editor keeps the ledger.
- ✅ Library:
  - thumbnail rows, a body-map muscle filter, category and equipment icon chips;
  - a visual picker with multi-add;
  - an exercise page with a front-and-back map, last and best, and Start/Add to workout;
  - an exercise form where the name is the only typing; equipment and collections restyled.
- ✅ Train: a week strip, a tap-only check-in (sleep stepper and energy faces), template cards with
  maps, and a bottom Start/Resume.
- ✅ History: a calendar, and weekly cards with a session heat map.
- ✅ Templates, check-in (soreness tapped on the body), notebook and Settings, all with far less text.
- ✅ Progress:
  - big figures with deltas, a body heatmap for muscles, and streak pips;
  - chart-first exercise progress;
  - body tiles with sparklines, and insight cards that lead with charts.
- ⏳ Open items:
  - **Query budget.** On the dev machine, near idle, three queries are over 100 ms: prior bests for
    an overview window (110 ms), the history list (100 ms) and insights' first load of the week
    (149 ms). The first two are unchanged since Phase 3 (then 96 and 81 ms). Next step: D6's
    rebuildable bests aggregate, measured on a real phone (Phase 6).
  - **Week start differs.** The calendar and week strip follow the locale (Sunday in en_US), but
    Progress weeks start on Monday. They should agree.
  - **Shared pieces left local.** The rebuilds' components are still per area
    (`home_components.dart`, `home_icons.dart`, `library_tiles.dart`, `progress_visuals.dart`,
    `workout_controls.dart`). Fold them into one design-system set and `SwIcons`.
  - **List thumbnails light primary muscles only**, so a muscle filter can match an exercise whose
    thumbnail doesn't show that muscle.
  - **Custom pull-up bar icon** is cramped at small sizes.
  - **Not yet checked:** a real phone, a TalkBack pass and 200% font scale.

## Phase 6 — Quality assurance

Database integrity and migration from every released version. Restart during an active workout.
Multiple sessions per day. Gaps of weeks and months. Renaming, archiving and re-tracking exercises
and equipment. Backup and restore including photos. Both themes. Small (360dp), large and tablet
widths. Large-history performance. TalkBack and 200% font scale. A release build with R8.

## Design process (how the skills are applied)

- **frontend-design**: the subject drives the design. Plan tokens in two passes and review the plan
  against generic defaults before building. Spend boldness in one place. Copy is in plain, active
  voice.
- **taste-skill**: Setwise screens are *app screens*, so `references/app-screens.md` applies. Colour
  goes on data, not chrome. Numbers are type, not tiles. Surfaces are flat. No icons in tinted
  circles, no sparklines on KPIs, no gradients or glass. Real zeros and honest empty states. Its HTML
  inspector scripts don't run on Flutter, so its rules become golden tests and a written review
  checklist.
- **ui-ux-pro-max**: used for the accessibility, touch, form and chart rules and its Flutter stack
  guidance. Its generated preset (orange on a slate-navy dark theme with Inter) is the generic
  fitness default that the other two skills warn against, so its palette is not used.
- **logo-design**: full workflow with its audit, preview and concept-sheet scripts, and a stop at the
  concept checkpoint.

**Starting hypothesis for the identity** (to be tested in Phase 1, not decided yet): the subject is a
training memory. Its world is the paper logbook, "35 × 8" set notation, the selector pin in a
machine's weight stack (it marks where you left off), stamped plate numbers, and chalk. A logbook's
calm, a single strong typeface with tabular figures for numbers, and colour reserved for progress and
records. Not neon on black, not orange energy.
