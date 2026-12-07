# packages/core_theme

The design tokens of the Flutter apps, as Dart: `FoxColors` (a `ThemeExtension`, light and dark), `FoxSpace`, `FoxRadius`, `FoxStroke`, `FoxSize` and `FoxTextStyles`. What it holds and why: `docs/code/packages/core_theme.md`.

## Rules

- Everything under `lib/src/generated/` and `test/generated/` is written by `pnpm --filter @fox-drop/design-tokens generate` from `packages/design-tokens/tokens/`; never edit it (the edit guard refuses). A token changes in Figma first («Fox Drop · Tokens»), then `scripts/figma/save-tokens.mjs`, then the build (`docs/code/packages/design-tokens.md`, "Updating the tokens"). `verify` fails when the committed files are stale.
- A widget never types a colour, size or text value: it reads a token from here.
