# D.16b The sign-in's components, drawings and fox

Status: Done · Tier: T2, its changes to `scripts/verify.mjs` and `classify-changes.mjs` reviewed as T0 (CI) · Branch: `feat/sign-in-components`
Spec: [design method](../process/design-method.md) §3 to §5; [brand](../brand/README.md) «Which drawing a screen uses», «How the fox moves»; CU §5.2 items 1 to 6 · Definition of done: design method §5 for each component

## Goal

Every part of the approved sign-in drawing exists and can be tried in a workshop app, by day and by night: the buttons, the phone field, the code cells, the country picker, and the fox who blinks and moves in one piece.

## Plan

**Over the size of workflow §3.1 (45 files) by the owner's decision of 2026-12-25,** who asked for fewer slices. Four checkpoints, each committed and pushed green with "Stopped at" current, so a fresh session can take over at any of them.

The approved drawing is the prototype `.claude/state/signin/v2/`, on the owner's machine only, git-ignored. Look at it rendered; its code never enters the repository, and the folder is never deleted.

### Checkpoint 1: the first components and their workshop

1. `core_ui`: the button (main, second, quiet; busy with three dots), the round icon button, the note line and the icons. Plain values and callbacks, texts from the caller, tokens only.
2. `widgetbook` 3.25.0 in a new workspace member, `packages/core_ui/widgetbook`.
3. Goldens with `alchemist` 0.15.0 (supports `material_ui`), its CI goldens only: text becomes blocks, so neither the platform nor the brand's fonts, absent from pull requests, change them.
4. `scripts/raw-values.mjs`, run by `verify.mjs`: refuses raw colours, sizes and text styles in `core_ui/lib` and in a list of designed folders. The pull request has `## Checks changed`.

### Checkpoint 2: the entry fields

5. One real, transparent text input under drawn digits, so the system keyboard, paste and screen readers work. The phone field accepts `+`, shows the country chip, dots for the digits still missing, and a tick when complete; the code field has six cells, 3 and 3.
6. The sheet and the country picker: the pinned countries, the last one used, all of them, search, no result.

### Checkpoint 3: the missing drawings

Start here in parallel: the three new pictures are made and shown to the owner at the beginning of the slice, so the wait for approval runs beside checkpoints 1 and 2.

7. First commit: the eyes-shut patches of the nine existing scenes, scaled from the prototype's frame (1254) to the repository's (1024), as `fox-scene-<name>-eyes-shut.svg`; and the approved drawing of `offline`, newer than the repository's. Sources: `.claude/state/signin/poses/scenes.json` (paths and clip), `poses/svg/*-c.svg` and `code_wrong-d.svg`.
8. Three new scenes, since the existing ones smile beside an error or say the customer's own connection is down: `code-expired`, `code-not-sent`, `app-not-verified` (the pose of `update`, another face). By the brand's rule: Codex with the character sheet and the closest drawing as references; the owner approves the pictures; then Figma's Vectorize, **allowed by the owner for these three only**; an eyes-shut drawing each.

### Checkpoint 4: the fox in the customer app (`apps/customer/lib/src/fox/`)

9. `docs/brand/character/` stays the only source. `scripts/fox-layers.mjs` cuts each scene into layers in `apps/customer/assets/fox/`, all in one frame: the drawing without the parts that act, each acting part, the eyes-shut patch. A test fails when they are stale. Only things he holds are separated, never the fox.
10. `vector_graphics` 1.3.2, with `vector_graphics_compiler` 1.3.10 as an asset transformer, so the phone parses no XML. **Prove first** that the transformer works in `flutter test` and in a release build; if not, `flutter_svg` 2.6.0.
11. He is laid out at one fixed size, inside a `RepaintBoundary`, and moves only by `Transform`: the package keeps a raster per layout size, and a changing size would redraw about 230 paths on every frame. The next scene loads ahead.
12. `FoxMotion` springs, one movement under two seconds per event; the blink is a timer, stopped while the screen is hidden; reduced motion shows him still, in the right state.

