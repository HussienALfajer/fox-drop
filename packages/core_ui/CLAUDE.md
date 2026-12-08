# packages/core_ui

The shared widgets of the Flutter apps, built on `core_theme`: `FoxIcon` and the generated `FoxIcons`, the button family (`FoxButton`, `FoxPriceButton`, `FoxIconButton`, `FoxLink`) and the rest of wave 1 but progress: basics, badges, cards, chips, the quantity stepper and fields. What each does and why: `docs/code/packages/core_ui.md`.

## Rules

- `lib/src/generated/fox_icons.dart` comes from `packages/design-tokens/tokens/icons.json`, which comes from Figma: an icon is added in «Fox Drop · Components» (`docs/design/06-icons.md`, "The steps of every batch"), exported with `scripts/figma/export-icons.js`, saved with `scripts/figma/save-tokens.mjs`, then `pnpm --filter @fox-drop/design-tokens generate`. Never edit the generated file.
- Widget, property and option names are the registry's (`docs/design/registry.json`, rules.md): one name in Figma, Dart and React.
- An icon is never mirrored in right to left; layouts use start and end.
- A widget reads every colour, size, radius, stroke and text style from `core_theme`; no literal. The family's shape, ring, touch area and states come from `lib/src/fox_box_shape.dart`.
- A component is marked `coded` in the registry (`status` and `code` only) in the slice that builds it, and joins `_enums` in `test/registry_test.dart` (`State` only when the class gives it an enum, as `FoxStepBadgeState`; a `[default, x]` property becomes the boolean `x`, listed in `_flags`). `scripts/figma/registry.test.mjs` fails on an exported `Fox…` widget with no coded entry, so shared helpers live in files `lib/core_ui.dart` does not export (`fox_box_shape.dart`, `field_core.dart`).
- Fields are built on `EditableText` through `FoxFieldCore`, never Material's `TextField`.
- `core_ui` has no raw-values allowance (`scripts/raw-values.mjs`): no `Color(`, number literal size, `TextStyle(` or Material icon.
- Goldens run on Linux only, with the font in `.fonts/`: update them with `node scripts/goldens.mjs packages/core_ui --update`, never on Windows.
