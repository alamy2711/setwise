# Setwise — Database schema

Status: schema version 3 implemented in Phase 5 (`lib/core/database/`, dumps in
`drift_schemas/setwise/`). Last updated 2026-11-05.

**What each version contains.** v1 (Phase 2) holds reference data, exercises, aliases, muscles,
favourites, pins, gyms, equipment, exercise–equipment links, sessions, session exercises, sets
and settings. v2 (Phase 4) adds the template, collection, tag, body, recovery and notes tables and
one index on `workout_sessions(template_id)`. The v1 → v2 step only creates tables and indexes and
inserts the built-in measurement types (D19), so no existing row is rewritten. v3 (Phase 5) adds
four columns to `body_measurements` for Health Connect (D20), the `health_deletions` tombstones and
`insight_dismissals` (D23). The v2 → v3 step only adds columns with defaults, one partial index and
two tables. Search history is not built. Differences from the original proposal are marked *(v1)*,
*(v2)* or *(v3)* below.

SQLite through Drift. `PRAGMA foreign_keys = ON`, WAL journal. The decisions behind this design
(D1–D24) are in [ARCHITECTURE.md](ARCHITECTURE.md#4-key-decisions).

## Conventions

- `id TEXT` primary keys: UUIDv7 for user data, slugs for seeded reference rows.
- Timestamps are `INTEGER` UTC epoch milliseconds: `created_at`, `updated_at` on every mutable table.
- `sort_key TEXT` uses fractional indexing, so reordering writes one row instead of renumbering all of
  them.
- Booleans are `INTEGER 0/1`. Enums are `TEXT` with a `CHECK` constraint, so a backup is readable.
- History tables use `ON DELETE RESTRICT` toward catalog rows (exercises, equipment). Child rows use
  `ON DELETE CASCADE` toward their parent (sets → session exercise → session).
- No derived statistics are stored (D6). `load_kg` is a SQLite generated column, not a stored copy.

## Entity overview

```
muscle_groups ─┐                    gyms
equipment_kinds┤                     │
categories ────┤                     ▼
               ▼                  equipment ◄──── exercise_equipment ────► exercises
           exercises ◄── exercise_muscles                                  ▲  ▲  ▲
               ▲  ▲  ◄── exercise_aliases                                  │  │  │
               │  └───── variation_of_id (self)                            │  │  │
               │                                                           │  │  │
   favorites / pins / collection_items / exercise_tags ────────────────────┘  │  │
                                                                              │  │
workout_sessions ──< session_exercises ──< workout_sets                        │  │
       │                    └─ exercise_id, equipment_id ──────────────────────┘  │
       └─ template_id (SET NULL)                                                  │
workout_templates ──< template_exercises ──< template_sets                        │
                           └─ exercise_id ────────────────────────────────────────┘
```

## Reference data (seeded from the bundled dataset, versioned)

**muscle_groups**: `id` slug, `name`, `region` (`upper` | `lower` | `core`), `sort_key`.

**equipment_kinds**: `id` slug (`barbell`, `dumbbell`, `cable`, `machine`, `kettlebell`, `bands`,
`bodyweight`, …), `name`, `default_load_mode`.

**categories**: `id`, `name`, `is_custom`, `sort_key`. Seeded rows plus the user's own categories.

**dataset_meta**: `key`, `value`. Holds the bundled dataset version and the attribution text.

## Exercises

**exercises**

| Column | Type | Notes |
| --- | --- | --- |
| id | TEXT PK | UUIDv7 for custom exercises; a stable derived id for bundled ones |
| source | TEXT | `bundled` \| `custom` |
| source_key | TEXT UNIQUE NULL | The dataset's own id. Used to upsert when the dataset updates |
| name | TEXT | Dataset-owned for bundled rows |
| custom_name | TEXT NULL | User rename. Never touched by dataset updates |
| category_id | TEXT FK | |
| equipment_kind_id | TEXT FK NULL | Generic kind; a specific machine is in `equipment` |
| tracking_type | TEXT | `weight_reps`, `bodyweight_reps`, `weighted_bodyweight`, `assisted_bodyweight`, `reps_only`, `duration`, `weight_duration`, `distance_duration` |
| mechanic, force, level | TEXT NULL | From the dataset |
| instructions | TEXT NULL | JSON array of steps |
| media_key | TEXT NULL | Asset path of a bundled image, if any |
| license_code, license_author | TEXT NULL | Per-entry attribution for bundled data (e.g. `CC-BY-SA 4`, author). Shown on the detail screen |
| variation_of_id | TEXT FK NULL | Self-reference: "Incline DB Press" is a variation of "DB Press" |
| default_rest_seconds | INTEGER NULL | Overrides the global rest default |
| search_text | TEXT | *(v1)* Normalized name, custom name and aliases in one indexed column. Kept in sync by the repository and the seeder |
| archived_at | INTEGER NULL | Hidden from pickers. History is kept (D5) |
| created_at, updated_at | INTEGER | |

**exercise_muscles**: `exercise_id`, `muscle_id`, `role` (`primary` | `secondary`). PK is
(exercise_id, muscle_id).

**exercise_aliases**: `id`, `exercise_id`, `alias`, `is_custom` *(v1)*. "Chest fly", "Pec deck" and
"Butterfly" can all find the same exercise. Dataset updates replace only rows with `is_custom = 0`.

Search matches a normalized (lowercased, accent-folded) name, custom name and aliases. About 1,000
rows make an indexed `LIKE` search instant. FTS5 is only added if that stops being true.

## Personal organization

| Table | Columns | Notes |
| --- | --- | --- |
| exercise_favorites | exercise_id PK, created_at | |
| exercise_pins | exercise_id PK, sort_key | User-ordered |
| collections | id, name, sort_key, created_at, updated_at | "Machines I usually use" |
| collection_items | collection_id CASCADE, exercise_id CASCADE, sort_key, created_at | PK is the pair. Counts leave out archived exercises |
| tags | id, name, created_at, updated_at | *(v2)* Unique index on `name COLLATE NOCASE`. No `color_key`: colour is for data, not labels (DESIGN.md) |
| exercise_tags | exercise_id CASCADE, tag_id CASCADE | PK is the pair. The library filter matches any of the chosen tags |
| search_history | id, query, created_at | Not built yet |

Recent and frequent exercises are queries over `session_exercises` joined to finished sessions in the
last 90 days. They are not stored. The library's "recently used" and "most used" orders use the
same query over all time, re-run only when the finished-workouts change signal moves (D14). The
chosen order is the `library.sort` setting.

## Equipment and gyms

**gyms**: `id`, `name`, `notes`, `archived_at`, timestamps.

**equipment** is a specific machine or implement the user owns or uses.

| Column | Notes |
| --- | --- |
| id, name | "Chest press — Machine A" |
| equipment_kind_id | FK |
| brand, model | Optional |
| gym_id | FK NULL |
| load_unit | `kg` \| `lb` \| `level` (pin number / stack position). Overrides the default unit |
| base_load | Bar, sled or carriage weight in `load_unit`, NULL if none |
| increment | Step for the +/- controls, NULL means use the global default |
| available_loads | JSON array NULL, for stacks with uneven steps (5, 10, 12.5, 15 …) |
| notes, archived_at, timestamps | |

**exercise_equipment**: `exercise_id`, `equipment_id`, `setup_notes` ("seat 4, back pad 2"),
`sort_key`. Links which machines the user does an exercise on. The setup note is shown while
logging.

## Workouts

**workout_sessions**

| Column | Notes |
| --- | --- |
| id | |
| title | NULL means a title is generated from the muscles trained |
| status | `active` \| `finished`. A partial unique index allows at most one `active` row (D12) |
| started_at, ended_at | ended_at NULL while active |
| utc_offset_minutes | Offset at start. Day bucketing uses it |
| gym_id | FK NULL |
| template_id | TEXT NULL. Provenance only, with no foreign key (D15). Partial index where not NULL |
| notes | |
| rest_timer_ends_at | INTEGER NULL. Lets the rest timer survive process death |
| rest_timer_total_ms | INTEGER NULL *(v1)*. The rest length, for the progress bar after a restart |
| deleted_at | Trash (D8) |
| created_at, updated_at | |

**session_exercises**

| Column | Notes |
| --- | --- |
| id, session_id | FK CASCADE |
| exercise_id | FK RESTRICT |
| equipment_id | FK NULL RESTRICT |
| sort_key | Exercises in any order, reorderable |
| exercise_name_snapshot, equipment_name_snapshot, tracking_type_snapshot | D5 |
| superset_key | NULL, or a shared value grouping a superset |
| rest_seconds | NULL means use the exercise or global default |
| notes, created_at, updated_at | |

**workout_sets**

| Column | Notes |
| --- | --- |
| id, session_exercise_id | FK CASCADE |
| sort_key | |
| set_type | `warmup` \| `working` \| `drop` \| `failure` \| `backoff` |
| load_value | REAL NULL. External load; for assisted exercises, the assistance |
| load_unit | `kg` \| `lb` \| `level` NULL |
| load_kg | GENERATED: `kg` → value, `lb` → value × 0.45359237, otherwise NULL |
| reps | INTEGER NULL |
| duration_ms, distance_m | NULL unless the tracking type uses them |
| rpe | REAL NULL, 1–10 in 0.5 steps (CHECK) |
| rir | INTEGER NULL, 0–10 (CHECK) |
| completed_at | NULL means planned/uncompleted. Undo clears it |
| notes, created_at, updated_at | |

Indexes: `workout_sets(session_exercise_id, sort_key)`,
`session_exercises(exercise_id, equipment_id)`, `session_exercises(session_id, sort_key)`,
`workout_sessions(started_at) WHERE deleted_at IS NULL`.

**"Previous performance"** for an exercise on a machine is the most recent *finished*, non-deleted
session containing the same (exercise_id, equipment_id) with at least one completed set. If there
is none, it falls back to the same exercise on any equipment, labeled with that machine's name.
"No machine" is its own key (`equipment_id IS NULL`). When a finished workout is edited, only
sessions that started before it count. Today's sets are matched to last time's by set type and
position: today's second working set is compared with last time's second working set, so adding a
warm-up doesn't shift every comparison.

**Change signal** *(Phase 3, D14)*. Every write to a workout's exercises or sets also updates
`workout_sessions.updated_at`. History, trash and analytics re-query only when
`COUNT/SUM(updated_at, started_at, ended_at, deleted_at)` over finished sessions changes. Integer
sums are used so the value stays exact.

**Analytics rules** *(Phase 3)*. Stats count completed sets that are not warm-ups. Volume is
`load_kg × reps` on `weight_reps` and `weighted_bodyweight` exercises only: assistance isn't work,
and `level` loads have no kg. The history list's volume follows the same rule. e1RM is estimated
only for `weight_reps` sets of 1–12 reps. A workout belongs to the local day it started on
(`started_at + utc_offset_minutes`). Range queries bound `started_at` by ±14 h first, so the
`started_at` index is used.

**Finishing a workout** removes rows that hold no data: sets that are not ticked and have no values,
then exercises left without sets. A set with values that isn't ticked is kept as "not done" and is
ignored by stats. **Discarding** an active workout deletes it only when no set was ticked; otherwise
it goes to the trash.

## Templates

| Table | Columns |
| --- | --- |
| template_folders | id, name, sort_key, timestamps |
| workout_templates | id, folder_id NULL (SET NULL), name, notes, sort_key, archived_at, timestamps |
| template_exercises | id, template_id CASCADE, exercise_id RESTRICT, equipment_id NULL (SET NULL), sort_key, superset_key, rest_seconds, notes, timestamps |
| template_sets | id, template_exercise_id CASCADE, sort_key, set_type, target_load_value, target_load_unit, target_reps, target_duration_ms, target_distance_m, timestamps |

*(v2)* The proposal had a rep range (`target_reps_min` / `target_reps_max`) and `target_rpe`. One
target rep count was built instead, because a target becomes the set's entered reps when the
workout starts, and a range can't do that. A range can be added later as its own columns.

Starting a workout from a template copies rows into the session in one transaction (D15). The
session gets the template's name as its title and `template_id` as provenance. Each exercise gets
fresh snapshots, a new superset key per group, the template's rest and notes, and the template's
sets with their set types. Target values are entered but not ticked. A set without targets starts
empty and shows last time's values, as any set does. The template is never changed by the workout.
"Save as template" copies the other way: exercises, machines, order, supersets, rest and set
types. It copies today's values as targets only on request, and never copies that day's notes.
Deleting a folder moves its templates out of any folder. Deleting a template clears
`template_id` on its workouts and changes nothing else.

## Body, recovery and notes

| Table | Columns | Notes |
| --- | --- | --- |
| measurement_types | id, name, kind (`mass` \| `length` \| `percent`), is_custom, sort_key, archived_at, timestamps | Built-in (D19), with slug ids: body_weight, body_fat, waist, chest, hips, arms, thighs. A custom type with readings is archived, not deleted |
| body_measurements | id, type_id RESTRICT, measured_at, utc_offset_minutes, value ≥ 0, note, timestamps; *(v3)* source (`setwise` \| `health_connect`, default `setwise`), external_id NULL, external_origin NULL, exported_version NULL | Canonical units: kg, cm, % (D16). Index (type_id, measured_at). *(v3)* Unique partial index on external_id. Imported readings carry the Health Connect record id and the writing app's package, and are read-only. `exported_version` is the `updated_at` last written to Health Connect (D20) |
| progress_photos | id, taken_at, utc_offset_minutes, file_name UNIQUE, pose (`front` \| `side` \| `back` \| `other`) NULL, note, timestamps | The files live in the app's private storage (D17). Only the file name is stored, limited to `[A-Za-z0-9_-]` plus an image extension |
| daily_checkins | id, day (`YYYY-MM-DD` UNIQUE, local), sleep_minutes (0–1440), energy (1–5), is_rest_day, note, timestamps | One per calendar day. Saving one with nothing in it deletes it |
| soreness_entries | checkin_id CASCADE, muscle_id, level (1–3) | *(v2)* PK is (checkin_id, muscle_id), with no id column. Levels: a little, sore, very sore |
| notes | id, kind (`general` \| `exercise` \| `equipment`), ref_id NULL, body, pinned, timestamps | `CHECK ((kind = 'general') = (ref_id IS NULL))`. Index (kind, ref_id). No `session` kind: workout notes stay on the workout (D18) |

Pinned exercise notes show while logging that exercise, and pinned machine notes show while logging
on that machine.

## Phase 5: Health Connect and insights (v3)

| Table | Columns | Notes |
| --- | --- | --- |
| health_deletions | client_record_id PK, deleted_at | A reading that had been copied to Health Connect and was then deleted in Setwise. Written in the same transaction as the delete; the next sync deletes the copy and the row (D20). Undo removes it |
| insight_dismissals | key PK, fingerprint, dismissed_at | `key` = rule + subject (`plateau:<exercise>:<equipment>`). The insight stays hidden while its current fingerprint equals the stored one (D23) |

Steps are read from Health Connect when shown and never stored (D21). Insights are computed when
shown (D6, D23); only dismissals are stored.

**Device state is not backed up.** `health_deletions` and `body_measurements.exported_version`
describe this phone's Health Connect, so exports leave them out. A restore keeps this phone's
tombstones, and adds one for every reading this phone had exported that the backup doesn't bring
back. Restored readings have no `exported_version`, so they are offered to Health Connect again: an
upsert by client record id, which never duplicates.

## Settings

**app_settings**: `key TEXT PK`, `value TEXT` (JSON). This covers the default unit, global
increments, rest defaults, auto-start rest, theme, the e1RM formula, keep-screen-on (D9), and from Phase 4 the length unit for body
measurements (`unit.length`) and the library order (`library.sort`). Phase 5 adds `health.enabled`,
`health.lastSyncAt`, `reminder.workout.enabled`, `reminder.workout.days` (ISO weekdays, `"1,3,5"`),
`reminder.workout.minutes` and `reminder.checkin.minutes` (minutes after local midnight),
`reminder.checkin.enabled` and `insights.enabled`.

## Migrations and integrity

- `schemaVersion` starts at 1. Every change goes through `dart run drift_dev make-migrations`, which
  writes a schema dump, a typed step migration and a test that migrates real data from every older
  version.
- Before running any migration, the database file is copied to `backups/pre-migration-v<N>.sqlite`.
  The last 3 copies are kept.
- The dataset seed is idempotent. It upserts by `source_key`, only writes dataset-owned columns, and
  never deletes a bundled exercise that history references. Exercises removed upstream are archived.
- Settings → Data health runs `PRAGMA integrity_check` and `PRAGMA foreign_key_check`, and reports
  orphaned photo files.
- Backups (D11, D17) are `data.json` plus `photos/<file_name>` for every photo row whose file
  exists. Photos are stored uncompressed in the zip, which is streamed to and from disk. A restore
  refuses entries that aren't plain photo names, unpacks the photos to a staging folder, restores
  the rows in one transaction, and only then swaps the photo folder.
