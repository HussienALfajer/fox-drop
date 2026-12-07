# DS.2 Flutter theme and icons

Status: Done · Tier: T1 · Branch: `feat/core-theme`
Spec: [`docs/design/README.md`](../design/README.md) "Method", [`docs/design/06-tokens.md`](../design/06-tokens.md), [`docs/design/06-icons.md`](../design/06-icons.md), [`docs/design/rules.md`](../design/rules.md) "Tokens" and "Icons" · Definition of done: `packages/core_theme` and the icons of `packages/core_ui` are generated from the committed JSON and equal it value for value; `verify` fails on a stale generated file.

Rollout step 2, part 2 of 4. Needs DS.1 merged (the JSON, the package and the verify step).

## Goal

The Flutter apps can read every token as generated Dart (colours in light and dark, scales, text styles) and draw the 18 approved icons, with no value typed by hand.

## Plan

1. **Dart format** `packages/design-tokens/formats/dart.mjs`, writing `packages/core_theme/lib/src/generated/`, then `dart format` with the pinned SDK so the step is stable:
   - `FoxColors extends ThemeExtension<FoxColors>`: one field per role, the constants `light` and `dark`, `copyWith` and `lerp`.
   - `FoxSpace`, `FoxRadius`, `FoxStroke`, `FoxSize`: `static const double` per variable.
   - `FoxTextStyles`: one `TextStyle` per text style: the family from `font/family/base`, weight, size, `height` = line height / size; for `body/md-underline` the underline, its thickness and as much of the 4 px offset as Flutter allows (verify early, note the gap if any).
   - Identifiers are the variable's ANDROID and iOS code syntax as exported (camelCase); the build fails on a missing or a colliding name.
2. **Icons.**
   - `scripts/figma/export-icons.js` (read-only, after `prelude.js`): for each `Icon/<name>` of «Fox Drop · Components», the path data of its `glyph` and `ember` layers in the 24 grid. Verify early that the path data is absolute (transforms applied).
   - `scripts/figma/save-tokens.mjs` learns this result and writes `packages/design-tokens/icons.json`.
   - `packages/design-tokens/formats/icons.mjs` generates `packages/core_ui/lib/src/generated/fox_icons.dart`.
   - `packages/core_ui/lib/src/fox_icon.dart`: `FoxIcon(FoxIcons.plus, size:, glyph:, ember:)` draws the two layers as strokes of `stroke/medium` that stay the same width at every size; its colours come as a pair, the quiet pair by default (`06-icons.md`); the ember is not mirrored in right to left.
3. **Workspace.** Root `pubspec.yaml` adds `packages/core_theme` and `packages/core_ui`; DS.1's verify step widens its paths to the two Dart outputs.

Files (hand-written count, about 22, two layers: tooling and Flutter):

- Design tokens (4): `formats/dart.mjs`, `formats/icons.mjs`, `build.mjs`, `test/build.test.mjs`.
- Tooling (3): `scripts/figma/export-icons.js`, `scripts/figma/save-tokens.mjs`, `scripts/figma/save-tokens.test.mjs`.
- `core_theme` (4): `pubspec.yaml`, `analysis_options.yaml`, `lib/core_theme.dart`, `test/core_theme_test.dart`.
- `core_ui` (5): `pubspec.yaml`, `analysis_options.yaml`, `lib/core_ui.dart`, `lib/src/fox_icon.dart`, `test/fox_icon_test.dart`.
- Root (2): `pubspec.yaml`, `scripts/verify.mjs`.
- Docs (4): `docs/code/packages/core_theme.md`, `docs/code/packages/core_ui.md`, `docs/code/packages/design-tokens.md`, `docs/roadmap.md`.
- Apart: `icons.json`, the generated Dart, the lockfile.

Tests written first (locked in the red phase):

- `packages/design-tokens/test/build.test.mjs`: the Dart output holds every role in both modes, names from the code syntax; a collision fails the build.
- `packages/core_theme/test/core_theme_test.dart`: `FoxColors.light.bgCanvas` is ivory and `.dark` black; every value equals the JSON read in the test; `lerp` at 0 and 1; text style heights.
- `packages/core_ui/test/fox_icon_test.dart`: 18 icons; the stroke width is the same at 16 and 24; the ember is not mirrored under `TextDirection.rtl`.

## Stopped at

Done: built, checked and reviewed; the pull request is open.

## Deviations from the plan

- `icons.json` lives at `packages/design-tokens/tokens/icons.json`, not beside `tokens/`: the edit guard and the size count already treat `tokens/` as generated.
- The build does not run `dart format`: CI's format job, where the tokens step runs, has no Dart SDK. `formats/dart.mjs` writes the text as the formatter does (`fits`), and the workspace's `dart format` check is the backstop.
- `packages/core_theme/test/generated/fox_tokens_by_name.dart` is generated too, so that the Dart test can compare every value with the JSON (Dart has no reflection).
- The underline of `body/md-underline`: Flutter's `TextStyle` has no offset and its thickness is a factor of the font's; the style is underlined and the 4 px offset and 1.5 px thickness are constants for the Link widget (DS.4).
- The locked `fox_icon_test.dart` was corrected (2026-12-08): colours are compared by their 8-bit value, because `Paint` stores float32 (owner's approval); then, in the same harness, the test app's theme animation was set to zero, so that a theme changed between two pumps applies at once (reported to the owner in the slice's report), and its helper became private for a lint. No assertion was removed or loosened.

## Evidence

- Node: `node --test packages/design-tokens/test/build.test.mjs scripts/figma/save-tokens.test.mjs scripts/classify-changes.test.mjs scripts/turbo-inputs.test.mjs scripts/verify-support.test.mjs`: all pass.
- Flutter: `flutter test` in `packages/core_theme` (7 passed) and `packages/core_ui` (6 passed); `dart analyze --fatal-infos`: no issues; `dart format --set-exit-if-changed`: 0 changed (the generated Dart is already in the formatter's shape).
- `node scripts/verify.mjs --changed` on the final tree: "verify: the checks of the change passed".
- Full `pnpm verify` (the slice touches `verify.mjs`): every step passed but `Generate the API contract and clients: committed files current` and `Dart format`, both from the known Windows write failure of `pnpm generate:api` (`docs/backlog.md`): only `packages/core_api` files left unformatted, the OpenAPI document unchanged, restored from git. This branch does not touch the contract; CI runs it on Linux.
- Figma: `fox.exportIcons()` on «Fox Drop · Components»: 18 icons, no problem; the saved copy's checksum matched.
- Review (T1, two rounds): no blocking finding. Fixed: `--changed` now runs the tokens step for a change to a generated output (`classify-changes.mjs`), the names refused include the classes' own members and the icons' Dart names, the export's header path, FoxIcon's default size from `FoxSize`, the narrower Turborepo inputs. Deferred to the backlog: tests for the new name refusals, the export's stroke checks.

What the owner can try: nothing visible: no app uses `core_theme` or `core_ui` yet (phase 7 wires them flow by flow). The button family of DS.4 is the first to show them.

## Before deploying

Nothing: no app uses the theme yet.

## To check on staging

Nothing new.

## Notes for the next session

- No app is wired to `core_theme` here: the apps change flow by flow in phase 7.
