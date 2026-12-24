# D.14 The brand's typeface in the apps

Status: Done · Tier: T0 (a secret in CI) · Branch: `feat/brand-typeface`
Spec: [brand](../brand/README.md) «What is settled», [design method](../process/design-method.md) §2 step 2 · Definition of done: none of the four lists

## Goal

The three apps carry CoFo Sans Pro Arabic, with a «₺» that fits beside its digits, ready for the first designed screen, and the branch adds no font file to this public repository.

## Owner's answers (2026-12-24)

- Book was added to the private `fox-drop-fonts` from the owner's computer, with their yes.
- The licence covers the three apps, the web and Windows.
- «₺» is DM Sans's, chosen from a comparison of four.

## Plan

As corrected before building, after a fresh agent's critique (2026-12-24). The web half is [D.15](D.15-brand-typeface-web.md): the whole was about 35 files.

1. **The files.** `scripts/fetch-fonts.mjs` copies Book, Medium and Bold, and the «₺» font in each, from the private repository at a pinned commit and with pinned hashes into `packages/core_ui/fonts`, which Git ignores. Locally it uses the owner's own access; in CI the read key `FONTS_DEPLOY_KEY`, through `.github/actions/brand-fonts`.
2. **Only the jobs that ship get the key:** `staging-apks`, `staging-ios` and `staging-windows`, which only `main` runs; each checks its build for the fonts. A pull request's release builds are never run, so they need none.
3. **Flutter.** `core_ui` declares its font folder as an asset folder with a committed README, and `loadFoxFonts` loads the files before the first frame. Font entries in the pubspec were weighed and refused: every test and clone would need the files, and the weights match no better. A release build without the fonts stops at its start and says what to run.
4. **The theme** names the family that draws «₺» as the fallback of every style.

Files (hand-written count: 24, the docs apart): `scripts/fetch-fonts.mjs` and its test, `scripts/verify.mjs`; `.github/actions/brand-fonts/action.yml`, `.github/workflows/ci.yml`; `packages/tokens/` (`tokens.json`, `src/outputs.mjs`, `CLAUDE.md`); `packages/core_ui/` (`pubspec.yaml`, `fonts/README.md`, `lib/src/fonts.dart`, `lib/core_ui.dart`, two tests, `CLAUDE.md`); three `lib/main.dart` and three `pubspec.yaml`; `.claude/rules/flutter-apps.md`, the deploy skill's `secrets.md`.

Tests written first (locked in the red phase):

- `scripts/fetch-fonts.test.mjs`: the fetch refuses another commit, a missing weight and a changed file; Git tracks no font; the key appears only in jobs of the `staging` environment on `main`, so no fork's pull request receives it; the jobs that ship fetch and check.
- `packages/core_ui/test/fonts_test.dart`: each weight is drawn with its own file; a release build without the fonts, or without one weight, stops and says what to run.
- `packages/core_ui/test/theme_test.dart`: the styles name the family and the «₺» fallback.

Checks: `--changed` and `pnpm verify` on the final tree. Review: `reviewer` at high and `security-reviewer`; `critic` on a sample of prices, a paragraph at the smallest size and a title.

## Stopped at

Done: built, checked, reviewed (no finding open) and sent for merge.

## Evidence

- `pnpm verify` (2026-12-24): "all checks passed", 9 min 59 s. The run before it failed on the size of `.claude/rules/flutter-apps.md` (fixed) and on two server tests that wait on real time (`captain-offboarding.test.ts`, a 5 s timeout; `auto-dispatch.test.ts`, a lock freed late); the branch touches no server code, and both passed in the second run. After it, one assertion was added to `scripts/fetch-fonts.test.mjs`: 14 of 14 pass.
- The fetch ran on the owner's computer from the private repository, at the pinned commit.
- A rendered sample of the theme's styles with the real files, by day and by night. It showed «₺» drawn in Book at every weight, from a stale table in the cut font; fixed in the private repository, then measured: each weight draws its own file, and a line with «₺» is as high as one without.
- `critic` on the sample: no finding. Not judged: a real phone, and Windows at normal density.
- `reviewer` (T0, high): nothing blocking; three findings, fixed. `security-reviewer`, two rounds: the gaps in the key's test and the unpinned checkout, fixed.
- A local Windows release of the restaurant app: `fetch-fonts.mjs --check` finds the six files in it. It also showed that `staging-windows` packed from a folder Flutter no longer builds into (`x64/runner`, now `x64/development/runner`, as CI's own `windows-release` log says); corrected here.
- A local Android release build failed on this computer, in Kotlin's cache for third-party plugins, not in this change. CI builds it on the pull request without the fonts; the first APK with them is built on `main`.

## Before deploying

`FONTS_DEPLOY_KEY` reads the private repository (a repository secret today; the backlog has its move to the `staging` environment). The three apps are rebuilt.

## To check on staging

The staging jobs are skipped on every merge today (a known fault, whose fix is postponed), so the fetch with the key first runs once they do: then `staging-apks` and `staging-windows` must pass their font check. No screen uses the theme yet, so none looks different.

## Notes for the next session

- The staging APKs and the Windows installer are public downloads (artifacts of a public repository), and the font files of any shipped app can be extracted from it.
- The font reaches statements shared as an image or a PDF only if the licence allows it (`docs/backlog.md`).
