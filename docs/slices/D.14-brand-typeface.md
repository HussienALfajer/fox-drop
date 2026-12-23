# D.14 The brand's typeface in the apps and the web

Status: Planned (owner approval 2026-12-24); waits for the owner (below) · Tier: T0 (a secret in CI) · Branch: `feat/brand-typeface`
Spec: [brand](../brand/README.md) «What is settled», [design method](../process/design-method.md) §2 step 2; `docs/backlog.md`, the three items on the typeface · Definition of done: none of the four lists

## Goal

Texts and prices show in CoFo Sans Pro Arabic, with a «₺» that fits beside its digits, and no font file enters this public repository.

## What it waits for

- The owner adds the Book weight to the private `fox-drop-fonts`, which holds Medium, Bold and Black (owner decision 2026-12-24: normal text is Book).
- The owner checks what the licence covers (`docs/backlog.md`, «What the typeface's licence covers») before the font ships in an app.

## Plan

After D.13 and before the first designed screen.

1. **The files.** `scripts/fetch-fonts.mjs` copies the three weights (Book, Medium, Bold) and the «₺» font from the private repository, at a pinned commit, into folders Git ignores (`.gitignore` already refuses font files). Locally it uses the owner's own access; in CI the read key `FONTS_DEPLOY_KEY`.
2. **«₺»** (owner decision 2026-12-24: a close font for that sign alone). Render the sign of several freely licensed fonts beside CoFo's digits in the three weights; the owner picks one; only that glyph is kept, as the fallback family (`unicode-range` on the web).
3. **Flutter.** `core_ui` declares its font folder as an asset folder with a committed README, and loads the files it finds before the first frame. Tests, forks and clones without the key run in a system font, so only the release builds need the key; a release build without the fonts fails instead of shipping the wrong type. The red phase proves first that the weights loaded this way are matched correctly; if they are not, the files are declared as normal font assets and every Flutter job needs them.
4. **Web.** The tokens' CSS gets the `@font-face` rules, and the panel and the portal serve the files from their own origin, as the Content-Security-Policy asks.
5. **The values page** of D.12 shows the real type on a computer that fetched the files, and its note about the system font goes.

Files (hand-written count: about 21, counted again before building): `packages/tokens/` (4: `tokens.json`, `src/outputs.mjs`, `src/page.mjs`, `test/outputs.test.mjs`); `packages/core_ui/` (5: `pubspec.yaml`, `fonts/README.md`, `lib/src/fonts.dart`, `lib/core_ui.dart`, its test); three `lib/main.dart`; `scripts/fetch-fonts.mjs` and its test; `.github/workflows/ci.yml`; `infra/web/Dockerfile`; the panel's and the portal's entry; `docs/backlog.md`, `docs/brand/README.md`, `docs/roadmap.md`, this file. The new script test also needs a line in `scripts/verify.mjs`, and `core_ui` a line in three `pubspec.yaml` files unless a screen added it already. If the count passes 25, the web half becomes its own slice.

Tests written first (locked in the red phase):

- The fetch refuses a commit other than the pinned one and a missing weight.
- Git tracks no font file.
- The theme names the family and the «₺» fallback.
- A release build without the fonts fails with a message that says what to run.
- No CI job that runs a fork's pull request receives the key.

Before building: a second fresh session critiques this plan (T0), first message `راجع خطة الشريحة D.14 في docs/slices/D.14-brand-typeface.md وانقدها قبل البناء`. It weighs step 3's choice first.

Checks: `--changed` per finished layer and `pnpm verify` once on the final tree, since `ci.yml` changes. Review: `reviewer` at high and `security-reviewer`; `critic` on a price, a paragraph at the smallest size and a title, on the three platforms.

## Stopped at

Not started.

## Evidence

- `node scripts/verify.mjs --changed`: not run yet
- Screenshots or recordings (outside the repository): none yet
- Review: not done yet

## Before deploying

The key `FONTS_DEPLOY_KEY` still reads the private repository; the three apps and the web image are rebuilt.

## To check on staging

The text and the prices of any screen that uses the theme by then; if none does, the values page.

## Notes for the next session

- The font reaches statements shared as an image or a PDF only if the licence allows it (`docs/backlog.md`).
