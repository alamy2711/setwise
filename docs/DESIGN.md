# Setwise — Design direction

Status: Phase 1. Last updated 2026-11-05. Tokens live in `lib/core/design_system/tokens/`. This file
explains them, and when the two disagree, the code is right and this file gets updated.

## The idea

Setwise is a training memory. The objects of its world are the ones every lifter knows: the
**weight plate** (the blue 20 kg plate above all), the machine's weight stack and its selector pin,
the "35 × 8" set notation scribbled in a logbook, and chalk. The design takes its identity from those
objects instead of from the fitness-app default of neon on black and orange energy.

## Logo

**Plate S.** A weight plate, with its rim, hub and two grip slots, cut so that the solid disc reads
as an S. It is a plate first and a letter second, so it reads as training without a dumbbell. Built
on a 256 grid: plate r = 104, rim groove 86–92, hub r = 18, slots 24 tall with round inner ends.

| File (`brand/final/`) | Use |
| --- | --- |
| `setwise-symbol-black.svg`, `-white`, `-mono-1f55e0` | The mark at 32 px and larger |
| `setwise-symbol-small-black.svg` | 16–24 px. The rim groove is dropped because it would close up |
| `setwise-horizontal-*.svg` | Symbol + wordmark lockup. Clear space is the hub diameter |
| `setwise-wordmark-black.svg` | Archivo 800, width 112, outlined to paths |
| `setwise-symbol-app-icon.svg` | Launcher icon source |

Rejected on the way: a weight stack with a pin, which read as a list icon; a slotted square S, which
could belong to any tech brand; and a tally mark, which read as a hashtag and fell apart at 16 px.
Concept sheets are in `brand/concepts/`.

## Direction v2: visual first (2026-11-05)

The Phase 1 direction (a calm paper logbook, colour only on data, numbers as type) read as a text
app. The owner asked for a modern, visual app that works at a glance mid-workout. **This section
overrides anything below it that disagrees.** Choices made with the owner: plate orange, dark by
default, body map plus equipment icon for every exercise, one exercise at a time while training.

**Principles**

1. **See, don't read.** Every exercise shows a body map with the worked muscles lit
   (`SwBodyMap`, cropped with `focus: true` in thumbnails) and its equipment icon
   (`SwIcons.forEquipmentKind`). Progress leads with a chart or a body heatmap, not a list.
2. **Tap, don't type.** Steppers, chips, big buttons and last time's values accepted in one tap.
   The keyboard appears only for numbers and for names the user chooses to give.
3. **One thing per screen region.** Big numbers (`numberXL` / `numberL`: condensed, heavy) carry
   the answer. Captions and help text are the exception: at most one short line, and none where
   the visual explains itself.
4. **Everything near the thumb.** The main action is a full-width plate-orange button at the
   bottom of the screen. Secondary actions sit in a sheet behind `…`.
5. **Defaults over settings.** Add a setting only when a default can't serve most people.

**Colour.** Plate orange `#FF6A33` on graphite (dark, default) and `#C2320A` on light grey. The
accent now fills the main action as well as data: ticked sets, records, today's values, the chart
line. Neutrals are cool graphite. All text pairs still pass 4.5:1 (`test/core/design_system/
tokens_test.dart`).

**Type.** Archivo stays. Figures and titles use its condensed widths (75–88) at 760–850 weight:
`numberXL` 44, `numberL` 28, `title` 30. Body text is unchanged.

**Shape.** Cards 22, controls 14, sheets 28, buttons 56 tall and pill-shaped where they stand
alone.

**Icons.** Hugeicons stroke rounded everywhere (`SwIcons`, `SwIcon`); no other icon set. Gym
things hugeicons lacks are drawn in its style (24 grid, 1.5 stroke, round caps and joins): barbell,
EZ bar, Smith machine, bands, pull-up bar, weight stack, plate, drop set, superset, rest timer,
backspace. New ones go in `lib/core/design_system/icons/sw_icons.dart` in the same format.

**Body map.** Anatomy art by Ryan Graves (CC BY 4.0, via `flutter_body_atlas`), parsed once and
painted in theme colours (`lib/core/design_system/body/`). The 17 dataset muscles map onto its
paths; the art has no erector spinae, so the lower back lights the back-view oblique beside it.

