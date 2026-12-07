# DS.2 Flutter theme and icons

Status: Planned · Tier: T1 · Branch: `feat/core-theme`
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

Not started.

## Evidence

- `node scripts/verify.mjs --changed`: <summary line>
- Full check (the slice touches `verify.mjs`): <summary line>
- Review: <reviewer findings fixed; deferred to the backlog>

## Before deploying

Nothing: no app uses the theme yet.

## To check on staging

Nothing new.

## Notes for the next session

- No app is wired to `core_theme` here: the apps change flow by flow in phase 7.
