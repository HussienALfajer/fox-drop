# DS.5 Raw-value checks and the registry match

Status: Done · Tier: T1 · Branch: `chore/design-raw-value-checks`
Spec: [`docs/design/README.md`](../design/README.md) "Method" (checks as wide as possible; the four carriers), [`docs/design/rules.md`](../design/rules.md) "Tokens" (every value bound to a variable) and "Method" (one name in Figma, Dart and React) · Definition of done: `verify` fails on a raw colour, size or type value in the apps' and shared packages' code outside an allowlist that can only shrink; `verify` fails when `registry.json` and the code or the exported tokens disagree.

Rollout step 3 of the design method ("Enforcement"), one slice. Needs DS.1 to DS.4 merged (done). Out of scope (DS.1, DS.4): the web components, the other wave 1 families, any change in Figma, and paying down the existing raw values: each flow's code slice of phase 7 lowers the allowlist for the screens it rebuilds.

## Goal

From this slice on, a new raw value in the code (a colour, a spacing or size number, a hand-made text style) fails `verify`, locally and in CI; the raw values already in the apps are listed once, per file, and the list can only go down. The registry, the exported tokens and the code are proven to name the same things.

## Plan

1. **The scanner** `scripts/raw-values.mjs` (Node, no new dependency). Files from `git ls-files --cached --others --exclude-standard`, comments stripped before matching; it reports `file:line kind text`.
   - In scope: the Dart under `apps/{customer,captain,merchant}/lib/` and `packages/*/lib/`; the TypeScript, TSX and CSS under `apps/{admin,merchant-portal}/src/`.
   - Out of scope by rule, never in the allowlist: tests (`test/`, `*.test.ts(x)`, `e2e/`), generated files (`generated/`, `*.g.dart`, `packages/core_api/`), the packages that define the values (`packages/core_theme/`, `packages/design-tokens/`), and print units (`mm`, `cm`, `pt`: paper, not design; `receipt-print.css`).
   - Dart kinds: **colour** (`Color(`, `Color.fromARGB(`, `Color.fromRGBO(`, `Colors.<name>` but `Colors.transparent`); **size** (a non-zero number literal as the argument of `EdgeInsets*.all`, `Radius.circular`, `BorderRadius*.circular`, `Size(`, `Size.square`, `SizedBox.square`, or as the value of a named argument among `top bottom start end left right horizontal vertical width height size dimension radius thickness spacing runSpacing strokeWidth iconSize fontSize letterSpacing indent endIndent minWidth maxWidth minHeight maxHeight elevation`); **type** (`TextStyle(` constructed, `.copyWith` allowed; `FontWeight.w<n>`; `fontFamily:`); **material** (owner, 2026-12-08: `Icons.<name>`, `Theme.of(…).colorScheme`, `Theme.of(…).textTheme`, `ThemeData(`).
   - Web kinds: **colour** (a string literal that is a hex colour; `rgb(`, `rgba(`, `hsl(`, `hsla(`, `oklch(` in a string; in CSS a hex colour or a colour function); **size** (a Tailwind arbitrary value `<utility>-[…]` in a string; a `style` object property with a non-zero number or a length or colour string; in CSS a non-zero `px`, `rem` or `em` length, a numeric `font-weight` or `font-size`); a `var(--…)` is never raw.
2. **The allowlist** `scripts/raw-values.allowlist.json`: `{ "<path>": <count> }`, keys sorted, Prettier-formatted, written only by `node scripts/raw-values.mjs --write`.
   - The check fails when a file's count is above its entry (or it has no entry): "a new raw value: read a token from `core_theme` / the Tailwind theme"; when a count is below its entry: "lower the allowlist: `node scripts/raw-values.mjs --write`", so the list follows every fix; and when an entry names a file under `packages/core_ui/` (a design package has no allowance).
   - It never grows (owner, 2026-12-08): when `origin/main` has the file, any entry above main's, or new, fails, locally and in CI (the format job has `fetch-depth: 0`). `--write` refuses to write such an entry. A file renamed by git (`git diff --find-renames origin/main`) carries its entry to its new path. No comment or marker silences one value.
   - The first list is written by the build session in a commit of its own, after the scanner's tests pass; its totals go in the evidence (about 300 today with the Material uses, all in the three apps, `core_platform` and `core_maps`, plus `pin-map.css`).
3. **The registry match** `scripts/figma/registry.test.mjs` (`node --test`), beside the Dart `packages/core_ui/test/registry_test.dart` (DS.4), which keeps checking the enum options:
   - every `coded` entry has `code.name` and `code.path`, the file exists and declares the name (`class <name>` in Dart, `export function|const <name>` in TS); a `private` entry is never `coded`; `status` is `draft`, `approved` or `coded`;
   - every public widget exported by `packages/core_ui/lib/core_ui.dart` (`class Fox… extends StatelessWidget|StatefulWidget` in an exported file) is the `code.name` of a coded entry, so nothing is coded without its registry row;
   - the registry's variables equal the tokens' JSON, collection by collection (`Palette` ↔ `palette.json`, `Color` ↔ `color.light.json` and `color.dark.json`, `Scale` ↔ `scale.json`, `Type` ↔ `type.json`), and its text styles equal `text-styles.json` (`numeral/xl` ↔ `text/numeral/xl` or as the build finds the mapping): a registry and a token export taken from two Figma states fail;
   - every `Icon/<name>` entry equals a name of `icons.json`, both ways, and is coded by `FoxIcon`.
   - `docs/design/registry.json`: the 18 `Icon/*` entries become `status: coded`, `code: { name: FoxIcon, path: packages/core_ui/lib/src/fox_icon.dart }` (DS.2 coded them; `status` and `code` only, the hand-kept fields).
