# DS.1 Tokens export and web theme

Status: Done · Tier: T1 · Branch: `feat/design-tokens`
Spec: [`docs/design/README.md`](../design/README.md) "Method" (the four carriers), [`docs/design/rules.md`](../design/rules.md) "Tokens", [`docs/design/06-tokens.md`](../design/06-tokens.md) · Definition of done: the variables of «Fox Drop · Tokens» are in git as DTCG JSON; both web apps load the generated theme with no visible change; `verify` fails on a stale generated file.

Rollout step 2 of the design method, part 1 of 4 (DS.1 → DS.2 → DS.4; DS.3 beside DS.2). The owner put the web theme in this slice (2026-12-08); the Flutter output is DS.2 so that this one stays near the size limit.

## Goal

The variables and text styles approved in Figma are exported to DTCG 2025.10 JSON committed in `packages/design-tokens`, and generated into CSS variables and a Tailwind v4 theme that the admin panel and the owner portal load, without restyling a screen.

## Plan

1. **Export (tooling).**
   - `scripts/figma/export-tokens.js`: read-only, the pattern of `registry.js` (`fox.exportTokens()` after `prelude.js`, its result through `fox.pack`). It reads every local variable of «Fox Drop · Tokens»: collection, type, scopes, code syntax (WEB, ANDROID, iOS) and the value in each mode, an alias kept as an alias; and every text style with its bound family, weight, size and line height and its decoration.
   - `scripts/figma/save-tokens.mjs <result file>` (the pattern of `build-registry.mjs`): checks the checksum, then writes DTCG 2025.10 to `packages/design-tokens/tokens/`: `palette.json`, `color.light.json`, `color.dark.json`, `scale.json`, `type.json`, `text-styles.json` (typography composites). Aliases as `{palette.orange}`; code syntax and scopes under `$extensions["com.figma"]`. Keys sorted and the files formatted with Prettier, so a re-export with no change in Figma is no diff. A variable without its three code names is refused (rules.md "Tokens").
   - `scripts/figma/prelude.js`: the usage line of the new script.
2. **Package** `packages/design-tokens` (`@fox-drop/design-tokens`; Style Dictionary v5 is pinned here, once). `build.mjs` with custom formats only, no built-in format trusted:
   - `generated/tokens.css`: `:root` holds the light roles and every scale; `[data-theme='dark']` holds the dark roles. Variable names are the WEB code syntax as exported (`--color-bg-canvas`). No `prefers-color-scheme` rule: no spec chooses the web apps' theme yet.
   - `generated/theme.css`: a Tailwind v4 `@theme` that sets every default namespace it replaces to `initial` (`--color-*`, `--spacing-*`, `--radius-*`, `--text-*`, `--font-*`, `--font-weight-*`, `--leading-*`, …) and defines only the tokens, so a class outside the tokens does not exist.
   - Verify early, by a test on the built CSS: whether a Tailwind theme name equal to a `tokens.css` name makes a cycle under `@theme inline`. If it does, the light values go straight into `@theme` and `tokens.css` keeps the dark overrides only.
   - Script `build`: `pnpm --filter @fox-drop/design-tokens build`.
3. **Web.** In `apps/admin` and `apps/merchant-portal`: `tailwindcss` and `@tailwindcss/vite` (pinned), the Vite plugin, and `src/styles.css` importing `tailwindcss/theme.css`, `tailwindcss/utilities.css` and the package's CSS **without preflight** (preflight would restyle every screen), imported once in `src/main.tsx`. No class is added to any screen.
4. **Checks.**
   - `scripts/verify.mjs`: a `generated('Generate the design tokens', …)` step over `packages/design-tokens/generated`, reusing `generated()` (`scripts/verify.mjs`, "A generator step"); `save-tokens.test.mjs` added to `SCRIPT_TESTS`.
   - `scripts/classify-changes.mjs`: a change under `packages/design-tokens` runs that step.
   - Edit guard: `.claude/hooks/lib/policy.mjs` adds `packages/design-tokens/tokens/` (written only by `save-tokens.mjs`); `generated/` is already guarded.
   - The slice touches `verify.mjs`: run the full check locally, and the pull request has `## Checks changed`.
5. **First export.** Run the export once through `use_figma`, save the JSON with `save-tokens.mjs` and commit it in a commit of its own. Note in "Notes for the next session" which family `font/family/base` holds today (DS.4 needs it).

Files (hand-written count, about 27, two layers: tooling and web):

- Tooling (6): `scripts/figma/export-tokens.js`, `scripts/figma/prelude.js`, `scripts/figma/save-tokens.mjs`, `scripts/figma/save-tokens.test.mjs`, `.claude/hooks/lib/policy.mjs`, `.claude/hooks/hooks.test.mjs`.
- Package (5): `packages/design-tokens/package.json`, `build.mjs`, `formats/css.mjs`, `formats/tailwind.mjs`, `test/build.test.mjs`.
- Checks (3): `scripts/verify.mjs`, `scripts/classify-changes.mjs`, `scripts/classify-changes.test.mjs`.
- Web (8): per app `package.json`, `vite.config.ts`, `src/main.tsx`, `src/styles.css`.
- Docs (5): `docs/code/packages/design-tokens.md`, `docs/code/apps/admin.md`, `docs/code/apps/merchant-portal.md`, `docs/design/README.md` (the carrier row), `docs/roadmap.md`.
- Apart: `packages/design-tokens/tokens/*.json`, `generated/*.css`, the lockfile.