What follows is the Phase 1 record, kept for its reasoning; v2 wins where they differ.

## Colour

One ground, one ink, one accent. The accent is **plate blue**, and it goes on data: today's values,
completed sets, records and the chart line. It is never used on chrome. The main action is filled
with ink, not with the accent.

| Role | Light | Dark | Use |
| --- | --- | --- | --- |
| ground | `#F3F4F2` chalk | `#000000` | Screen background. A cool chalk, not cream |
| surface | `#FFFFFF` | `#141414` | Cards and sheets. Separated by a tone step, with no borders or shadows |
| raised | `#ECEEEB` | `#1F1F1F` | Inputs, pressed states, secondary buttons |
| line / lineStrong | `#E2E4E1` / `#C8CBC7` | `#262626` / `#3A3A3A` | Row rules / control outlines |
| ink | `#131415` iron | `#F2F2F0` | Text, primary button fill |
| muted / faint | `#565B5F` / `#63686B` | `#B0B0AE` / `#8E8E8C` | Secondary text / meta and "last time" ghost values. Both pass 4.5:1 |
| accent | `#1F55E0` plate blue | `#7097FF` | Data, completion, records |
| positive / negative | `#1E7A4C` / `#C2262C` | `#42C07D` / `#F2606E` | Better/worse than last time, destructive actions |

All text roles were checked at ≥ 4.5:1 on ground, surface and raised in both themes.

**Charts** *(Phase 3)*. `chartSeries` is six categorical colours in a fixed order. The first is the
accent, followed by orange, teal, violet, magenta and ochre. There is no red or green, so a line
never reads as better or worse. Each colour is at least 3:1 against surface, and the set was
checked with the dataviz validator for colour-blind separation in both themes. `chartMuted` greys
the bars that aren't highlighted, for example past weeks next to the current one. One gap: the
dark accent is lighter than the validator's ceiling (0.695 against 0.67). It is kept because the
accent is the brand's data colour. Charts have no area fills or gradients; lines are 2 px, and dots
have a surface ring.

**Records** are data, so they get the accent: a small "PR" under the set badge in the ledger and in
record lists.

## Type

One family, **Archivo** (OFL, bundled), using its width axis:

- Text is set at width 100.
- **Numbers are set at width 112, with tabular figures and a slashed zero.** That's the stamped look
  of plate numerals, and it keeps columns of kg and reps aligned.
- Sizes are 12 / 13 / 15 / 17 / 24 / 32. App titles are 24, never display size. Weights run
  400–700, and 800 appears only in the wordmark.
- Sentence case everywhere. No tracked uppercase labels.

## Shape, space, motion

- **Radius** uses the soft family: cards 18, controls 12, sheets 26, chips and toggles fully round.
- **Spacing** sits on a 4 pt base, with a 16 pt screen gutter.
- **Elevation**: nothing at rest has a shadow. Sheets, dialogs and toasts float with one soft shadow
  in light mode, and with a tone step in dark mode.
- **Motion** is 120 / 200 / 320 ms with an emphasized ease-out. Motion only answers an action:
  completing a set, opening a sheet, a toast arriving. Reduced-motion settings make every duration
  zero.
- **Touch targets** are at least 48 dp. Every custom control has semantics and a visible focus ring
  for keyboards.

## The one element only Setwise has

**The set ledger.** Each exercise in a workout shows *last time* beside *today*, set by set. Last
time's values sit in faint ink, marked with a small pin dot, the selector pin from the logo
exploration. One tap on a set accepts them. Once you change a value, today's figure turns ink, and the
difference from last time (+2.5 kg, +1 rep) appears in positive or negative. Every set shows its own
progress at the moment you log it.

## Self-review against generic defaults

| Generic default | What Setwise does instead |
| --- | --- |
| Orange or neon accent on navy/black | Plate blue on chalk, and on true neutral black |
| Inter or Geist | Archivo, using its width axis for numbers |
| KPI tiles with icons in tinted circles | Numbers set as type, label above value |
| Accent-filled buttons everywhere | An ink primary button. The accent marks data only |
| Dumbbell logo | A plate that reads as an S |
| Shimmer skeletons, illustrated empty states | Flat bars at real size, one-sentence empty states with an action |
