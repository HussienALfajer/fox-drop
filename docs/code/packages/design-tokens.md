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

## What was decided

- **Token paths are the Figma names** (`color/bg/canvas` → `color.bg.canvas`); a role stays an alias of its palette colour (`{palette.ivory}`). Each token carries its code names (WEB, ANDROID, iOS) and scopes under `$extensions["com.figma"]`; save-tokens refuses a variable without its three code names and a text style whose family, size, weight or line height is not bound to a variable.
- **DTCG types:** colours as `srgb` objects with `hex`; every FLOAT but the weights is a `dimension` in px (Figma draws in px); the line heights are px dimensions too, and a text style's `lineHeight` references one, where DTCG asks a ratio: the binding in Figma is kept over the letter of the format. The underline of `body/md-underline` (offset, thickness, no skip-ink) rides in `$extensions["com.figma"].textDecoration`: DTCG's typography has no decoration.
- **tokens.css:** every variable by its WEB code name, the light roles and the scales in `:root`, the dark roles under `[data-theme='dark']`. No `prefers-color-scheme` rule: no spec chooses the web apps' theme yet. Values are lowercase (a CSS family name matches case-insensitively).
- **theme.css (Tailwind v4):** every default namespace is cleared (colours, spacing with its base `--spacing`, radii, text, fonts, weights, leading, tracking, shadows, blur, easing, animation, perspective), so only token classes exist; breakpoints and containers stay. A theme variable named like its token (`--radius-sm: var(--radius-sm)`) would be a cycle in Tailwind's theme layer, hidden only by the cascade (the unlayered `tokens.css` wins, but not under a shadow root's `:host`); it is avoided rather than relied on, with two blocks:
  - `@theme`: the colour roles (`bg-bg-canvas`, `text-text-primary`, `border-border-default`), the radii (`rounded-sm`) and the weights (`font-bold`), valued as in `:root`. Their utilities read the variable, so the dark roles of `tokens.css`, unlayered, win over Tailwind's theme layer.
  - `@theme inline`: spacing as `space-*` and `size-*` (`p-space-16`, `size-size-24`: the scope of the Figma variable stays visible in the class), the family (`font-base`) and one `text-*` utility per text style (`text-heading-lg`: size, line height and weight).
  - The palette has no class (rules.md "Tokens"); strokes have no Tailwind namespace and stay in `tokens.css` (`border-[length:var(--stroke-medium)]`).
- **Text styles are not in tokens.css:** they are composites, used through the `text-*` utilities.