Tests written first (locked in the red phase):

- `scripts/figma/save-tokens.test.mjs`: a bad checksum is refused; an alias stays a reference; both colour modes are written; a variable without code syntax is refused; a second save of the same result changes nothing.
- `packages/design-tokens/test/build.test.mjs`: light roles in `:root`, dark roles under `[data-theme='dark']`; the Tailwind defaults are cleared (no `--color-red-500`, no default spacing); every token of the JSON appears once in each output with its value.
- `.claude/hooks/hooks.test.mjs`: an edit of `packages/design-tokens/tokens/*.json` is refused.
- `scripts/classify-changes.test.mjs`: a design-tokens path selects its step.
- Each web app's existing Playwright smoke test still passes unchanged (no restyle).

## Stopped at

Done: every layer built, checked and reviewed; the pull request is open.

## Changes from the plan

- **The export is split** (`fox.exportTokens()` for the collections' names and the text styles, `fox.exportTokens('<collection>')` per collection): one result of 53 KB was refused by the connector (48 KB). `save-tokens.mjs` takes a folder of results, one or a list per file.
- **The package's script is `generate`**, not `build`: a `build` script makes a package one of CI's build and smoke test jobs (`classify-changes.test.mjs`), and this output is committed.
- **The cycle is real, inside Tailwind's theme layer:** a theme variable named like its token (`--radius-sm: var(--radius-sm)`) is emitted as itself on `:root, :host`; the unlayered `tokens.css` would hide it by the cascade (not under a shadow root's `:host`), so it is avoided rather than relied on (review finding). Rather than moving the light values out of `tokens.css`, `theme.css` has two blocks: colours, radii and weights valued as in `:root` (no `inline`, so the dark roles still win), and spacing, the family and the text styles under `@theme inline`, pointing at their tokens. `tokens.css` keeps every token.
- **Spacing classes keep the token's group:** `p-space-16`, `size-size-24`; the palette and the strokes have no class. Everything is in `docs/code/packages/design-tokens.md`.
- `@source` is `none` in both apps: Tailwind's automatic scan would have generated classes for words already in the screens (`hidden`, `table`), a restyle.

## Evidence

- Red phase: the four test files failed for the right reason (modules missing, the `tokens` flag absent, `packages/design-tokens/tokens/` not guarded), then were locked.
- First export: `node scripts/figma/save-tokens.mjs <folder>` → `changed: palette.json, color.light.json, color.dark.json, scale.json, type.json, text-styles.json`; a second run → `no change`. 23 palette colours, 28 roles in two modes, 34 scale tokens, 30 type tokens, 21 text styles, as `06-tokens.md`.
- `node --test scripts/figma/save-tokens.test.mjs`: 10 pass; `packages/design-tokens` `node --test`: 7 pass (the theme compiled by Tailwind 4.3.5: every token class present, the defaults gone, no variable defined as itself).
- The admin panel's build: its CSS gains the token variables only (4.6 KB, `:root` and `[data-theme=dark]`), no utility and no preflight.
- `node scripts/verify.mjs --changed` (final tree): `verify: the checks of the change passed` (tokens generated and current, hooks and scripts, Prettier, Turborepo lint, type check, build and smoke tests of both web apps, server tests).
- Full check (`pnpm verify`, the slice touches `verify.mjs`): every step passed (the design tokens, hooks and scripts, Prettier, Turborepo, server tests, localizations, Dart analyze) but two, both from `pnpm generate:api` on Windows: `dart format` could not overwrite some generated `core_api` files (error 1224, a file mapped by another process), so the contract and Dart format steps saw unformatted files. Reproduced alone (`verify.mjs contract`); `openapi.json` unchanged; the files restored from git; in the backlog. CI regenerates on Linux.
- Review (T1, `reviewer`, two rounds): no blocking finding; three minor fixed (the cycle note, stale files kept by save-tokens, a crash on an unpacked result); one deferred to the backlog (tests for the new refusals: the test file was locked).

What the owner can try (after the merge): open the admin panel and the owner portal; they look exactly as before.

## Before deploying

Nothing: the web builds carry the new CSS; no screen changes.

## To check on staging

Nothing new: the admin panel and the owner portal look as before.

## Notes for the next session

- The theme choice on the web (an attribute `data-theme`, no system rule) stays until a web flow of phase 7 decides it.
- Out of scope: the raw-value checks and the ratchet (rollout step 3), any web component, any change in Figma.
- `font/family/base` holds **Noto Sans Arabic** on 2026-12-08 (the stand-in; CoFo Sans Pro Arabic is switched in the Figma desktop app). DS.4 needs it.
- DTCG's typography wants `lineHeight` as a ratio; ours references the px line-height variable it is bound to in Figma. DS.2's Flutter format reads it as px.
