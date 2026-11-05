# Setwise — Architecture

Status: Phase 0 proposal, extended with decisions from Phases 3, 4 and 5. Last updated 2026-11-05.

Setwise is an offline-first Android strength-training log. Everything the user records lives in one
local SQLite database on the device. There is no backend, account, or analytics.

## 1. Toolchain

| Item | Choice | Why |
| --- | --- | --- |
| Flutter | **3.47.9 stable** (Dart 3.13.7) | Current stable. The installed 3.41.6 (Dart 3.11) cannot resolve the current Riverpod 3.4, go_router 18, freezed 4 or json_serializable 6.15, which all need Dart ≥ 3.12. |
| Android minSdk | 26 (Android 8.0) | Required by Health Connect (`health` package) in Phase 5. That covers ~97% of active devices. |
| targetSdk | Latest the Flutter template sets | Play Store requirement. |
| Lints | `flutter_lints` + stricter `analysis_options.yaml` (strict casts, inference, raw types) | Catch bugs without adding a third-party rule set. |
| Localization | `flutter gen-l10n` with ARB files from day one, English only at first | No UI strings hardcoded in widgets. Cheap to set up now, expensive to retrofit. |

## 2. Layers

```
presentation   widgets, screens, controllers (Riverpod Notifiers)      ← only talks to application
application    use cases / services: StartWorkout, LogSet, ComputePRs   ← orchestrates domain + repositories
domain         immutable models, value objects, pure calculations       ← no Flutter, no Drift imports
data           repository implementations, Drift DAOs, mappers          ← implements domain interfaces
infrastructure database, file system, notifications, Health Connect     ← wrapped behind interfaces
```

Rules:

- Widgets never touch Drift, SQL, or `File`. They watch providers.
- Domain code is plain Dart, so the calculation code (e1RM, PR detection, volume, unit conversion,
  insight rules) is unit-tested without Flutter.
- Repositories are abstract classes in `domain/`, with Drift implementations in `data/`. Tests use an
  in-memory Drift database (`NativeDatabase.memory()`) rather than mocks, so SQL is tested too.
- Riverpod is the dependency-injection container. No `get_it`. Tests and previews override providers.
- Multi-row writes (finishing a workout, starting from a template, import, deleting a session) run
  inside one Drift transaction.

## 3. Folder structure (feature-first)

```
lib/
  main.dart                     ← 10 lines: bootstrap() then runApp
  app/
    bootstrap.dart              ← open DB, run migrations, seed dataset, error zones
    app.dart                    ← MaterialApp.router, theme, l10n
    router.dart                 ← go_router, StatefulShellRoute for the bottom nav
  core/
    design_system/
      tokens/                   ← colors, typography, spacing, radii, elevation, motion, sizes
      theme/                    ← SetwiseTheme (ThemeExtension) for light and dark
      components/               ← buttons, cards, sheets, dialogs, inputs, steppers, tabs, nav bar,
                                  empty/loading/error states, toasts, chart wrappers
      icons/                    ← custom icon set (SVG → widgets)
    database/
      app_database.dart         ← Drift database, schemaVersion, migration strategy
      tables/                   ← one file per table group
      migrations/               ← generated step-by-step migrations + schema dumps
      seed/                     ← bundled dataset loader (versioned upsert)
    units/                      ← Mass, Distance, Duration value objects; kg↔lb; formatting
    errors/                     ← AppFailure hierarchy, error reporter (local log only)
    time/                       ← Clock abstraction (testable "now"), local-day bucketing
    utils/
  features/
    exercises/                  ← library, search, custom exercises, aliases, variations
    organization/               ← favorites, pins, collections, tags, smart ordering
    equipment/                  ← gyms, machines, load configurations, machine settings
    workout/                    ← active session, logging, previous performance, rest timer
    history/                    ← session list, session detail, editing past sessions, trash
    progress/                   ← exercise analytics, PRs, e1RM, volume, period reports
    templates/                  ← routines, folders, start-from-template, save-as-template
    body/                       ← measurements, progress photos, comparisons
    recovery/                   ← daily check-ins, soreness, sleep, rest days
    notes/                      ← general, exercise, machine and session notes
    insights/                   ← rule-based insights over local data
    backup/                     ← JSON export/import, integrity check
    settings/
    health/                     ← Phase 5: Health Connect
  l10n/                         ← ARB files
```

Each feature folder has the same four subfolders, created only when needed:
`domain/`, `data/`, `application/`, `presentation/`.

Features may depend on `core/` and on another feature's `domain/` (e.g. `workout` reads
`exercises/domain`). They never import another feature's `presentation/` or `data/`.

## 4. Key decisions

These have long-term consequences, so they are written down before any code exists.