| State                                                                      | Scene                    |
| -------------------------------------------------------------------------- | ------------------------ |
| Asking; typing the number                                                  | `number-ask`             |
| Empty, short, long, landline, wrong prefix, unknown code                   | `number-short`           |
| `not_on_whatsapp`                                                          | `number-not-on-whatsapp` |
| No answer, 5xx, `failed`                                                   | `offline`                |
| `hourly_limit`, `daily_limit`, `ip_limit`, `abroad_limit`, `attempts_used` | `code-attempts-spent`    |
| `unavailable`                                                              | `code-not-sent` (new)    |
| `app_check_failed`                                                         | `app-not-verified` (new) |
| Code sent; typing the code                                                 | `code-sent`              |
| Resend open, nothing typed                                                 | `code-not-arrived`       |
| `wrong_code`                                                               | `code-wrong`             |
| `code_expired`                                                             | `code-expired` (new)     |
| Verified                                                                   | `number-verified`        |

Files (45; the lists overlap by five):

- Checkpoint 1 (21): `core_ui` `button.dart`, `round_button.dart`, `note.dart`, `icons.dart`, `core_ui.dart`, `pubspec.yaml`, `flutter_test_config.dart`, three tests; the workshop's `pubspec.yaml`, `analysis_options.yaml`, `main.dart`, three pages; the root `pubspec.yaml`; `raw-values.mjs`, its test, `verify.mjs`, `classify-changes.mjs` if the new member needs it.
- Checkpoint 2 (14): `digit_entry.dart`, `phone_field.dart`, `code_field.dart`, `sheet.dart`, `country_picker.dart`, `core_ui.dart`; four tests; three workshop pages, `main.dart`.
- Checkpoint 3: `docs/brand/README.md` and the drawings.
- Checkpoint 4 (15): `fox-layers.mjs`, its manifest and test, `verify.mjs`; `fox.dart`, `fox_scene.dart`, `fox_motion.dart`, `fox_parts.dart`; the customer `pubspec.yaml`; three tests; one workshop page, the workshop's `main.dart` and `pubspec.yaml`. If the workshop cannot import an app, a debug-only page in the customer app instead.

Tests written first (locked in the red phase of each checkpoint):

- Components: one golden per state by day and by night; 48 dp targets; 130% text; long Arabic. `raw-values`: refuses a raw colour, size and text style, passes tokens.
- Fields: typing, deleting and pasting through the real input; left to right inside an Arabic page; Arabic-Indic digits; error, full, closed and busy; search by Arabic name, English name and code; no result; the screen reader's labels.
- Fox: the layers together rebuild the source; the right part shows for n digits; one movement per event, under two seconds; nothing moves at rest but the blink; reduced motion is still; no timer after disposal; the raster is made once while he moves.

## Stopped at

Done; its pull request carries everything.

## Evidence

- `pnpm verify`, whole, since `scripts/verify.mjs` changed: every step passed, the server's and the Flutter tests included.
- The workshop, by day and by night, looked at as rendered: every component state, the twelve scenes, the three new ones arriving, a repeated mistake, typing and deleting in both fields. No test builds or opens it: it is only analysed.
- `reviewer` on the code, three rounds: one blocking defect found in the second (a repeated mistake restarted what he holds) and fixed with a test. `reviewer` on the scripts at high, three rounds: the last without findings. `security-reviewer`: no findings. `critic`, two rounds: nothing high or medium left; what is the owner's to decide is listed in [D.16c](D.16c-customer-sign-in-screen.md).
- The asset transformer works in `flutter test`, in the web build and in a release APK built on this machine.
- Four locked tests were changed with the owner's yes (2026-12-25), none weaker.
- Differences from the plan: the badge of `code-not-sent` does not move, since its edge is one shape with the edge of the fox; `scripts/fox-layers-refusals.test.mjs` is one more file.

## Before deploying

Nothing.

## To check on staging

Nothing new: no screen uses these yet. The owner opens the workshop on this machine.

## Notes for the next session

- May run beside [D.16a](D.16a-sign-in-server-and-logic.md): no hand-written file is shared.
- Two things the design method asks for wait for D.16c: the first use in an owner-approved screen, and the designed-folders list naming `apps/customer/lib/src/sign_in/`.
- The repository's `fox-scene-sign-in` is also older than the approved `key` drawing; it belongs to the guest's «طلباتي», not to this screen.