4. **Wiring.**
   - `scripts/verify.mjs`: a `{ name: 'Raw design values', check }` step in `formatSteps` beside "Instruction file sizes" (seconds; whole tree every run, so `--changed` and CI's format job both run it), and `scripts/raw-values.test.mjs` and `scripts/figma/registry.test.mjs` added to `SCRIPT_TESTS`.
   - `scripts/classify-changes.mjs`: only if the format job is ever skipped for a Dart-only or web-only change (check; the format part runs on every change today).
   - Edit guard: `.claude/hooks/lib/policy.mjs` refuses edits of `scripts/raw-values.allowlist.json` (written by `--write` only); `hooks.test.mjs` proves it.
   - The slice touches `verify.mjs`: the full check runs locally once (Windows `core_api` format error excepted, as in DS.1), and the pull request has `## Checks changed` (it adds checks; nothing is let through that was stopped).
5. **Docs.** `docs/design/rules.md` gets a "Code" section: no raw value in code, checked by `scripts/raw-values.mjs`; the allowlist only shrinks (dated, the owner's decisions on the open items). `docs/design/README.md` "Method": one paragraph on the code checks. `docs/code/packages/design-tokens.md`: how the scanner and the allowlist work, how a flow slice lowers it. `packages/core_ui/CLAUDE.md`: the registry is matched by both tests. `docs/roadmap.md`: DS.5 done, phase 7 next. The rules files `.claude/rules/flutter-apps.md` and `web-apps.md` are near their 4 KB limit and get nothing: the check's message says what to do.

Files (hand-written count, about 15, one layer: tooling and checks):

- Scanner and registry (4): `scripts/raw-values.mjs`, `scripts/raw-values.test.mjs`, `scripts/figma/registry.test.mjs`, `docs/design/registry.json` (`status` and `code` only).
- Checks (3 to 4): `scripts/verify.mjs`, `.claude/hooks/lib/policy.mjs`, `.claude/hooks/hooks.test.mjs`, `scripts/classify-changes.mjs` only if needed.
- Docs (6): `docs/design/rules.md`, `docs/design/README.md`, `docs/code/packages/design-tokens.md`, `packages/core_ui/CLAUDE.md`, `docs/roadmap.md`, this file.
- Apart: `scripts/raw-values.allowlist.json` (written by the script).

Tests written first (locked in the red phase):

- `scripts/raw-values.test.mjs`, on fixture strings and a temporary git repository: each Dart and web kind is found, once, with its line; a token reference is not (`EdgeInsets.all(FoxSpace.space16)`, `size: FoxSize.size24`, `var(--space-16)`, `p-space-16`, `0`, `Colors.transparent`, `4mm`); a commented-out value is not; tests and generated files are not scanned; a count above its entry, a missing entry and an entry under `core_ui` fail; a count below its entry fails with the `--write` hint; an entry above `origin/main`'s fails and `--write` refuses it; a renamed file keeps its entry. (Definition of done: item 1.)
- `scripts/figma/registry.test.mjs`: runs on the real registry, tokens and `core_ui`, so it is green after the 18 icon rows; its failure paths are proven on small fixtures (a coded entry whose file lacks the class, an exported widget with no row, a variable only in the registry, an icon only in `icons.json`). (Item 2.)
- `.claude/hooks/hooks.test.mjs`: an edit of the allowlist is refused.

## Stopped at

Built (2026-12-08): scanner, allowlist (315 values in 80 files), registry match, wiring, edit guard and docs; two review rounds. Pull request next.

## Evidence

- `node scripts/verify.mjs --changed`: "verify: the checks of the change passed" (Raw design values, Claude Code hooks and scripts, Prettier, Dart analyze, format and Flutter tests of `core_ui`; server tests skipped, no change they read).
- Full `pnpm verify` (the slice touches `verify.mjs`): every step passed except three environment failures: the server tests (Docker not running on the machine), and the `core_api` contract and Dart format (the Windows generator difference known since DS.1; the regenerated files were discarded). CI runs them on Linux. The one real failure, `classify-changes.test.mjs` refusing a script imported by `verify.mjs` outside `CHECK_ENGINE`, was fixed by running the scanner as a command step.
- `node --test scripts/raw-values.test.mjs scripts/figma/registry.test.mjs .claude/hooks/hooks.test.mjs`: all pass (22, 7 and the hooks' 207).
- `node scripts/raw-values.mjs --write`: the first list, 315 values in 80 files (215 sizes, 97 Material uses, 2 text styles, 1 colour).
- The acceptance step, tried: `const _probe = SizedBox(height: 13);` appended to `apps/customer/lib/src/app.dart` → `apps/customer/lib/src/app.dart:51 size height: 13`, exit 1; reverted.
- Review (T1, two rounds): fixed: style-object strings with a length or an embedded colour, a `colorScheme`/`textTheme` read through a variable, a missing `origin/main` in CI, `git ls-files -z` with its status checked, the slice file and roadmap. Deferred to `docs/backlog.md`: the scanner's known rare misses and false positives.

## Before deploying

Nothing: checks only; no app changes.

## To check on staging

Nothing new. The owner can add `const SizedBox(height: 13)` to a screen locally and see `verify` fail with the file and the line.

## Notes for the next session

- Owner decisions (2026-12-08), to write in `rules.md` "Code":
  1. The check counts the literal values **and** the Material defaults that bypass the tokens (`Icons.*`, `Theme.of(…).colorScheme`, `Theme.of(…).textTheme`, `ThemeData(`): about 100 more uses join the allowlist, and no new Material icon or theme read is added from now on.
  2. The allowlist is per file, compared with `origin/main`, never raised, with no inline escape; a genuine new exception becomes a scope rule in `rules.md` by the owner's decision.
