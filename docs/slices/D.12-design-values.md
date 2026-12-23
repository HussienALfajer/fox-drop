# D.12 The design values as one file, and their page

Status: Done (plan approved by the owner, 2026-12-24) · Tier: T2 · Branch: `feat/design-tokens`
Spec: [design method](../process/design-method.md) §2 (steps 1 and 2, «Where the apps differ»), §4, §5; CU U20 and Q26, RA R19, CA C19 · Definition of done: none of the four lists; it closes the values half of the design method's step 2

## Goal

Every design value lives in one file, named by role, and reaches the Flutter theme and the web's CSS from there. The owner opens one page that shows every value, by day and by night, in Arabic. No component, no screen, no Widgetbook.

## Where things live

- `packages/tokens` (`@fox-drop/tokens`, plain `.mjs`, no runtime dependency) owns `tokens.json` and the generator. The web's output is its `generated/tokens.css`; the page is `generated/values.html`, committed, which the owner opens with a double click (owner, 2026-12-24).
- `packages/core_ui` is created with the generated `lib/src/generated/tokens.dart` and one hand-written theme file.
- No app, panel or portal is wired: their screens stay unstyled until designed. The first designed screen of each adds the dependency; for the web that also means `COPY` lines in `infra/web/Dockerfile`.

## Plan

1. **The values.** `tokens.json`, in English without prose, from the settled prototype file `D:\fox-drop\.claude\state\directions\tokens.json` (ignored by Git, main checkout only): `base`, `roles` in groups with `day` and `night`, `pairs`, `type`, `space`, `radius`, `size`, `duration`, `spring`. Added to it:
   - values that sat in the prototype's code or prose: `scrim` and the `float` shadow (the prototype's `tokens.css`), `stroke` (thin 1, thick 2, icon 2, small icon 2.4), the `out` curve (`base.css`), the font family and its three weights;
   - `2xl` is renamed `xxl`: a Dart name cannot start with a digit;
   - `apps`: customer, captain, merchant and panel, each naming existing tokens and never a number: the main action with its text colour and height, the other buttons' height and edge, the smallest text, the card's corner and padding, the badge's height. The portal has no entry: its first screen decides (design method §2);
   - the pairs the approved drawings use and the prototype never listed: `text` and `text-2` on `sunken`, `text` on `tint-peach` and `tint-butter`, `ok`, `warn`, `bad` and `outline` on `canvas`, `ok` and `warn` on `surface`, `pick` on both. All computed on 2026-12-24: they pass by day and by night.
2. **The Arabic.** `ar.json` is the page's translation file: titles, each token's use, samples, the reason of each exception. The repository stays English apart from interface text in translation files. A number inside a text is a placeholder, such as `{{type.name.size}}`, so no value is typed twice.
3. **The outputs** (`pnpm generate:tokens`):
   - Dart: `FoxColors` (a `ThemeExtension` with `day` and `night`), `FoxType`, `FoxSpace`, `FoxRadius`, `FoxSize`, `FoxStroke`, `FoxMotion`, `FoxApp.customer`, `.captain` and `.merchant`. It starts with `// dart format off`. The hand-written `theme.dart` builds `foxTheme(app, brightness)` and maps Material's scheme onto the roles (its error is `alarm`, whose text passes by day and by night). `core_ui` pins `material_ui` at the locked 1.11.1, so D.13 does not touch it.
   - CSS: `:root` holds the day, `[data-theme='night']` the night, `[data-app='panel']` the panel's differences. The specs give the night theme to the three apps only; the panel's first screen decides whether it gets one.
   - The page: one self-contained file that loads nothing from the network. Colours by role, day and night side by side, with their use; the contrast of every pair by day and by night with its verdict; type samples; spaces; sizes; corners; lines and shadow; motion that plays; a table of what differs per app; a day and night switch. The value sections of the prototype's `final.html` are the example of what it shows; none of its code is copied, and it shows no component. Until D.14 it uses CoFo when the computer has it installed, else a system font, and says so.