| # | Decision | Alternatives considered | Consequence |
| --- | --- | --- | --- |
| D1 | **Drift + SQLite**, normalized schema, step-by-step migrations generated by `drift_dev make-migrations`, with schema dumps and migration tests checked in. | Isar (unmaintained), Hive/ObjectBox (no relational queries for analytics). | Analytics are SQL aggregates over indexed tables. Every schema change needs a migration and a test, and the build enforces it. |
| D2 | **UUIDv7 text primary keys** for all user data. Slug keys for seeded reference data (`chest`, `barbell`). | Auto-increment integers. | IDs are stable across backup/restore and a future merge or sync. v7 is time-ordered, so index locality stays good. |
| D3 | **Weights are stored exactly as entered:** `load_value` + `load_unit` (`kg`, `lb`, `level`). A **generated column** `load_kg` normalizes for analytics. | Store only kg. | History shows what the user actually typed (45 lb never becomes 20.41 kg). Machines with numbered pin positions (`level`) are supported and never mixed into kg totals. |
| D4 | **Performance history is keyed by (exercise, equipment).** Two chest-press machines never share history, PRs or "last time" unless the user views "all equipment", where each point is labeled by machine and `level` loads are excluded. | Key by exercise only. | Fulfils the machine-memory requirement. An explicit "these machines are comparable" rule can be added later without changing stored data. |
| D5 | **Logged sets snapshot what they depend on:** exercise name, equipment name and tracking type are copied onto the session exercise at log time. Exercises referenced by history are archived, never deleted (FK `RESTRICT`). | Live join only. | Renaming "Bench Press" or changing its tracking type never rewrites how a 2025 workout reads. |
| D6 | **Derived data is computed, not stored:** recent/frequent exercises, previous performance, PRs, e1RM, volume, streaks and insights come from queries. A PR cache table is added only if profiling on a large synthetic history shows it is needed, and it would be rebuildable from sets. | Persist PR rows on every set. | Editing an old set can't leave stale records behind. |
| D7 | **Every set change is written to the DB immediately.** The active workout lives in the DB (`status = active`), not in memory. Rest-timer end time is persisted too. | Hold the session in state and save on finish. | Killing the app, a crash or a reboot loses nothing. On launch, an active session offers Resume. |
| D8 | **Sessions are deleted to a trash** (`deleted_at`), restorable for 30 days and then purged. Removing a set or exercise during logging offers Undo. | Hard delete. | "Never silently discard data" holds even after a mistaken confirm. |
| D9 | **Settings live in the database** (`app_settings` key/value), not SharedPreferences. | shared_preferences. | Settings are included in backups and written transactionally. One fewer dependency. |
| D10 | **Fonts and the exercise dataset are bundled as assets.** No runtime font fetching (`google_fonts` is not used). | google_fonts package. | The app looks right on first launch with no network. |
| D11 | **Backups are a versioned archive:** `setwise-backup-<date>.zip` containing `data.json` (all user tables + `formatVersion` + `schemaVersion`) and the progress photos. Import validates first, then replaces all data in one transaction, after copying the current DB file aside. | Copy the raw SQLite file. | Readable, forward-migratable and safe to restore. Encrypted backups can wrap the same archive later. |
| D13 | *(Phase 3)* **Records are computed in two ways, and neither is stored.** (1) Replay: walk an (exercise, machine)'s sets in order (exercise progress). (2) Seeded: take that scope's earlier bests as SQL aggregates (max load per rep count, max reps, duration, distance, best workout volume) and check only new sets against them (the ledger's PR marks, the overview's records for a period). A test checks that both give identical results. | A PR cache table (allowed by D6). A full replay for every view: about 130 ms at 5 years on the dev machine (386 ms reading whole rows), over the 100 ms budget. | No stale records, and no schema change. Cost follows the window shown, not the length of the history. If phones turn out too slow, the rebuildable cache stays the fallback. |
| D14 | *(Phase 3)* **One cheap change signal for finished workouts.** Every write to a workout's exercises or sets also bumps the session's `updated_at`. History, trash and all analytics re-query when an aggregate over `workout_sessions` alone changes, not on every table write. | Re-running watchers on any write to the three workout tables. | Ticking a set in the workout in progress no longer re-runs the history and analytics queries. New write paths must touch the session; a test covers every current one. |
| D12 | **One workout in progress at a time.** Starting another while one is active asks you to finish or keep the first. It never discards anything. Any number of finished sessions per day. | Allow parallel active sessions. | Simpler resume logic and no forgotten half-sessions. Two-a-days are still fully supported. |
| D15 | *(Phase 4)* **Templates are plans that get copied, never linked.** Starting a workout copies the template's rows in one transaction. Nothing done in the workout writes back. `workout_sessions.template_id` only records where the workout came from and has no foreign key: deleting a template clears it in the same transaction. Templates show exercise names as they are now; workouts keep their snapshots (D5). An exercise used in a template can be archived but not deleted. Targets are optional. When a workout starts, a set's targets are filled in but not ticked. Sets without targets fill from last time, as usual. | A foreign key on `template_id`. Linked templates, where a workout follows later template edits. | Adding the foreign key would mean rebuilding `workout_sessions`, the largest table, with its partial unique index and every child key. Skipping it keeps the v1 → v2 migration purely additive. A template can be edited or deleted at any time without changing how any logged workout reads. |
| D16 | *(Phase 4)* **Body measurements are stored in canonical units** (kg, cm, %), unlike sets (D3). Mass is shown in the default load unit, and length in a new length-unit setting (cm or in). | Store the value as entered, as sets do. | A reading is one number charted over years, and there is no machine label to stay faithful to. One unit per series keeps charts and changes simple SQL. 180 lb is stored as 81.65 kg and shown as 180.0 lb again. |
| D17 | *(Phase 4)* **Progress photos are files in the app's private storage.** The database stores only the file name. Backups carry the files under `photos/`, streamed to and from disk. A restore unpacks them into a staging folder and swaps it in only after the database restore commits. | Images as BLOBs in SQLite. | The database stays small and fast to back up and copy before a migration. A failed restore leaves both the data and the photos as they were. Data health (Phase 6) has to report orphaned files. |
| D18 | *(Phase 4)* **One `notes` table for general, exercise and machine notes**, keyed by `kind` + `ref_id` with no foreign key. The single-text notes added in Phase 2 stay as columns: workout notes, entry notes, setup notes and the machine description. The notebook reads workout notes from the sessions instead of copying them. | One notes table per kind. Moving the Phase 2 notes columns into the table. | One list, one search and one pin rule. Nothing has to migrate. Deleting a custom exercise deletes its notes in the same transaction. Pinned exercise and machine notes show while logging. |
| D19 | *(Phase 4)* **The app ensures its built-in rows exist.** For now these are the measurement types. They are inserted if missing on create, after the v2 migration and after every restore. They have slug ids, and their names are translated in the UI. | Seed them only on create. | A v1 backup restored into v2 still gets body weight and the others. The user can rename or archive a built-in type, and it is never re-added on top. |
| D20 | *(Phase 5)* **Health Connect is an opt-in, two-way sync for body weight only.** Setwise readings are written to Health Connect with their id as the client record id and `updated_at` as the version, so a write is an upsert and an edit replaces the copy. Deleting an exported reading writes a tombstone (`health_deletions`) in the same transaction; the next sync deletes the copy. Readings from other apps are imported as `source = health_connect` with the Health Connect record id, and are read-only in Setwise. Each sync re-reads the last 30 days (Health Connect's default history limit) and follows edits and deletions made there. Records written by Setwise itself are recognised by package name and never imported. Sync runs when the app starts and when it returns to the foreground, never in the background. Sync state is device state and is not backed up. | Import everything as editable copies. One-way export only. Sync in the background with WorkManager. | One reading never appears twice, and no edit is lost between the apps. Changing an imported reading means changing it at its source, which the UI says. No background permission, no extra dependency. Readings older than 30 days that change in Health Connect are not followed. |
| D21 | *(Phase 5)* **Steps are read live from Health Connect and never stored.** Daily totals use Health Connect's aggregate query, which removes overlaps between sources (phone and watch). | A daily steps table filled by sync. | Nothing to migrate, back up or keep in step. Step history is limited to what Health Connect allows (30 days without the history permission), and the step summary needs Health Connect to be reachable. |
| D22 | *(Phase 5)* **Reminders are planned, not repeating.** The next 14 days of workout reminders (chosen weekdays and time) and check-in reminders are scheduled as one-off local notifications. They are re-planned on start, on resume, when settings change, and when a workout or check-in is saved. A day with a workout already logged (or one in progress), or today's check-in done, gets no reminder. Wording is neutral: no streaks, no "you missed". If the app isn't opened for two weeks, reminders stop, and the setting says so. Scheduled inexactly, so no exact-alarm permission. | A weekly repeating notification. Exact alarms. | Reminders never nag about something already done, and nobody is pinged indefinitely after they stop using the app. Times follow the phone's current time zone when re-planned. |
| D23 | *(Phase 5)* **Insights are rules over local data, computed when shown.** Each rule is a pure Dart function over a snapshot loaded by SQL, with written thresholds. Every insight carries its evidence (the exact rows it was based on) and the rule in plain words, shown under "Why am I seeing this?". Dismissals are stored with a fingerprint of that evidence, so a dismissed insight returns only when its data changes. No scores, no advice beyond what the data shows, no colour judging body changes. | Stored insight rows generated in the background. A model or remote service. | Insights are always current and explainable, and testable without Flutter. The rule set is small and every addition needs its thresholds written down. |
| D24 | *(Phase 5)* **The home-screen widget is native (RemoteViews) and fed by the app.** The app pushes a small snapshot (the workout in progress, or the last finished one) through `home_widget`, and refreshes it whenever the workout data changes. The widget's button opens Setwise with a launch URI that Dart handles (start or resume a workout). Flutter's automatic deep linking is off. The snapshot lives in the widget's SharedPreferences, which is a derived cache, not settings (D9 still holds). | Rendering the widget from Flutter as an image. A widget that reads SQLite itself. | The widget draws in the launcher's style, light and dark, with no Flutter engine running. It shows what the app last saw; a finished workout updates it immediately. |

## 5. Dependencies

Versions were checked on pub.dev on 2026-11-05. Each one is added in the phase that first needs it,
not all up front.

**Runtime**

| Package | Version | Phase | Purpose |
| --- | --- | --- | --- |
| flutter_riverpod, riverpod_annotation | 3.4.x / 4.0.x | 1 | State management + DI |
| go_router | 18.1.x | 1 | Declarative routing, bottom-nav shell, deep links |
| flutter_svg | 2.3.x | 1 | Logo mark |
| lucide_icons_flutter | 4.0.x | 1 | One consistent outline icon set (ISC licence), so screens don't look like stock Material |
| drift, sqlite3 | 2.35.x / 3.x | 2 | Database. `sqlite3` 3.x bundles SQLite via build hooks. *(Phase 2)* `drift_flutter` was dropped: the app opens `NativeDatabase` on a known file itself, because the pre-migration copy and backup restore need the path. It sets SQLite's temp directory, the one thing `drift_flutter` added |
| uuid | 4.6.x | 2 | UUIDv7 IDs |
| intl | 0.20.x | 1 | Number/date formatting, l10n |
| path_provider | 2.1.x | 2 | DB and photo locations |
| collection | 1.19.x | 2 | Grouping/sorting helpers |
| flutter_local_notifications + timezone | 22.3.x / 0.11.x | 2 | Rest timer: a live system countdown (chronometer) and a "rest over" alert, scheduled at a UTC instant, so no timezone lookup is needed. The alert is exact when the user allows exact alarms (Android 14+ asks), otherwise inexact |
| wakelock_plus | 1.8.x | 2 | Optional "keep screen on during workout" |
| fl_chart | 1.3.x | 3 | Charts, wrapped in `SwLineChart` / `SwBarChart` / `SwRingChart`; screens never import it |
| share_plus, file_picker, archive | 13.x / 13.x / latest | 2 (end) | Backup export/import |
| image_picker | 1.2.x | 4 | Progress photos (camera or gallery), resized to 2048 px on capture |
| health | 13.3.x | 5 | Health Connect (weight, steps), opt-in |
| home_widget | 0.10.x | 5 | Home-screen widget |

**Dev**: build_runner, drift_dev, riverpod_generator, flutter_launcher_icons, flutter_native_splash,
integration_test (SDK).

*(Phase 2)* freezed, json_serializable and mocktail were not added. Domain models are small,
hand-written immutable classes; backups use plain maps. Tests run against real in-memory SQLite
instead of mocks. Any of the three can be added later if a need appears.

**Considered and not used**: google_fonts (runtime fetch, see D10), shared_preferences (D9),
sqlite3_flutter_libs (end-of-life), get_it (Riverpod covers DI), isar/hive (D1), vibration
(Flutter's `HapticFeedback` is enough).

## 6. Cross-cutting concerns

- **Errors**: repositories throw typed `AppFailure`s, controllers expose `AsyncValue`, and the design
  system renders the error state inside the block that failed. Uncaught errors go to a local rotating
  log the user can export from Settings. Nothing is sent anywhere.
- **Time**: stored as UTC epoch ms plus the session's UTC offset at start. "Which day was this
  workout" uses the offset recorded at the time, so travelling doesn't move old workouts to other
  days. A `Clock` provider makes "now" testable.
- **Units**: one `Mass` value object. The default unit is a setting, and each piece of equipment can
  override it (a lb machine in a kg gym). Increments are per equipment, with a global fallback.
- **Accessibility**: 48dp minimum targets, `Semantics` on every custom control, text scaling to 200%
  without clipping, reduced-motion respected, 4.5:1 contrast in both themes, TalkBack pass per phase.
- **Performance budget**: the logging screen rebuilds only the touched set row. History and search
  use paginated or lazy slivers. Analytics queries are tested against a generated 5-year,
  1,500-session history and must stay under 100 ms on a mid-range device.
- **Privacy**: no network permission is required by core features. `INTERNET` is not declared until
  something optional needs it. Health Connect and notification permissions are requested only when
  the user turns on the matching feature.
