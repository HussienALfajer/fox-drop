# DS.4 Button family in Flutter with goldens

Status: Done · Tier: T1 · Branch: `feat/core-ui-buttons`
Spec: [`docs/design/06-components.md`](../design/06-components.md) "Buttons", [`docs/design/rules.md`](../design/rules.md) "Shape" and "Components", [`docs/design/registry.json`](../design/registry.json) entries `Button`, `Price button`, `Icon button`, `Link` · Definition of done: the four components exist with the registry's names and options; goldens of every variant pass on Linux CI in light and dark, right to left; the four registry entries are `coded`.

Rollout step 2, part 4 of 4: the proof of the whole path from Figma to code. Needs DS.2 (theme and icons) and DS.3 (the font) merged.

## Goal

The Button family of wave 1 is in `packages/core_ui`, built from the generated tokens only, frozen by goldens, and marked coded in the registry.

## Plan

1. **Names.** The Dart class is `Fox` + the registry name in PascalCase: `FoxButton`, `FoxPriceButton`, `FoxIconButton`, `FoxLink` (Material owns `IconButton`). Enums `FoxButtonTone`, `FoxButtonSize`, `FoxIconButtonTone`, `FoxLinkKind`, … whose values are the registry options in camelCase (`danger-solid` → `dangerSolid`). `State` is not a parameter: `disabled` is `onPressed == null`, `loading` is `loading: true`, and `pressed` and `focused` come from a `WidgetStatesController`, which the goldens also use to force them. Text properties are parameters (`label`, `amount`, `count`); a boolean that shows a part becomes a nullable value (`icon`, `count`, `chevron`).
2. **Shared shape** `lib/src/fox_box_shape.dart`: `radius/sm` on three corners and a square bottom end corner resolved with `Directionality`; `radius/xs` when pressed, and a `bg/track` fill for a kind without a fill; the focus ring 2 px of `border/selected`, 4 px outside, `radius/md`; outlines drawn inside, so the size never changes; a 48 px touch area for smaller controls; the loading dots hide the label by opacity.
3. **Components:** `button.dart` (six tones, three sizes, icon), `price_button.dart` (the capsule hugs its amount), `icon_button.dart` (three tones, two sizes), `link.dart` (`standalone` with its chevron, `inline` with `body/md-underline`; the ring hugs the label). Colours only from `FoxColors`, sizes, radii, strokes and type only from the generated constants: no literal.
4. **Goldens:** `alchemist` (pinned here); `test/flutter_test_config.dart` loads the font from `.fonts/` (DS.3) and the theme; `dart_test.yaml` declares the tag `golden`; one golden per component per theme with every variant, under `TextDirection.rtl` with Arabic labels. `scripts/verify.mjs` leaves out the `golden` tag off Linux (CI runs it; locally `node scripts/goldens.mjs packages/core_ui`) and adds `scripts/fonts.test.mjs` to `SCRIPT_TESTS`. If `font/family/base` still names the stand-in font (see DS.1's notes), ask the owner to switch it in Figma first.
5. **Registry:** `status: coded` and `code: { name, path }` for the four entries, the two fields kept by hand; `test/registry_test.dart` reads `registry.json` and proves every `coded` entry's options equal its Dart enum values.

Files (hand-written count, about 19, one layer: Flutter):

- `core_ui` (12): `pubspec.yaml`, `dart_test.yaml`, `lib/core_ui.dart`, `lib/src/fox_box_shape.dart`, `lib/src/button.dart`, `lib/src/price_button.dart`, `lib/src/icon_button.dart`, `lib/src/link.dart`, `test/flutter_test_config.dart`, `test/buttons_test.dart`, `test/buttons_golden_test.dart`, `test/registry_test.dart`.
- Root (2): `docs/design/registry.json` (`status` and `code` only), `scripts/verify.mjs`.
- Docs (4): `docs/code/packages/core_ui.md`, `docs/design/06-components.md` (status), `docs/design/README.md` (phase 6 row), `docs/roadmap.md`.
- Apart: the golden images, the lockfile.

Tests written first (locked in the red phase):

- `test/buttons_test.dart`: a null `onPressed` shows the disabled look and ignores taps; loading keeps the width and blocks taps; the touch area of `sm` is at least 48; the square corner sits at the bottom end and flips with the direction; the pressed radius; the semantics label.
- `test/registry_test.dart`: every `coded` registry entry matches its Dart class and enums.
- `test/buttons_golden_test.dart`: the images, made once in the red phase and compared with the Figma boards by the owner before they are locked.

## Stopped at

Done: pull request ready with auto-merge. The owner compared the goldens with the Figma boards and approved them (2026-12-08).

## Build notes

- **The font name.** `font/family/base` still holds the stand-in «Noto Sans Arabic» on 2026-12-08: the connector refused the switch (it cannot load CoFo), so the owner switches it in the Figma desktop app. The goldens do not wait for it: `flutter_test_config.dart` registers the CoFo files under the family the text styles name, so the images already render with CoFo and stay the same after the switch and the token export.
- **The lira sign.** CoFo Sans Pro Arabic has no `₺` (docs/brand/README.md), so the price button's amount shows a missing glyph in the goldens, as it would in the apps. How the apps show the sign (a fallback font or another sign) is the owner's decision.
- **Off Linux** the goldens are skipped by Alchemist's platform list (`PlatformGoldensConfig(platforms: {HostPlatform.linux})`), not by a tag filter in `scripts/verify.mjs`: the melos script runs a plain `flutter test`, and the platform list keeps it so. `verify.mjs` only adds `scripts/fonts.test.mjs` to `SCRIPT_TESTS`.
- **The locked test was corrected once** (owner, 2026-12-08): `containsSemantics` is deprecated in Flutter 3.47 and failed `dart analyze --fatal-infos`; it was renamed `isSemantics`, which checks the same fields.
- **The link's pressed label** follows the spec's rule (`text/primary` on the track). The Figma board drew `text/accent`; with the owner's approval of the goldens it was corrected in «Fox Drop · Components» (label and chevron of both pressed variants, bound to `color/text/primary`), and the Button page's lint is zero outside its allowlist. The library is published again by the owner in the browser.
- **After the review** (`reviewer`, medium, no blocking finding): a long label in a bounded width now gives way with an ellipsis (in a `Row` it keeps its width), and `test/buttons_layout_test.dart`, beside the locked file, covers it with loading under the keyboard and the disabled price button. To the backlog: a loading button's semantics.
- **Owner decisions (2026-12-08):** the goldens match the boards and are kept; an inline link keeps the height of its line, an exception now written in `rules.md` "Components"; the lira sign gets a fallback font for the missing signs only, in a later slice (`docs/backlog.md`).

## Evidence

- `flutter test` in `packages/core_ui` (Windows): 35 passed, the 8 goldens skipped there by design; `flutter analyze`: no issues.
- `node scripts/goldens.mjs packages/core_ui --update` (Linux in Docker, CoFo): 8 goldens made (`test/goldens/linux/`: Button, Price button, Icon button, Link × light and dark); after the review fixes, `node scripts/goldens.mjs packages/core_ui`: 8 passed, no image changed.
- `node scripts/verify.mjs --changed`: "the checks of the change passed" (Dart analyze, format and tests of all packages, Flutter tests of all packages, the hooks and scripts with `fonts.test.mjs`).
- Full check (the slice touches `verify.mjs`, one line: a test file added to `SCRIPT_TESTS`): not run locally; CI runs everything on the pull request.
- Goldens beside the Figma boards: sent to the owner in the session (2026-12-08), to compare with the «Button» page of «Fox Drop · Components».
- Review: `reviewer` at medium, three rounds, no blocking finding. Fixed: a long label now gives way with an ellipsis (round 1), the icon keeps its size at every text scale (round 2); new tests in `test/buttons_layout_test.dart`. To the backlog: a loading button's semantics. To the owner: the inline link's touch area.

## Before deploying

Nothing: no app uses `core_ui` yet.

## To check on staging

Nothing new. The owner compares the golden images with the «Button» page of «Fox Drop · Components».

## Notes for the next session

- The other wave 1 families in code, the web components and the raw-value checks are later slices (rollout steps 3 and 6).