4. **Stale outputs.** The generator is a pure function from the values to the outputs' text; a test compares it with the committed files, as `infra/infra.test.mjs` does for the map style, so `scripts/verify.mjs` is not touched. `turbo.json` gets a `@fox-drop/tokens#test` entry that names the generated Dart file as an input: a hand edit there runs the test too. The edit guard already refuses `generated/` folders.
5. **Docs.** In the design method, «Where they are» points to the package and the numbers in «Where the apps differ» become token names, since the file is the values' only home. The root `CLAUDE.md` names the package and the command.

Files (hand-written count: 25; built with 27: `README.md`'s table of folders and `packages/core_ui/test/material_buttons_test.dart`, from the review):

- `packages/tokens/` (11): `package.json`, `eslint.config.mjs`, `CLAUDE.md`, `tokens.json`, `ar.json`, `src/tokens.mjs` (reads and checks), `src/outputs.mjs` (Dart, CSS and the command), `src/page.mjs`, `src/page.html`, `test/tokens.test.mjs`, `test/outputs.test.mjs`.
- `packages/core_ui/` (6): `pubspec.yaml`, `analysis_options.yaml`, `CLAUDE.md`, `lib/core_ui.dart`, `lib/src/theme.dart`, `test/theme_test.dart`.
- Root (4): `package.json`, `pubspec.yaml`, `turbo.json`, `.prettierignore`.
- Docs (4): `CLAUDE.md`, `docs/process/design-method.md`, `docs/roadmap.md`, this file.
- Generated, apart: `tokens.css`, `values.html`, `tokens.dart`, `pnpm-lock.yaml`, `pubspec.lock`.

Tests written first (locked in the red phase):

- `packages/tokens/test/tokens.test.mjs`: every role names a base value and every base value is used; every pair meets its contrast by day and by night or is a named exception; white on `action` is excepted once, its text style is bold and at least 19, and only the customer and the merchant use it; the captain and the panel never name `action`; every value of `apps` names a token; the captain's smallest text is 16; every token has its Arabic text and none is left over; no digit is typed outside the samples, and every digit is Western.
- `packages/tokens/test/outputs.test.mjs`: the three committed outputs are current; the page shows every token, loads nothing from the network and has no unfilled placeholder.
- `packages/core_ui/test/theme_test.dart`: the day and night themes carry the right colours; the main action is `pick` for the captain and `action` for the customer; the extension interpolates between day and night.

Checkpoints: 1) the values, their checks and the CSS; 2) `core_ui`; 3) the page and the docs.

Checks: `--changed` after each checkpoint; `pnpm verify` once on the final tree, since `turbo.json` and a generator change (workflow §5); once by hand, a changed value without a regeneration must fail the check. Review: `reviewer` at medium, short list; `critic` on the page by day, by night and at phone width, judged on this: the owner finds every value and its role, and understands it, without help.

## Stopped at

Done: built, checked, reviewed (two rounds each, no finding open) and sent for merge.

## Evidence

- By hand: `space.xs` changed from 4 to 5 without a regeneration fails the three "is current" tests.
- Owner, 2026-12-24: approved one edit to a locked test the red phase got wrong. The contrast of `alarm` on the night card is 2.976, which the check cuts to 2.97; the design method said 2.98 and now says 2.97.
- Rendered by Playwright at 1280 and 375 px, by day and by night (`.claude/state/values/`, outside the repository): no sideways scroll, no request, no console error; the three weights of the installed CoFo load; without it the page says so; the motion plays.
- `critic`, two rounds: ten findings, then one (the section links on a phone), all fixed.
- `reviewer` (T2, medium), round 1: no blocking finding, two should-fix (Material's buttons drew white on the orange at 16 and orange text; the page gave the clear edge 2 px where the drawings use 1) and three minor, all fixed; round 2: no finding.
- `pnpm verify` on the final tree (2026-12-24): "all checks passed", 8 min 35 s.

## Before deploying

Nothing: no app, panel or portal uses the values yet.

## To check on staging

Nothing new. The owner opens `packages/tokens/generated/values.html` on the computer after `git pull`.

## Notes for the next session

- Left out on purpose: components, Widgetbook, wiring the theme into an app, the check that refuses raw values (it comes with the first component, design method §5), and how far a button shrinks when pressed (decided with the button).
- Not seen on a real phone, and not judged: Flutter draws a shadow's blur slightly softer than CSS from the same number (28), to compare on the first screen that floats something.
- Only the prototype's values are approved. Never open Figma, and never look up the deleted design system.
