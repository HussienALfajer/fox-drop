# packages/design-tokens

The design tokens approved in Figma («Fox Drop · Tokens», [`docs/design/06-tokens.md`](../../design/06-tokens.md)) as DTCG 2025.10 JSON, and the themes generated from them. Built in slice DS.1 ([`docs/slices/DS.1-tokens-export-and-web-theme.md`](../../slices/DS.1-tokens-export-and-web-theme.md)); the Flutter theme and the icons in DS.2 ([`docs/slices/DS.2-flutter-theme-and-icons.md`](../../slices/DS.2-flutter-theme-and-icons.md)).

## Layout

- `tokens/`: `palette.json`, `color.light.json`, `color.dark.json`, `scale.json`, `type.json`, `text-styles.json`, and `icons.json` (the path data of each icon's `glyph` and `ember`, from «Fox Drop · Components»; under `tokens/` rather than beside it, so the edit guard and the pull request size count treat it as generated). Written only by `scripts/figma/save-tokens.mjs` (the edit guard refuses a hand edit).
- `build.mjs` (`pnpm --filter @fox-drop/design-tokens generate`; not `build`, which would make it one of CI's build jobs): Style Dictionary 5 reads and resolves the JSON, one colour mode at a time; the formats are the package's own (`formats/css.mjs`, `formats/tailwind.mjs`, `formats/dart.mjs`, `formats/icons.mjs`), no built-in one. `build(repository)` writes every output at its place under the repository (the test passes a temporary folder).
- `generated/tokens.css` and `generated/theme.css`, exported as `@fox-drop/design-tokens/tokens.css` and `/theme.css`. `verify` regenerates them and fails when the committed ones are stale (`tokensSteps` in `scripts/verify.mjs`: with `--changed` after a change under the package, in CI with the format job).
- The Dart of `packages/core_theme` (`lib/src/generated/`, `test/generated/`) and `packages/core_ui/lib/src/generated/fox_icons.dart`: see `docs/code/packages/core_theme.md` and `core_ui.md`. The same `tokensSteps` checks them; no Dart SDK is needed.
- `test/build.test.mjs`: the CSS against the JSON, the theme compiled by Tailwind, and the Dart text against the JSON (every role in both modes, every scale and text style, every icon; a missing or colliding name fails).

## Updating the tokens

1. In «Fox Drop · Tokens», one `use_figma` call: `prelude.js`, `export-tokens.js`, then `return await fox.exportTokens();` for the collections' names and the text styles, and `fox.exportTokens('<collection>')` for each collection (one result over 48 KB is refused by the connector; a list of all five fit on 2026-12-08, 35 KB).
2. Save each result as it came back into one folder outside the repository (a file may hold one result or a list).
3. `node scripts/figma/save-tokens.mjs <folder>`, then the build; commit the JSON, the CSS and the Dart together.

The icons: in «Fox Drop · Components», one `use_figma` call of `prelude.js`, `export-icons.js` and `return await fox.exportIcons();` (18 icons, 9 KB). Save the result in the same way; save-tokens writes `icons.json` from it, alone or with the token results, and refuses a result that reports a problem (a layer that is not a vector, a fill, a layer missing).

## The code checks (DS.5)

[`docs/slices/DS.5-raw-value-checks.md`](../../slices/DS.5-raw-value-checks.md); the rules: [`docs/design/rules.md`](../../design/rules.md) "Code".

- `scripts/raw-values.mjs` scans the Dart under `apps/{customer,captain,merchant}/lib/` and `packages/*/lib/`, and the TS, TSX and CSS under `apps/{admin,merchant-portal}/src/`, from `git ls-files` (tracked and new), with comments blanked first. Out of scope: tests, `e2e/`, generated files, `core_api`, `core_theme`, `design-tokens`, `receipt-print.css`. It reports `file:line kind text`; the kinds are `colour`, `size`, `type` and `material` (the regular expressions at the top of the script say what each matches). A `var(--…)`, a zero, `Colors.transparent` and a token class are never raw.
- Known breadth: a size is a non-zero literal under a named argument such as `width:` or `maxWidth:`, whatever the call, so the image picker's `maxWidth: 1600` counts. It stays in the allowlist rather than adding an exception (owner, 2026-12-08: no inline escape).
- `scripts/raw-values.allowlist.json` (`{ path: count }`, sorted) is written only by `node scripts/raw-values.mjs --write` (the edit guard refuses a hand edit). The check fails when a file has more raw values than its entry, fewer (the hint to run `--write`), an entry under `packages/core_ui/`, or an entry new or above `origin/main`'s. The comparison with main takes `git diff --find-renames origin/main`, so a renamed file keeps its entry. `--write` refuses, and writes nothing, when any entry would break those rules. When main has lowered an entry the branch still needs, merge main and fix the file.
- The first list (2026-12-08): 315 values in 80 files (215 sizes, 97 Material uses, 2 text styles, 1 colour), all in the three apps, `core_platform`, `core_maps` and the admin's `pin-map.css`.
- A flow's code slice lowers it: rebuild the screens on `core_ui` and `core_theme`, run `--write`, commit the smaller list.
- `verify` runs the check as the "Raw design values" format step (every run, whole tree; CI's format job has the whole history for `origin/main`).
- `scripts/figma/registry-check.mjs`, tested by `scripts/figma/registry.test.mjs` on the real repository and on fixtures: every `coded` registry entry names a class its file declares; no private entry is coded; every `Fox…` widget exported by `core_ui` is coded in the registry; the variables equal the token files collection by collection (`Palette`, `Color` in both modes, `Scale`, `Type`), the text styles equal `text-styles.json` without its `text/` prefix, and the `Icon/*` entries equal `icons.json`, coded by `FoxIcon`. The Dart `packages/core_ui/test/registry_test.dart` still checks the enum options and skips the icons.

## What was decided

- **Token paths are the Figma names** (`color/bg/canvas` → `color.bg.canvas`); a role stays an alias of its palette colour (`{palette.ivory}`). Each token carries its code names (WEB, ANDROID, iOS) and scopes under `$extensions["com.figma"]`; save-tokens refuses a variable without its three code names and a text style whose family, size, weight or line height is not bound to a variable.
- **DTCG types:** colours as `srgb` objects with `hex`; every FLOAT but the weights is a `dimension` in px (Figma draws in px); the line heights are px dimensions too, and a text style's `lineHeight` references one, where DTCG asks a ratio: the binding in Figma is kept over the letter of the format. The underline of `body/md-underline` (offset, thickness, no skip-ink) rides in `$extensions["com.figma"].textDecoration`: DTCG's typography has no decoration.
- **tokens.css:** every variable by its WEB code name, the light roles and the scales in `:root`, the dark roles under `[data-theme='dark']`. No `prefers-color-scheme` rule: no spec chooses the web apps' theme yet. Values are lowercase (a CSS family name matches case-insensitively).
- **theme.css (Tailwind v4):** every default namespace is cleared (colours, spacing with its base `--spacing`, radii, text, fonts, weights, leading, tracking, shadows, blur, easing, animation, perspective), so only token classes exist; breakpoints and containers stay. A theme variable named like its token (`--radius-sm: var(--radius-sm)`) would be a cycle in Tailwind's theme layer, hidden only by the cascade (the unlayered `tokens.css` wins, but not under a shadow root's `:host`); it is avoided rather than relied on, with two blocks:
  - `@theme`: the colour roles (`bg-bg-canvas`, `text-text-primary`, `border-border-default`), the radii (`rounded-sm`) and the weights (`font-bold`), valued as in `:root`. Their utilities read the variable, so the dark roles of `tokens.css`, unlayered, win over Tailwind's theme layer.
  - `@theme inline`: spacing as `space-*` and `size-*` (`p-space-16`, `size-size-24`: the scope of the Figma variable stays visible in the class), the family (`font-base`) and one `text-*` utility per text style (`text-heading-lg`: size, line height and weight).
  - The palette has no class (rules.md "Tokens"); strokes have no Tailwind namespace and stay in `tokens.css` (`border-[length:var(--stroke-medium)]`).
- **Text styles are not in tokens.css:** they are composites, used through the `text-*` utilities.
