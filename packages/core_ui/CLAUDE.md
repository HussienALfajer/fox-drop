# packages/core_ui

The shared widgets of the Flutter apps, built on `core_theme`: today `FoxIcon` and the generated `FoxIcons`. What each does and why: `docs/code/packages/core_ui.md`.

## Rules

- `lib/src/generated/fox_icons.dart` comes from `packages/design-tokens/tokens/icons.json`, which comes from Figma: an icon is added in «Fox Drop · Components» (`docs/design/06-icons.md`, "The steps of every batch"), exported with `scripts/figma/export-icons.js`, saved with `scripts/figma/save-tokens.mjs`, then `pnpm --filter @fox-drop/design-tokens generate`. Never edit the generated file.
- Widget, property and option names are the registry's (`docs/design/registry.json`, rules.md): one name in Figma, Dart and React.
- An icon is never mirrored in right to left; layouts use start and end.
